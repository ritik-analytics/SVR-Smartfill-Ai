import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../l10n/strings.dart';
import '../models/models.dart';
import 'api_service.dart';

class AppState extends ChangeNotifier {
  static const _kTheme = 'svr_dark_mode';
  static const _kLang = 'svr_lang_hi';
  static const _kApiUrl = 'svr_api_url';
  static const _kSession = 'svr_session';
  static const _kDemoStore = 'svr_demo_store_v1';

  SharedPreferences? _prefs;
  final SvrApiService api = SvrApiService();

  bool ready = false;
  bool loading = false;
  bool darkMode = false;
  bool isHindi = false;
  String? lastError;
  String apiUrl = 'http://10.0.2.2:8000';
  String connectionStatus = 'Offline demo ready';

  UserSession? session;
  DashboardStats stats = const DashboardStats(
    profiles: 0,
    documents: 0,
    templates: 0,
    forms: 0,
    needsReview: 0,
    plan: 'free',
  );
  List<ProfileItem> profiles = [];
  List<DocumentItem> documents = [];
  List<FormTemplate> templates = [];
  List<FormRecord> forms = [];
  List<TeamMember> team = [];
  List<BillingPlan> plans = _defaultPlans;
  String billingNote =
      'Payment gateway not connected; plan changes are admin/provider controlled.';
  List<AuditEvent> auditEvents = [];

  int currentTab = 0;

  SvrStrings get s => SvrStrings(isHindi);
  bool get isAuthenticated => session != null;
  bool get isDemo => session?.isDemo == true;

  static const _defaultPlans = [
    BillingPlan(id: 'free', name: 'Free', priceInr: 0, membersLimit: '1', docsLimit: '30'),
    BillingPlan(id: 'starter', name: 'Starter', priceInr: 499, membersLimit: '3', docsLimit: '300'),
    BillingPlan(
        id: 'business', name: 'Business', priceInr: 1499, membersLimit: '15', docsLimit: '2000'),
    BillingPlan(
        id: 'enterprise',
        name: 'Enterprise',
        priceInr: null,
        membersLimit: 'custom',
        docsLimit: 'custom'),
  ];

  String _id(String prefix) =>
      '${prefix}_${DateTime.now().microsecondsSinceEpoch}_${Random().nextInt(999)}';

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    darkMode = _prefs?.getBool(_kTheme) ?? false;
    isHindi = _prefs?.getBool(_kLang) ?? false;
    apiUrl = _prefs?.getString(_kApiUrl) ?? 'http://10.0.2.2:8000';
    api.baseUrl = apiUrl;

    final rawSession = _prefs?.getString(_kSession);
    if (rawSession != null && rawSession.isNotEmpty) {
      try {
        session = UserSession.fromJson(Map<String, dynamic>.from(jsonDecode(rawSession) as Map));
        api.token = session!.token;
        api.orgId = session!.orgId;
        if (session!.isDemo) {
          _loadDemoStore();
          connectionStatus = 'Local demo workspace';
        } else {
          await refreshAll();
        }
      } catch (_) {
        session = null;
      }
    }
    ready = true;
    notifyListeners();
  }

  void setTab(int index) {
    currentTab = index;
    notifyListeners();
  }

  Future<void> toggleTheme() async {
    darkMode = !darkMode;
    await _prefs?.setBool(_kTheme, darkMode);
    notifyListeners();
  }

  Future<void> toggleLanguage() async {
    isHindi = !isHindi;
    await _prefs?.setBool(_kLang, isHindi);
    notifyListeners();
  }

  Future<void> updateApiUrl(String url) async {
    apiUrl = url.trim().isEmpty ? 'http://10.0.2.2:8000' : url.trim();
    api.baseUrl = apiUrl;
    await _prefs?.setString(_kApiUrl, apiUrl);
    notifyListeners();
  }

  Future<String> pingServer() async {
    try {
      final res = await api.health();
      connectionStatus = 'Connected · v${res['version'] ?? '5.0.0'}';
      notifyListeners();
      return connectionStatus;
    } catch (e) {
      connectionStatus = 'Unreachable';
      notifyListeners();
      return 'Server unreachable: $e';
    }
  }

  Future<void> launchDemo() async {
    session = const UserSession(
      token: 'demo-local-token',
      userId: 'usr_demo_01',
      name: 'Rohit Verma',
      email: 'rohit@svragency.in',
      orgId: 'org_svr_demo',
      orgName: 'SVR Agency (Demo)',
      role: 'owner',
      plan: 'starter',
      isDemo: true,
    );
    await _prefs?.setString(_kSession, jsonEncode(session!.toJson()));
    _loadDemoStore();
    connectionStatus = 'Local demo workspace';
    currentTab = 0;
    notifyListeners();
  }

  Future<void> login(String email, String password) async {
    loading = true;
    lastError = null;
    notifyListeners();
    try {
      final ses = await api.login(email, password);
      session = ses;
      api.token = ses.token;
      api.orgId = ses.orgId;
      await _prefs?.setString(_kSession, jsonEncode(ses.toJson()));
      currentTab = 0;
      await refreshAll();
    } catch (e) {
      lastError = e.toString();
      rethrow;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String organization,
  }) async {
    loading = true;
    lastError = null;
    notifyListeners();
    try {
      final ses = await api.register(
        name: name,
        email: email,
        password: password,
        organization: organization,
      );
      session = ses;
      api.token = ses.token;
      api.orgId = ses.orgId;
      await _prefs?.setString(_kSession, jsonEncode(ses.toJson()));
      currentTab = 0;
      await refreshAll();
    } catch (e) {
      lastError = e.toString();
      rethrow;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    session = null;
    api.token = null;
    api.orgId = null;
    currentTab = 0;
    await _prefs?.remove(_kSession);
    notifyListeners();
  }

  Future<void> refreshAll() async {
    if (session == null) return;
    if (isDemo) {
      _recomputeStats();
      await _saveDemoStore();
      notifyListeners();
      return;
    }
    loading = true;
    lastError = null;
    notifyListeners();
    try {
      final results = await Future.wait([
        api.dashboard(),
        api.profiles(),
        api.documents(),
        api.templates(),
        api.forms(),
        api.billingPlans(),
      ]);
      stats = results[0] as DashboardStats;
      profiles = results[1] as List<ProfileItem>;
      documents = results[2] as List<DocumentItem>;
      templates = results[3] as List<FormTemplate>;
      forms = results[4] as List<FormRecord>;
      final b = results[5] as (List<BillingPlan>, String);
      plans = b.$1;
      billingNote = b.$2;
      connectionStatus = 'API connected';

      if (session!.role == 'owner' || session!.role == 'admin') {
        try {
          team = await api.team();
          auditEvents = await api.audit();
        } catch (_) {}
      }
    } catch (e) {
      lastError = e.toString();
      connectionStatus = 'Sync error';
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  // ---- PROFILES ----
  Future<void> saveProfile({
    String? existingId,
    required String label,
    required Map<String, String> fields,
  }) async {
    // Enforce default masking on sensitive keys
    final safeFields = Map<String, String>.from(fields);
    for (final k in safeFields.keys.toList()) {
      final lower = k.toLowerCase();
      if (lower.contains('aadhaar') || lower.contains('uid') || lower.contains('pan')) {
        safeFields[k] = maskSensitiveId(safeFields[k]!);
      }
    }

    if (isDemo) {
      if (existingId != null) {
        final idx = profiles.indexWhere((p) => p.id == existingId);
        if (idx >= 0) {
          profiles[idx] = ProfileItem(
            id: existingId,
            label: label,
            fields: safeFields,
            updatedAt: DateTime.now().toIso8601String(),
          );
          _logDemo('profile.updated', label);
        }
      } else {
        profiles.insert(
          0,
          ProfileItem(
            id: _id('prof'),
            label: label,
            fields: safeFields,
            updatedAt: DateTime.now().toIso8601String(),
          ),
        );
        _logDemo('profile.created', label);
      }
      await refreshAll();
      return;
    }

    if (existingId != null) {
      await api.updateProfile(existingId, label, safeFields);
    } else {
      await api.createProfile(label, safeFields);
    }
    await refreshAll();
  }

  Future<void> deleteProfileLocal(String id) async {
    if (!isDemo) return;
    final found = profiles.where((p) => p.id == id).toList();
    profiles.removeWhere((p) => p.id == id);
    if (found.isNotEmpty) _logDemo('profile.removed', found.first.label);
    await refreshAll();
  }

  // ---- DOCUMENTS ----
  Future<DocumentItem> uploadDocument({
    required String filename,
    required Uint8List bytes,
    String docType = 'Scanned ID',
    String? mockOcrText,
  }) async {
    if (isDemo) {
      final item = DocumentItem(
        id: _id('doc'),
        filename: filename,
        status: 'needs_review',
        createdAt: DateTime.now().toIso8601String(),
        docType: docType,
        sizeBytes: bytes.length,
        extractedText: mockOcrText ??
            'Document: $filename\nStatus: Needs human verification\nName: Please verify from scan\nFather Name: \nDOB: \nPhone: \nAddress: \n[OCR_PREVIEW] Configure Tesseract eng+hin on FastAPI backend for live server-side extraction.',
      );
      documents.insert(0, item);
      _logDemo('document.uploaded', filename);
      await refreshAll();
      return item;
    }
    final uploaded = await api.uploadDocument(filename, bytes);
    await refreshAll();
    return uploaded;
  }

  Future<void> updateDocumentReview({
    required String id,
    required String status,
    String? extractedText,
  }) async {
    final idx = documents.indexWhere((d) => d.id == id);
    if (idx < 0) return;
    documents[idx] = documents[idx].copyWith(
      status: status,
      extractedText: extractedText,
    );
    if (isDemo) {
      _logDemo('document.$status', documents[idx].filename);
      await refreshAll();
    } else {
      notifyListeners();
    }
  }

  // ---- TEMPLATES ----
  Future<void> createTemplate(FormTemplate t) async {
    if (isDemo) {
      templates.insert(
        0,
        FormTemplate(
          id: t.id.isEmpty ? _id('tpl') : t.id,
          title: t.title,
          category: t.category,
          fields: t.fields,
        ),
      );
      _logDemo('template.created', t.title);
      await refreshAll();
      return;
    }
    await api.createTemplate(t);
    await refreshAll();
  }

  // ---- FORMS ----
  Future<void> createForm({
    required String title,
    String? templateId,
    required Map<String, String> data,
    String status = 'draft',
  }) async {
    if (isDemo) {
      forms.insert(
        0,
        FormRecord(
          id: _id('frm'),
          title: title,
          templateId: templateId,
          data: data,
          status: status,
          createdAt: DateTime.now().toIso8601String(),
        ),
      );
      _logDemo('form.created', '$title ($status)');
      await refreshAll();
      return;
    }
    await api.createForm(
      title: title,
      templateId: templateId,
      data: data,
      status: status,
    );
    await refreshAll();
  }

  Future<void> updateFormStatus(String id, String status) async {
    if (!isDemo) return;
    final idx = forms.indexWhere((f) => f.id == id);
    if (idx < 0) return;
    forms[idx] = forms[idx].copyWith(status: status);
    _logDemo('form.$status', forms[idx].title);
    await refreshAll();
  }

  // ---- TEAM ----
  Future<void> addMember(String name, String email, String role) async {
    if (isDemo) {
      team.add(TeamMember(id: _id('mem'), name: name, email: email, role: role));
      _logDemo('team.invited', '$email ($role)');
      await refreshAll();
      return;
    }
    await api.inviteMember(email, role);
    await refreshAll();
  }

  // ---- SMART AUTO-FILL MATCHING (same fuzzy philosophy as extension/content.js) ----
  int matchProfileToTemplate({
    required ProfileItem profile,
    required List<TemplateField> fields,
    required Map<String, TextEditingController> controllers,
  }) {
    int filled = 0;
    String norm(String s) => s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    final pEntries = profile.fields.entries.where((e) => e.value.trim().isNotEmpty).toList();

    for (final tf in fields) {
      final ctrl = controllers[tf.key];
      if (ctrl == null) continue;
      final tKey = norm(tf.key);
      final tLbl = norm(tf.label);
      final match = pEntries.where((e) {
        final pk = norm(e.key);
        if (pk == tKey || pk == tLbl) return true;
        if (pk == 'name' && (tKey.contains('fullname') || tKey == 'applicantname' || tKey == 'name')) {
          return true;
        }
        if (pk == 'phone' && (tKey.contains('mobile') || tKey.contains('phone') || tKey.contains('contact'))) {
          return true;
        }
        if (pk == 'dob' && (tKey.contains('birth') || tKey.contains('dob'))) return true;
        if (pk == 'fathername' && (tKey.contains('father') || tKey.contains('guardian'))) return true;
        return pk.length > 3 && (tKey.contains(pk) || pk.contains(tKey) || tLbl.contains(pk));
      }).toList();
      if (match.isNotEmpty) {
        ctrl.text = match.first.value;
        filled++;
      }
    }
    return filled;
  }

  // ---- DEMO SEED & PERSISTENCE ----
  void _logDemo(String action, String detail) {
    auditEvents.insert(
      0,
      AuditEvent(
        action: action,
        detail: detail,
        createdAt: DateTime.now().toIso8601String(),
      ),
    );
    if (auditEvents.length > 60) {
      auditEvents = auditEvents.sublist(0, 60);
    }
  }

  void _recomputeStats() {
    stats = DashboardStats(
      profiles: profiles.length,
      documents: documents.length,
      templates: templates.length,
      forms: forms.length,
      needsReview: documents.where((d) => !d.isVerified).length,
      plan: session?.plan ?? 'starter',
    );
  }

  Future<void> resetDemoData() async {
    await _prefs?.remove(_kDemoStore);
    _seedDemo();
    _recomputeStats();
    await _saveDemoStore();
    notifyListeners();
  }

  void _loadDemoStore() {
    final raw = _prefs?.getString(_kDemoStore);
    if (raw == null || raw.isEmpty) {
      _seedDemo();
      _recomputeStats();
      return;
    }
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      profiles = (map['profiles'] as List? ?? [])
          .map((e) => ProfileItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      documents = (map['documents'] as List? ?? [])
          .map((e) => DocumentItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      templates = (map['templates'] as List? ?? [])
          .map((e) => FormTemplate.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      forms = (map['forms'] as List? ?? [])
          .map((e) => FormRecord.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      team = (map['team'] as List? ?? [])
          .map((e) => TeamMember.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      auditEvents = (map['audit'] as List? ?? [])
          .map((e) => AuditEvent.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      _recomputeStats();
    } catch (_) {
      _seedDemo();
      _recomputeStats();
    }
  }

  Future<void> _saveDemoStore() async {
    if (!isDemo) return;
    final payload = jsonEncode({
      'profiles': profiles.map((e) => e.toJson()).toList(),
      'documents': documents.map((e) => e.toJson()).toList(),
      'templates': templates.map((e) => e.toJson()).toList(),
      'forms': forms.map((e) => e.toJson()).toList(),
      'team': team.map((e) => e.toJson()).toList(),
      'audit': auditEvents.map((e) => e.toJson()).toList(),
    });
    await _prefs?.setString(_kDemoStore, payload);
  }

  void _seedDemo() {
    final now = DateTime.now();
    profiles = [
      ProfileItem(
        id: 'prof_1',
        label: 'Site Supervisor — Arjun',
        updatedAt: now.subtract(const Duration(hours: 2)).toIso8601String(),
        fields: {
          'name': 'Arjun Sharma',
          'father_name': 'Mahesh Sharma',
          'dob': '1994-06-18',
          'phone': '+91 98765 43210',
          'email': 'arjun.sharma@svragency.in',
          'address': 'Plot 42, Sector 18, Noida, UP 201301',
          'city': 'Noida',
          'designation': 'Site Supervisor',
          'aadhaar_masked': 'XXXX-XXXX-4821',
          'pan_masked': 'XXXXX1234K',
        },
      ),
      ProfileItem(
        id: 'prof_2',
        label: 'Applicant — Priya Nair',
        updatedAt: now.subtract(const Duration(days: 1)).toIso8601String(),
        fields: {
          'name': 'Priya Nair',
          'father_name': 'Suresh Nair',
          'dob': '1997-11-04',
          'phone': '+91 98201 55412',
          'email': 'priya.nair@example.com',
          'address': '14 MG Road, Indiranagar, Bengaluru 560038',
          'city': 'Bengaluru',
          'designation': 'Accounts Executive',
          'aadhaar_masked': 'XXXX-XXXX-7094',
        },
      ),
      ProfileItem(
        id: 'prof_3',
        label: 'Labour Contractor — Ramesh',
        updatedAt: now.subtract(const Duration(days: 2)).toIso8601String(),
        fields: {
          'name': 'Ramesh Yadav',
          'father_name': 'Ramnath Yadav',
          'dob': '1989-02-27',
          'phone': '+91 97112 88309',
          'address': 'Gali 7, Civil Lines, Jaipur, RJ 302006',
          'city': 'Jaipur',
          'designation': 'Electrical Technician',
          'aadhaar_masked': 'XXXX-XXXX-3318',
        },
      ),
    ];

    documents = [
      DocumentItem(
        id: 'doc_1',
        filename: 'arjun_kyc_pack.pdf',
        docType: 'KYC / ID',
        status: 'needs_review',
        sizeBytes: 428190,
        createdAt: now.subtract(const Duration(minutes: 45)).toIso8601String(),
        extractedText:
            'Name: Arjun Sharma\nFather Name: Mahesh Sharma\nDOB: 1994-06-18\nPhone: +91 98765 43210\nAddress: Plot 42, Sector 18, Noida, UP 201301\nAadhaar: XXXX-XXXX-4821\nNote: Verify spelling before official filing.',
      ),
      DocumentItem(
        id: 'doc_2',
        filename: 'labour_registration_jaipur.jpg',
        docType: 'Labour Card',
        status: 'needs_review',
        sizeBytes: 892400,
        createdAt: now.subtract(const Duration(hours: 5)).toIso8601String(),
        extractedText:
            'Name: Ramesh Yadav\nFather Name: Ramnath Yadav\nDOB: 1989-02-27\nPhone: +91 97112 88309\nAddress: Gali 7, Civil Lines, Jaipur, RJ 302006\nTrade: Electrical Technician',
      ),
      DocumentItem(
        id: 'doc_3',
        filename: 'priya_joining_letter.pdf',
        docType: 'Company HR',
        status: 'verified',
        sizeBytes: 215040,
        createdAt: now.subtract(const Duration(days: 1)).toIso8601String(),
        extractedText:
            'Name: Priya Nair\nRole: Accounts Executive\nEmail: priya.nair@example.com\nPhone: +91 98201 55412\nVerified by Rohit Verma.',
      ),
    ];

    templates = [
      const FormTemplate(
        id: 'tpl_joining',
        title: 'Employee Joining Form',
        category: 'company',
        fields: [
          TemplateField(key: 'full_name', label: 'Full Name', type: 'text', requiredField: true),
          TemplateField(key: 'father_name', label: 'Father / Guardian Name', type: 'text'),
          TemplateField(key: 'dob', label: 'Date of Birth', type: 'date', requiredField: true),
          TemplateField(key: 'phone', label: 'Mobile Number', type: 'tel', requiredField: true),
          TemplateField(key: 'email', label: 'Email Address', type: 'email'),
          TemplateField(
              key: 'designation',
              label: 'Department / Role',
              type: 'select',
              options: ['Site Supervisor', 'Accounts Executive', 'Electrical Technician', 'Admin']),
          TemplateField(key: 'joining_date', label: 'Joining Date', type: 'date'),
          TemplateField(key: 'address', label: 'Current Address', type: 'textarea'),
        ],
      ),
      const FormTemplate(
        id: 'tpl_labour',
        title: 'Labour Registration Sheet',
        category: 'labour',
        fields: [
          TemplateField(key: 'full_name', label: 'Worker Name', type: 'text', requiredField: true),
          TemplateField(key: 'father_name', label: 'Father Name', type: 'text'),
          TemplateField(key: 'phone', label: 'Contact Number', type: 'tel', requiredField: true),
          TemplateField(key: 'aadhaar_masked', label: 'Masked ID (Last 4)', type: 'text'),
          TemplateField(
              key: 'trade',
              label: 'Work Category',
              type: 'select',
              options: ['Mason', 'Electrician', 'Plumber', 'Helper', 'Welder']),
          TemplateField(key: 'address', label: 'Permanent Address', type: 'textarea'),
        ],
      ),
      const FormTemplate(
        id: 'tpl_vendor',
        title: 'Vendor KYC Intake',
        category: 'government',
        fields: [
          TemplateField(key: 'name', label: 'Authorized Person', type: 'text', requiredField: true),
          TemplateField(key: 'company_name', label: 'Company / Firm Name', type: 'text'),
          TemplateField(key: 'phone', label: 'Mobile Number', type: 'tel'),
          TemplateField(key: 'pan_masked', label: 'PAN (Masked)', type: 'text'),
          TemplateField(key: 'city', label: 'City', type: 'text'),
          TemplateField(key: 'address', label: 'Registered Address', type: 'textarea'),
        ],
      ),
    ];

    forms = [
      FormRecord(
        id: 'frm_1',
        title: 'Arjun Sharma — Joining Form',
        templateId: 'tpl_joining',
        status: 'review',
        createdAt: now.subtract(const Duration(hours: 1)).toIso8601String(),
        data: {
          'full_name': 'Arjun Sharma',
          'father_name': 'Mahesh Sharma',
          'dob': '1994-06-18',
          'phone': '+91 98765 43210',
          'designation': 'Site Supervisor',
          'address': 'Plot 42, Sector 18, Noida, UP 201301',
        },
      ),
      FormRecord(
        id: 'frm_2',
        title: 'Ramesh Yadav — Labour Sheet',
        templateId: 'tpl_labour',
        status: 'draft',
        createdAt: now.subtract(const Duration(hours: 6)).toIso8601String(),
        data: {
          'full_name': 'Ramesh Yadav',
          'phone': '+91 97112 88309',
          'aadhaar_masked': 'XXXX-XXXX-3318',
          'trade': 'Electrician',
        },
      ),
      FormRecord(
        id: 'frm_3',
        title: 'Priya Nair — HR Onboarding',
        templateId: 'tpl_joining',
        status: 'approved',
        createdAt: now.subtract(const Duration(days: 1)).toIso8601String(),
        data: {
          'full_name': 'Priya Nair',
          'email': 'priya.nair@example.com',
          'phone': '+91 98201 55412',
          'designation': 'Accounts Executive',
        },
      ),
    ];

    team = [
      const TeamMember(
          id: 'mem_1', name: 'Rohit Verma', email: 'rohit@svragency.in', role: 'owner'),
      const TeamMember(
          id: 'mem_2', name: 'Neha Kulkarni', email: 'neha@svragency.in', role: 'admin'),
      const TeamMember(
          id: 'mem_3', name: 'Vikram Singh', email: 'vikram@svragency.in', role: 'staff'),
    ];

    auditEvents = [
      AuditEvent(
          action: 'document.uploaded',
          detail: 'arjun_kyc_pack.pdf',
          createdAt: now.subtract(const Duration(minutes: 45)).toIso8601String()),
      AuditEvent(
          action: 'form.created',
          detail: 'Arjun Sharma — Joining Form (review)',
          createdAt: now.subtract(const Duration(hours: 1)).toIso8601String()),
      AuditEvent(
          action: 'profile.created',
          detail: 'Site Supervisor — Arjun',
          createdAt: now.subtract(const Duration(hours: 2)).toIso8601String()),
      AuditEvent(
          action: 'document.verified',
          detail: 'priya_joining_letter.pdf',
          createdAt: now.subtract(const Duration(days: 1)).toIso8601String()),
    ];
  }
}
