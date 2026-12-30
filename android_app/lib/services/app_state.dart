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
  static const _kDemoStore = 'svr_demo_store_v2';

  SharedPreferences? _prefs;
  final SvrApiService api = SvrApiService();

  bool ready = false;
  bool loading = false;
  bool darkMode = false;
  bool isHindi = false;
  bool offlineMode = false;
  String? lastError;
  String? pendingDocFilter;
  String apiUrl = 'http://10.0.2.2:8000';
  String connectionStatus = 'Offline demo ready';
  String lastBackupAt = '';
  String lastSyncAt = '';

  UserSession? session;
  DashboardStats stats = const DashboardStats(
    profiles: 0,
    documents: 0,
    templates: 0,
    forms: 0,
    needsReview: 0,
    plan: 'professional',
  );
  List<ProfileItem> profiles = [];
  List<DocumentItem> documents = [];
  List<FormTemplate> templates = [];
  List<FormRecord> forms = [];
  List<TeamMember> team = [];
  List<BillingPlan> plans = _defaultPlans;
  String billingNote =
      'Payment gateway webhooks are not connected in this local build. Plan catalogue mirrors SVR V5 Guide (Section 4.11).';
  List<AuditEvent> auditEvents = [];
  List<SyncQueueItem> syncQueue = [];
  List<SyncConflict> syncConflicts = [];
  List<WhatsAppIntakeItem> whatsappInbox = [];

  int currentTab = 0;

  SvrStrings get s => SvrStrings(isHindi);
  bool get isAuthenticated => session != null;
  bool get isDemo => session?.isDemo == true;
  RoleSpec get activeRole => RoleSpec.byId(session?.role ?? 'owner');

  /// Exact 4 PDF plans (Section 4.11).
  static const _defaultPlans = [
    BillingPlan(
      id: 'free_trial',
      name: 'Free Trial',
      priceInr: 0,
      membersLimit: '1',
      docsLimit: '30',
      storageLimit: '500 MB',
    ),
    BillingPlan(
      id: 'basic',
      name: 'Basic',
      priceInr: 499,
      membersLimit: '3',
      docsLimit: '300',
      storageLimit: '5 GB',
    ),
    BillingPlan(
      id: 'professional',
      name: 'Professional',
      priceInr: 1499,
      membersLimit: '15',
      docsLimit: '2000',
      storageLimit: '25 GB',
    ),
    BillingPlan(
      id: 'business',
      name: 'Business',
      priceInr: null,
      membersLimit: 'Unlimited',
      docsLimit: 'Unlimited',
      storageLimit: '100+ GB',
    ),
  ];

  String _id(String prefix) =>
      '${prefix}_${DateTime.now().microsecondsSinceEpoch}_${Random().nextInt(999)}';

  int get totalAlertsCount {
    int count = 0;
    for (final d in documents) {
      final p = profiles.where((x) => x.id == d.profileId).firstOrNull;
      count += analyzeDocument(d, allDocs: documents, linkedProfile: p).length;
    }
    return count;
  }

  List<String> missingDocsForProfile(ProfileItem p) {
    final linked = documents.where((d) => d.profileId == p.id).map((d) => d.docType).toSet();
    final requiredTypes = ['Aadhaar', 'PAN', 'Joining Document'];
    return requiredTypes.where((t) => !linked.contains(t)).toList();
  }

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

  void openPendingDocs() {
    pendingDocFilter = 'needs_review';
    currentTab = 1;
    notifyListeners();
  }

  void clearPendingDocFilter() {
    pendingDocFilter = null;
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

  Future<void> toggleOfflineMode() async {
    offlineMode = !offlineMode;
    connectionStatus = offlineMode ? 'Offline queue active' : (isDemo ? 'Local demo workspace' : 'API connected');
    _logDemo('sync.mode', offlineMode ? 'Switched to Offline Queue' : 'Switched Online');
    await _saveDemoStore();
    notifyListeners();
  }

  Future<void> switchDemoRole(String roleId) async {
    if (session == null || !isDemo) return;
    session = session!.copyWith(role: roleId);
    await _prefs?.setString(_kSession, jsonEncode(session!.toJson()));
    _logDemo('role.switched', 'Active role set to $roleId');
    await _saveDemoStore();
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
      orgName: 'SVR Agency (V5)',
      role: 'owner',
      plan: 'professional',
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
      plans = b.$1.isNotEmpty ? b.$1 : _defaultPlans;
      billingNote = b.$2;
      connectionStatus = 'API connected';
      lastSyncAt = DateTime.now().toIso8601String();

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

  void _enqueueIfOffline(String action, String detail) {
    if (offlineMode) {
      syncQueue.insert(
        0,
        SyncQueueItem(
          id: _id('q'),
          action: action,
          detail: detail,
          createdAt: DateTime.now().toIso8601String(),
        ),
      );
    }
  }

  // ---- SYNC & BACKUP (PDF 4.9) ----
  Future<int> flushSyncQueue() async {
    final count = syncQueue.length;
    syncQueue.clear();
    offlineMode = false;
    lastSyncAt = DateTime.now().toIso8601String();
    connectionStatus = isDemo ? 'Local demo workspace' : 'API connected';
    _logDemo('sync.completed', 'Synced $count queued action(s)');
    await _saveDemoStore();
    notifyListeners();
    return count;
  }

  Future<void> resolveConflict(String conflictId, {required bool keepLocal}) async {
    final idx = syncConflicts.indexWhere((c) => c.id == conflictId);
    if (idx < 0) return;
    final c = syncConflicts.removeAt(idx);
    _logDemo(
      'sync.conflict_resolved',
      '${c.entity} (${c.field}) kept ${keepLocal ? "LOCAL" : "SERVER"}',
    );
    await _saveDemoStore();
    notifyListeners();
  }

  String exportBackupJson() {
    lastBackupAt = DateTime.now().toIso8601String();
    _logDemo('backup.exported', 'Workspace JSON backup snapshot');
    _saveDemoStore();
    notifyListeners();
    return const JsonEncoder.withIndent('  ').convert({
      'product': 'SVR SmartFill AI V5',
      'exported_at': lastBackupAt,
      'organization': session?.orgName ?? 'SVR Agency',
      'profiles': profiles.map((e) => e.toJson()).toList(),
      'documents': documents.map((e) => e.toJson()).toList(),
      'templates': templates.map((e) => e.toJson()).toList(),
      'forms': forms.map((e) => e.toJson()).toList(),
      'team': team.map((e) => e.toJson()).toList(),
      'audit': auditEvents.map((e) => e.toJson()).toList(),
    });
  }

  Future<bool> restoreBackupJson(String rawJson) async {
    try {
      final map = jsonDecode(rawJson) as Map<String, dynamic>;
      if (map['profiles'] is List) {
        profiles = (map['profiles'] as List)
            .map((e) => ProfileItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      }
      if (map['documents'] is List) {
        documents = (map['documents'] as List)
            .map((e) => DocumentItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      }
      if (map['templates'] is List) {
        templates = (map['templates'] as List)
            .map((e) => FormTemplate.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      }
      if (map['forms'] is List) {
        forms = (map['forms'] as List)
            .map((e) => FormRecord.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      }
      _logDemo('backup.restored', 'Restored workspace from JSON snapshot');
      await refreshAll();
      return true;
    } catch (_) {
      return false;
    }
  }

  // ---- REPORTS CSV EXPORT (PDF 4.8) ----
  String exportCsvReport() {
    final buf = StringBuffer();
    buf.writeln('Section,Title/Name,Category/Status,Details,Updated');
    for (final p in profiles) {
      buf.writeln('Profile,"${p.displayName}","${p.department}","${p.phone} | ${p.fields['aadhaar_masked'] ?? ''}","${p.updatedAt}"');
    }
    for (final d in documents) {
      buf.writeln('Document,"${d.filename}","${d.docType} / ${d.status}","Confidence ${d.confidence}%","${d.createdAt}"');
    }
    for (final f in forms) {
      buf.writeln('Form,"${f.title}","${f.status}","${f.data.length} fields (tpl v${f.templateVersion})","${f.createdAt}"');
    }
    _logDemo('report.exported', 'CSV summary report generated');
    _saveDemoStore();
    notifyListeners();
    return buf.toString();
  }

  // ---- WHATSAPP BUSINESS INTAKE (PDF 4.10) ----
  Future<void> simulateWhatsAppIncoming({required String sender, required String filename}) async {
    whatsappInbox.insert(
      0,
      WhatsAppIntakeItem(
        id: _id('wa'),
        sender: sender,
        filename: filename,
        consentGranted: true,
        receivedAt: DateTime.now().toIso8601String(),
        status: 'pending_review',
      ),
    );
    _logDemo('whatsapp.received', '$sender → $filename (consent recorded)');
    await _saveDemoStore();
    notifyListeners();
  }

  Future<DocumentItem> importWhatsAppItem(WhatsAppIntakeItem item) async {
    final idx = whatsappInbox.indexWhere((w) => w.id == item.id);
    if (idx >= 0) {
      whatsappInbox[idx] = whatsappInbox[idx].copyWith(status: 'imported');
    }
    final text =
        'Name: Incoming Employee\nPhone: ${item.sender}\nSource: WhatsApp Business API (Consent Verified)\nNote: Please verify all scanned fields before approval.';
    return uploadDocument(
      filename: item.filename,
      bytes: Uint8List.fromList(text.codeUnits),
      docType: detectDocType(item.filename, text),
      mockOcrText: text,
      source: 'whatsapp',
      confidence: 82,
    );
  }

  // ---- PROFILES ----
  Future<void> saveProfile({
    String? existingId,
    required String label,
    String department = 'Operations',
    required Map<String, String> fields,
  }) async {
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
            department: department,
            fields: safeFields,
            updatedAt: DateTime.now().toIso8601String(),
          );
          _logDemo('profile.updated', label);
          _enqueueIfOffline('profile.update', label);
        }
      } else {
        profiles.insert(
          0,
          ProfileItem(
            id: _id('prof'),
            label: label,
            department: department,
            fields: safeFields,
            updatedAt: DateTime.now().toIso8601String(),
          ),
        );
        _logDemo('profile.created', label);
        _enqueueIfOffline('profile.create', label);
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
    if (found.isNotEmpty) {
      _logDemo('profile.deleted', found.first.label);
      _enqueueIfOffline('profile.delete', found.first.label);
    }
    await refreshAll();
  }

  // ---- DOCUMENTS ----
  Future<DocumentItem> uploadDocument({
    required String filename,
    required Uint8List bytes,
    String? docType,
    String? profileId,
    String? mockOcrText,
    int confidence = 90,
    bool isBlurry = false,
    String? expiryDate,
    String source = 'upload',
  }) async {
    if (isDemo) {
      final text = mockOcrText ??
          'Document: $filename\nStatus: Needs human verification\nName: Please verify from scan\nFather Name: \nDOB: \nPhone: \nAddress: \n[OCR_PREVIEW] Configure Tesseract eng+hin on FastAPI backend for live server-side extraction.';
      final item = DocumentItem(
        id: _id('doc'),
        filename: filename,
        status: 'needs_review',
        createdAt: DateTime.now().toIso8601String(),
        docType: docType ?? detectDocType(filename, text),
        profileId: profileId,
        confidence: confidence,
        isBlurry: isBlurry,
        expiryDate: expiryDate,
        source: source,
        sizeBytes: bytes.length,
        extractedText: text,
      );
      documents.insert(0, item);
      _logDemo('document.uploaded', '$filename (${item.docType})');
      _enqueueIfOffline('document.upload', filename);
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
    String? docType,
    String? profileId,
  }) async {
    final idx = documents.indexWhere((d) => d.id == id);
    if (idx < 0) return;
    documents[idx] = documents[idx].copyWith(
      status: status,
      extractedText: extractedText,
      docType: docType,
      profileId: profileId,
    );
    if (isDemo) {
      _logDemo('document.$status', documents[idx].filename);
      _enqueueIfOffline('document.$status', documents[idx].filename);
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
          department: t.department,
          version: t.version,
          fields: t.fields,
        ),
      );
      _logDemo('template.created', '${t.title} (v${t.version})');
      _enqueueIfOffline('template.create', t.title);
      await refreshAll();
      return;
    }
    await api.createTemplate(t);
    await refreshAll();
  }

  Future<void> bumpTemplateVersion(String id) async {
    if (!isDemo) return;
    final idx = templates.indexWhere((t) => t.id == id);
    if (idx < 0) return;
    final old = templates[idx];
    templates[idx] = FormTemplate(
      id: old.id,
      title: old.title,
      category: old.category,
      department: old.department,
      version: old.version + 1,
      fields: old.fields,
    );
    _logDemo('template.versioned', '${old.title} → v${old.version + 1}');
    await refreshAll();
  }

  // ---- FORMS ----
  Future<void> createForm({
    required String title,
    String? templateId,
    int templateVersion = 1,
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
          templateVersion: templateVersion,
          data: data,
          status: status,
          createdAt: DateTime.now().toIso8601String(),
        ),
      );
      _logDemo('form.created', '$title ($status)');
      _enqueueIfOffline('form.create', title);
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
    _enqueueIfOffline('form.$status', forms[idx].title);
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

  // ---- SMART AUTO-FILL MATCHING (returns mapped + unmapped keys for Preview!) ----
  (int, List<String>) matchProfileToTemplate({
    required ProfileItem profile,
    required List<TemplateField> fields,
    required Map<String, TextEditingController> controllers,
  }) {
    int filled = 0;
    final unmapped = <String>[];
    String norm(String s) => s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    final pEntries = profile.fields.entries.where((e) => e.value.trim().isNotEmpty).toList();

    for (final tf in fields) {
      if (tf.type == 'checkbox') {
        unmapped.add(tf.label);
        continue;
      }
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
        if (pk == 'nominee' && tKey.contains('nominee')) return true;
        if (pk == 'emergencycontact' && tKey.contains('emergency')) return true;
        return pk.length > 3 && (tKey.contains(pk) || pk.contains(tKey) || tLbl.contains(pk));
      }).toList();
      if (match.isNotEmpty) {
        ctrl.text = match.first.value;
        filled++;
      } else {
        unmapped.add(tf.label);
      }
    }
    return (filled, unmapped);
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
    if (auditEvents.length > 80) auditEvents = auditEvents.sublist(0, 80);
  }

  void _recomputeStats() {
    stats = DashboardStats(
      profiles: profiles.length,
      documents: documents.length,
      templates: templates.length,
      forms: forms.length,
      needsReview: documents.where((d) => !d.isVerified).length,
      plan: session?.plan ?? 'professional',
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
      syncQueue = (map['syncQueue'] as List? ?? [])
          .map((e) => SyncQueueItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      syncConflicts = (map['syncConflicts'] as List? ?? [])
          .map((e) => SyncConflict.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      whatsappInbox = (map['whatsappInbox'] as List? ?? [])
          .map((e) => WhatsAppIntakeItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      lastBackupAt = map['lastBackupAt']?.toString() ?? '';
      lastSyncAt = map['lastSyncAt']?.toString() ?? '';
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
      'syncQueue': syncQueue.map((e) => e.toJson()).toList(),
      'syncConflicts': syncConflicts.map((e) => e.toJson()).toList(),
      'whatsappInbox': whatsappInbox.map((e) => e.toJson()).toList(),
      'lastBackupAt': lastBackupAt,
      'lastSyncAt': lastSyncAt,
    });
    await _prefs?.setString(_kDemoStore, payload);
  }

  void _seedDemo() {
    final now = DateTime.now();
    lastSyncAt = now.subtract(const Duration(minutes: 12)).toIso8601String();
    lastBackupAt = now.subtract(const Duration(hours: 18)).toIso8601String();

    profiles = [
      ProfileItem(
        id: 'prof_1',
        label: 'Site Supervisor — Arjun',
        department: 'Site Operations',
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
          'nominee': 'Sunita Sharma (Spouse)',
          'emergency_contact': '+91 98765 00112',
          'aadhaar_masked': 'XXXX-XXXX-4821',
          'pan_masked': 'XXXXX1234K',
        },
      ),
      ProfileItem(
        id: 'prof_2',
        label: 'HR Executive — Priya Nair',
        department: 'Accounts & HR',
        updatedAt: now.subtract(const Duration(days: 1)).toIso8601String(),
        fields: {
          'name': 'Priya Nair',
          'father_name': 'Suresh Nair',
          'dob': '1997-11-04',
          'phone': '+91 98201 55412',
          'email': 'priya.nair@svragency.in',
          'address': '14 MG Road, Indiranagar, Bengaluru 560038',
          'city': 'Bengaluru',
          'designation': 'Accounts Executive',
          'nominee': 'Suresh Nair (Father)',
          'emergency_contact': '+91 98201 00991',
          'aadhaar_masked': 'XXXX-XXXX-7094',
        },
      ),
      ProfileItem(
        id: 'prof_3',
        label: 'Contractor — Ramesh Yadav',
        department: 'Labour Pool',
        updatedAt: now.subtract(const Duration(days: 2)).toIso8601String(),
        fields: {
          'name': 'Ramesh Yadav',
          'father_name': 'Ramnath Yadav',
          'dob': '1989-02-27',
          'phone': '+91 97112 88309',
          'address': 'Gali 7, Civil Lines, Jaipur, RJ 302006',
          'city': 'Jaipur',
          'designation': 'Electrical Technician',
          'emergency_contact': '+91 97112 11120',
          'aadhaar_masked': 'XXXX-XXXX-3318',
        },
      ),
    ];

    documents = [
      DocumentItem(
        id: 'doc_1',
        filename: 'arjun_aadhaar_masked.pdf',
        docType: 'Aadhaar',
        profileId: 'prof_1',
        confidence: 94,
        isBlurry: false,
        status: 'needs_review',
        sizeBytes: 428190,
        createdAt: now.subtract(const Duration(minutes: 45)).toIso8601String(),
        extractedText:
            'Name: Arjun Sharma\nFather Name: Mahesh Sharma\nDOB: 1994-06-19\nPhone: +91 98765 43210\nAddress: Plot 42, Sector 18, Noida, UP 201301\nAadhaar: XXXX-XXXX-4821\nNote: Sample intentionally differs by 1 day on DOB to showcase AI Conflict Detection!',
      ),
      DocumentItem(
        id: 'doc_2',
        filename: 'ramesh_labour_card_blur.jpg',
        docType: 'Labour Card',
        profileId: 'prof_3',
        confidence: 62,
        isBlurry: true,
        expiryDate: DateTime.now().add(const Duration(days: 21)).toIso8601String().split('T').first,
        status: 'needs_review',
        sizeBytes: 892400,
        createdAt: now.subtract(const Duration(hours: 5)).toIso8601String(),
        extractedText:
            'Name: Ramesh Yadav\nFather Name: Ramnath Yadav\nDOB: 1989-02-27\nPhone: +91 97112 88309\nAddress: Gali 7, Civil Lines, Jaipur, RJ 302006\nTrade: Electrical Technician',
      ),
      DocumentItem(
        id: 'doc_3',
        filename: 'priya_joining_letter.pdf',
        docType: 'Joining Document',
        profileId: 'prof_2',
        confidence: 98,
        status: 'verified',
        sizeBytes: 215040,
        createdAt: now.subtract(const Duration(days: 1)).toIso8601String(),
        extractedText:
            'Name: Priya Nair\nRole: Accounts Executive\nEmail: priya.nair@svragency.in\nPhone: +91 98201 55412\nVerified by Rohit Verma.',
      ),
      DocumentItem(
        id: 'doc_4',
        filename: 'arjun_pan_card.jpg',
        docType: 'PAN',
        profileId: 'prof_1',
        confidence: 91,
        status: 'verified',
        sizeBytes: 312000,
        createdAt: now.subtract(const Duration(days: 2)).toIso8601String(),
        extractedText: 'Name: Arjun Sharma\nPAN: XXXXX1234K\nDOB: 1994-06-18',
      ),
    ];

    templates = const [
      FormTemplate(
        id: 'tpl_joining',
        title: 'Employee Joining & Biodata',
        category: 'company',
        department: 'HR & Onboarding',
        version: 2,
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
              options: ['Site Supervisor', 'Accounts Executive', 'Electrical Technician', 'HR Officer']),
          TemplateField(key: 'nominee', label: 'Nominee Name & Relation', type: 'text'),
          TemplateField(key: 'emergency_contact', label: 'Emergency Contact', type: 'tel', requiredField: true),
          TemplateField(key: 'address', label: 'Current Address', type: 'textarea'),
          TemplateField(key: 'declaration', label: 'I confirm details were manually verified', type: 'checkbox', requiredField: true),
        ],
      ),
      FormTemplate(
        id: 'tpl_labour',
        title: 'Labour Registration Sheet',
        category: 'labour',
        department: 'Site Labour',
        version: 1,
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
          TemplateField(key: 'emergency_contact', label: 'Emergency Phone', type: 'tel'),
          TemplateField(key: 'address', label: 'Permanent Address', type: 'textarea'),
        ],
      ),
      FormTemplate(
        id: 'tpl_attendance',
        title: 'Daily Attendance Log',
        category: 'attendance',
        department: 'Site Operations',
        version: 1,
        fields: [
          TemplateField(key: 'full_name', label: 'Employee Name', type: 'text', requiredField: true),
          TemplateField(key: 'date', label: 'Work Date', type: 'date', requiredField: true),
          TemplateField(
              key: 'shift',
              label: 'Shift',
              type: 'select',
              options: ['Day Shift (9AM-6PM)', 'Evening Shift', 'Night Shift']),
          TemplateField(key: 'hours', label: 'Hours Worked', type: 'number', requiredField: true),
          TemplateField(key: 'present_confirmed', label: 'Supervisor attendance sign-off', type: 'checkbox', requiredField: true),
        ],
      ),
      FormTemplate(
        id: 'tpl_leave',
        title: 'Leave Application Form',
        category: 'leave',
        department: 'HR & Onboarding',
        version: 1,
        fields: [
          TemplateField(key: 'full_name', label: 'Employee Name', type: 'text', requiredField: true),
          TemplateField(key: 'phone', label: 'Contact Phone', type: 'tel'),
          TemplateField(key: 'from_date', label: 'Leave From', type: 'date', requiredField: true),
          TemplateField(key: 'to_date', label: 'Leave To', type: 'date', requiredField: true),
          TemplateField(
              key: 'leave_type',
              label: 'Leave Type',
              type: 'select',
              options: ['Casual Leave', 'Sick Leave', 'Paid Leave', 'Unpaid Leave']),
          TemplateField(key: 'reason', label: 'Reason', type: 'textarea', requiredField: true),
        ],
      ),
      FormTemplate(
        id: 'tpl_advance',
        title: 'Salary / Advance Request',
        category: 'advance',
        department: 'Accounts & HR',
        version: 1,
        fields: [
          TemplateField(key: 'full_name', label: 'Employee Name', type: 'text', requiredField: true),
          TemplateField(key: 'phone', label: 'Mobile Number', type: 'tel'),
          TemplateField(key: 'amount_inr', label: 'Requested Amount (INR)', type: 'number', requiredField: true),
          TemplateField(key: 'repayment_date', label: 'Repayment Date', type: 'date'),
          TemplateField(key: 'reason', label: 'Purpose / Remarks', type: 'textarea', requiredField: true),
        ],
      ),
      FormTemplate(
        id: 'tpl_vendor',
        title: 'Vendor KYC Intake',
        category: 'government',
        department: 'Compliance',
        version: 1,
        fields: [
          TemplateField(key: 'name', label: 'Authorized Person', type: 'text', requiredField: true),
          TemplateField(key: 'company_name', label: 'Company / Firm Name', type: 'text'),
          TemplateField(key: 'phone', label: 'Mobile Number', type: 'tel'),
          TemplateField(key: 'pan_masked', label: 'PAN (Masked)', type: 'text'),
          TemplateField(key: 'address', label: 'Registered Address', type: 'textarea'),
        ],
      ),
    ];

    forms = [
      FormRecord(
        id: 'frm_1',
        title: 'Arjun Sharma — Joining & Biodata',
        templateId: 'tpl_joining',
        templateVersion: 2,
        status: 'review',
        createdAt: now.subtract(const Duration(hours: 1)).toIso8601String(),
        data: {
          'full_name': 'Arjun Sharma',
          'father_name': 'Mahesh Sharma',
          'dob': '1994-06-18',
          'phone': '+91 98765 43210',
          'designation': 'Site Supervisor',
          'nominee': 'Sunita Sharma (Spouse)',
          'emergency_contact': '+91 98765 00112',
          'declaration': 'true',
        },
      ),
      FormRecord(
        id: 'frm_2',
        title: 'Ramesh Yadav — Advance Request',
        templateId: 'tpl_advance',
        templateVersion: 1,
        status: 'draft',
        createdAt: now.subtract(const Duration(hours: 6)).toIso8601String(),
        data: {
          'full_name': 'Ramesh Yadav',
          'phone': '+91 97112 88309',
          'amount_inr': '5000',
          'reason': 'Travel allowance for Jaipur site',
        },
      ),
      FormRecord(
        id: 'frm_3',
        title: 'Priya Nair — HR Onboarding',
        templateId: 'tpl_joining',
        templateVersion: 2,
        status: 'approved',
        createdAt: now.subtract(const Duration(days: 1)).toIso8601String(),
        data: {
          'full_name': 'Priya Nair',
          'email': 'priya.nair@svragency.in',
          'phone': '+91 98201 55412',
          'designation': 'Accounts Executive',
          'declaration': 'true',
        },
      ),
    ];

    team = const [
      TeamMember(id: 'mem_1', name: 'Rohit Verma', email: 'rohit@svragency.in', role: 'owner'),
      TeamMember(id: 'mem_2', name: 'Neha Kulkarni', email: 'neha@svragency.in', role: 'admin'),
      TeamMember(id: 'mem_3', name: 'Sanjay Patel', email: 'sanjay@svragency.in', role: 'hr_supervisor'),
      TeamMember(id: 'mem_4', name: 'Vikram Singh', email: 'vikram@svragency.in', role: 'staff'),
    ];

    syncConflicts = const [
      SyncConflict(
        id: 'cf_1',
        entity: 'Arjun Sharma (Profile)',
        field: 'dob',
        localValue: '1994-06-18',
        serverValue: '1994-06-19',
      ),
    ];

    whatsappInbox = [
      WhatsAppIntakeItem(
        id: 'wa_1',
        sender: '+91 98111 22334',
        filename: 'deepak_aadhaar_consent.jpg',
        consentGranted: true,
        receivedAt: now.subtract(const Duration(minutes: 28)).toIso8601String(),
      ),
    ];

    auditEvents = [
      AuditEvent(
        action: 'whatsapp.received',
        detail: '+91 98111 22334 → deepak_aadhaar_consent.jpg',
        createdAt: now.subtract(const Duration(minutes: 28)).toIso8601String(),
      ),
      AuditEvent(
        action: 'document.uploaded',
        detail: 'arjun_aadhaar_masked.pdf (Aadhaar)',
        createdAt: now.subtract(const Duration(minutes: 45)).toIso8601String(),
      ),
      AuditEvent(
        action: 'conflict.detected',
        detail: 'DOB mismatch on Arjun Sharma (1994-06-18 vs 1994-06-19)',
        createdAt: now.subtract(const Duration(minutes: 44)).toIso8601String(),
      ),
      AuditEvent(
        action: 'form.created',
        detail: 'Arjun Sharma — Joining & Biodata (v2)',
        createdAt: now.subtract(const Duration(hours: 1)).toIso8601String(),
      ),
      AuditEvent(
        action: 'document.verified',
        detail: 'priya_joining_letter.pdf',
        createdAt: now.subtract(const Duration(days: 1)).toIso8601String(),
      ),
    ];
  }
}
