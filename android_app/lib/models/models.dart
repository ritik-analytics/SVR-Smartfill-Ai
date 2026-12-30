import 'dart:convert';

/// Masks sensitive Indian identifiers (Aadhaar 12-digit / PAN 10-char) by default.
String maskSensitiveId(String raw) {
  final cleaned = raw.trim();
  if (cleaned.isEmpty) return '';
  final digits = cleaned.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.length >= 12) {
    return 'XXXX-XXXX-${digits.substring(digits.length - 4)}';
  }
  if (RegExp(r'^[A-Za-z]{5}[0-9]{4}[A-Za-z]$').hasMatch(cleaned)) {
    return 'XXXXX${cleaned.substring(5).toUpperCase()}';
  }
  return cleaned;
}

/// Auto-suggests document type per PDF section 4.1.
String detectDocType(String filename, String text) {
  final hay = '${filename.toLowerCase()} ${text.toLowerCase()}';
  if (hay.contains('aadhaar') || hay.contains('aadhar') || hay.contains('uidai')) {
    return 'Aadhaar';
  }
  if (hay.contains('pan') || RegExp(r'\b[a-z]{5}[0-9]{4}[a-z]\b').hasMatch(hay)) {
    return 'PAN';
  }
  if (hay.contains('voter') || hay.contains('epic')) return 'Voter ID';
  if (hay.contains('passport')) return 'Passport';
  if (hay.contains('marksheet') || hay.contains('10th') || hay.contains('12th') || hay.contains('degree')) {
    return 'Marksheet';
  }
  if (hay.contains('labour') || hay.contains('labor') || hay.contains('shram')) {
    return 'Labour Card';
  }
  if (hay.contains('joining') || hay.contains('offer') || hay.contains('hr') || hay.contains('biodata')) {
    return 'Joining Document';
  }
  return 'KYC / General';
}

/// Safely extracts key-value suggestions from OCR text for human review.
Map<String, String> suggestFieldsFromOcr(String text) {
  final result = <String, String>{};
  final lines = LineSplitter.split(text).map((l) => l.trim()).where((l) => l.isNotEmpty);
  for (final line in lines) {
    if (!line.contains(':')) continue;
    final parts = line.split(':');
    final key = parts.first.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');
    final value = parts.sublist(1).join(':').trim();
    if (key.isEmpty || value.isEmpty) continue;
    if ((key.contains('name') || key == 'naam') && !key.contains('father') && !key.contains('nominee')) {
      result['name'] = value;
    } else if (key.contains('father') || key.contains('guardian')) {
      result['father_name'] = value;
    } else if (key.contains('nominee')) {
      result['nominee'] = value;
    } else if (key.contains('emergency')) {
      result['emergency_contact'] = value;
    } else if (key.contains('dob') || key.contains('birth')) {
      result['dob'] = value;
    } else if (key.contains('phone') || key.contains('mobile') || key.contains('contact')) {
      result['phone'] = value;
    } else if (key.contains('address') || key.contains('pata')) {
      result['address'] = value;
    } else if (key.contains('aadhaar') || key.contains('aadhar') || key.contains('uid')) {
      result['aadhaar_masked'] = maskSensitiveId(value);
    } else if (key.contains('pan')) {
      result['pan_masked'] = maskSensitiveId(value);
    } else if (key.contains('email')) {
      result['email'] = value;
    } else if (key.contains('trade') || key.contains('role') || key.contains('designation')) {
      result['designation'] = value;
    }
  }
  return result;
}

class ValidationIssue {
  final String severity; // error | warning | info
  final String title;
  final String detail;
  final String? suggestion;

  const ValidationIssue({
    required this.severity,
    required this.title,
    required this.detail,
    this.suggestion,
  });
}

bool isValidIsoDate(String raw) {
  final s = raw.trim();
  if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(s)) return false;
  final dt = DateTime.tryParse(s);
  return dt != null && dt.year >= 1920 && dt.year <= 2040;
}

/// Validates OCR document quality, conflicts with linked profile, expiry & duplicates (PDF 4.1 & 4.5).
List<ValidationIssue> analyzeDocument(
  DocumentItem doc, {
  required List<DocumentItem> allDocs,
  ProfileItem? linkedProfile,
}) {
  final issues = <ValidationIssue>[];
  if (doc.confidence < 75) {
    issues.add(ValidationIssue(
      severity: 'warning',
      title: 'Low OCR confidence (${doc.confidence}%)',
      detail: 'Image may be blurry, skewed, or dimly lit. Verify every character manually.',
      suggestion: 'Re-scan in bright light or edit fields before approving.',
    ));
  }
  if (doc.isBlurry) {
    issues.add(const ValidationIssue(
      severity: 'warning',
      title: 'Blur image detected',
      detail: 'Scan sharpness fell below recommended quality threshold.',
      suggestion: 'Retake a flat photo without glare.',
    ));
  }
  final dupes = allDocs
      .where((d) => d.id != doc.id && d.filename.toLowerCase() == doc.filename.toLowerCase())
      .length;
  if (dupes > 0) {
    issues.add(ValidationIssue(
      severity: 'warning',
      title: 'Duplicate file warning',
      detail: 'Another record with filename "${doc.filename}" already exists in this workspace.',
      suggestion: 'Keep only the latest verified scan.',
    ));
  }
  if (doc.expiryDate != null && doc.expiryDate!.isNotEmpty) {
    final dt = DateTime.tryParse(doc.expiryDate!);
    if (dt != null) {
      final days = dt.difference(DateTime.now()).inDays;
      if (days < 0) {
        issues.add(ValidationIssue(
          severity: 'error',
          title: 'Document expired',
          detail: 'Expiry date ${doc.expiryDate} has passed.',
          suggestion: 'Request an updated copy from the employee.',
        ));
      } else if (days <= 45) {
        issues.add(ValidationIssue(
          severity: 'warning',
          title: 'Expiring soon ($days days left)',
          detail: 'Valid until ${doc.expiryDate}.',
          suggestion: 'Schedule renewal reminder.',
        ));
      }
    }
  }
  final suggested = suggestFieldsFromOcr(doc.extractedText);
  if (suggested['dob'] != null && !isValidIsoDate(suggested['dob']!)) {
    issues.add(ValidationIssue(
      severity: 'warning',
      title: 'Date format check (DOB)',
      detail: 'Detected DOB "${suggested['dob']}" is not in standard YYYY-MM-DD format.',
      suggestion: 'Convert to YYYY-MM-DD before saving to profile.',
    ));
  }
  if (linkedProfile != null) {
    final pDob = linkedProfile.fields['dob']?.trim() ?? '';
    final dDob = suggested['dob']?.trim() ?? '';
    if (pDob.isNotEmpty && dDob.isNotEmpty && pDob != dDob) {
      issues.add(ValidationIssue(
        severity: 'error',
        title: 'DOB conflict with profile',
        detail: 'Document shows "$dDob", profile "${linkedProfile.displayName}" has "$pDob".',
        suggestion: 'Verify original ID card and update the incorrect record.',
      ));
    }
    final pName = linkedProfile.fields['name']?.trim().toLowerCase() ?? '';
    final dName = suggested['name']?.trim().toLowerCase() ?? '';
    if (pName.isNotEmpty && dName.isNotEmpty && pName != dName) {
      issues.add(ValidationIssue(
        severity: 'warning',
        title: 'Name mismatch warning',
        detail: 'Document shows "${suggested['name']}", profile has "${linkedProfile.displayName}".',
        suggestion: 'Check spelling before approving autofill.',
      ));
    }
  }
  return issues;
}

/// Validates a dynamic form submission against template rules (PDF 4.5 & 4.6).
List<ValidationIssue> validateFormData(FormTemplate? tpl, Map<String, String> values) {
  final issues = <ValidationIssue>[];
  if (tpl == null) return issues;
  for (final f in tpl.fields) {
    final val = values[f.key]?.trim() ?? '';
    if (f.requiredField && (val.isEmpty || (f.type == 'checkbox' && val != 'true'))) {
      issues.add(ValidationIssue(
        severity: 'error',
        title: 'Required field missing',
        detail: '"${f.label}" must be completed before approval.',
        suggestion: 'Fill manually or auto-fill from a verified profile.',
      ));
    } else if (val.isNotEmpty) {
      if (f.type == 'date' && !isValidIsoDate(val)) {
        issues.add(ValidationIssue(
          severity: 'warning',
          title: 'Invalid date format',
          detail: '"${f.label}" should use YYYY-MM-DD (got "$val").',
          suggestion: 'Use the calendar picker.',
        ));
      } else if (f.type == 'email' && !val.contains('@')) {
        issues.add(ValidationIssue(
          severity: 'warning',
          title: 'Email format warning',
          detail: '"$val" does not look like a valid email address.',
        ));
      } else if (f.type == 'tel' && val.replaceAll(RegExp(r'[^0-9]'), '').length < 10) {
        issues.add(ValidationIssue(
          severity: 'warning',
          title: 'Phone number too short',
          detail: '"${f.label}" has fewer than 10 digits.',
        ));
      } else if (f.type == 'number' && num.tryParse(val) == null) {
        issues.add(ValidationIssue(
          severity: 'warning',
          title: 'Numeric value expected',
          detail: '"${f.label}" must contain a valid number.',
        ));
      }
    }
  }
  return issues;
}

/// Role metadata per PDF Section 3 (5 exact roles).
class RoleSpec {
  final String id;
  final String title;
  final String summary;
  final bool canManageBilling;
  final bool canManageUsers;
  final bool canManageTemplates;
  final bool canExportReports;
  final bool canDelete;

  const RoleSpec({
    required this.id,
    required this.title,
    required this.summary,
    this.canManageBilling = false,
    this.canManageUsers = false,
    this.canManageTemplates = false,
    this.canExportReports = false,
    this.canDelete = false,
  });

  static const List<RoleSpec> all = [
    RoleSpec(
      id: 'owner',
      title: 'Owner',
      summary: 'Workspace, plan, billing, admins & global settings',
      canManageBilling: true,
      canManageUsers: true,
      canManageTemplates: true,
      canExportReports: true,
      canDelete: true,
    ),
    RoleSpec(
      id: 'admin',
      title: 'Company Admin',
      summary: 'Users, permissions, templates, reports & company settings',
      canManageUsers: true,
      canManageTemplates: true,
      canExportReports: true,
      canDelete: true,
    ),
    RoleSpec(
      id: 'hr_supervisor',
      title: 'HR / Supervisor',
      summary: 'Employee profiles, documents, forms & assigned requests',
      canExportReports: true,
    ),
    RoleSpec(
      id: 'staff',
      title: 'Staff',
      summary: 'Assigned profiles/forms & permitted actions only',
    ),
    RoleSpec(
      id: 'individual',
      title: 'Individual User',
      summary: 'Own profile, documents & personal forms only',
    ),
  ];

  static RoleSpec byId(String id) =>
      all.firstWhere((r) => r.id == id.toLowerCase(), orElse: () => all[2]);
}

/// Voice command parser per PDF Section 4.7.
class VoiceAction {
  final String actionType; // navigate | create_profile | export_report | sync_now | pending_reviews | help
  final String title;
  final String description;
  final bool sensitive;
  final Map<String, String> payload;

  const VoiceAction({
    required this.actionType,
    required this.title,
    required this.description,
    this.sensitive = false,
    this.payload = const {},
  });
}

VoiceAction parseVoiceCommand(String transcript) {
  final lower = transcript.toLowerCase();
  if (lower.contains('name:')) {
    final fields = suggestFieldsFromOcr(transcript);
    final nm = fields['name'] ?? 'Voice Draft Profile';
    return VoiceAction(
      actionType: 'create_profile',
      title: 'Create Employee Profile',
      description: 'Save "$nm" with ${fields.length} extracted field(s) (IDs masked).',
      payload: fields,
    );
  }
  if (lower.contains('export') || lower.contains('report') || lower.contains('csv') || lower.contains('रिपोर्ट')) {
    return const VoiceAction(
      actionType: 'export_report',
      title: 'Export CSV Report',
      description: 'Generate workspace summary report (sensitive action — confirmation required).',
      sensitive: true,
    );
  }
  if (lower.contains('pending') || lower.contains('review') || lower.contains('समीक्षा') || lower.contains('बाकी')) {
    return const VoiceAction(
      actionType: 'pending_reviews',
      title: 'Open Pending OCR Reviews',
      description: 'Switch to Documents tab filtered by Needs Review.',
    );
  }
  if (lower.contains('sync') || lower.contains('backup') || lower.contains('सिंक')) {
    return const VoiceAction(
      actionType: 'sync_now',
      title: 'Run Cloud Sync Queue',
      description: 'Flush queued offline changes and verify backup status.',
    );
  }
  if (lower.contains('profile') || lower.contains('employee') || lower.contains('प्रोफाइल') || lower.contains('कर्मचारी')) {
    return const VoiceAction(
      actionType: 'navigate',
      title: 'Open Employee Profiles',
      description: 'Navigate to Profile Vault.',
      payload: {'tab': '3'},
    );
  }
  if (lower.contains('form') || lower.contains('joining') || lower.contains('फॉर्म')) {
    return const VoiceAction(
      actionType: 'navigate',
      title: 'Open Smart Forms',
      description: 'Navigate to Dynamic Forms & Auto-Fill.',
      payload: {'tab': '2'},
    );
  }
  return const VoiceAction(
    actionType: 'help',
    title: 'Command not recognized',
    description: 'Try: "open employee profile", "pending reviews", "export report", "sync now", or "Name: ..."',
  );
}

class UserSession {
  final String token;
  final String userId;
  final String name;
  final String email;
  final String orgId;
  final String orgName;
  final String role;
  final String plan;
  final bool isDemo;

  const UserSession({
    required this.token,
    required this.userId,
    required this.name,
    required this.email,
    required this.orgId,
    required this.orgName,
    required this.role,
    required this.plan,
    this.isDemo = false,
  });

  UserSession copyWith({String? role, String? plan}) => UserSession(
        token: token,
        userId: userId,
        name: name,
        email: email,
        orgId: orgId,
        orgName: orgName,
        role: role ?? this.role,
        plan: plan ?? this.plan,
        isDemo: isDemo,
      );

  Map<String, dynamic> toJson() => {
        'token': token,
        'userId': userId,
        'name': name,
        'email': email,
        'orgId': orgId,
        'orgName': orgName,
        'role': role,
        'plan': plan,
        'isDemo': isDemo,
      };

  factory UserSession.fromJson(Map<String, dynamic> json) => UserSession(
        token: json['token']?.toString() ?? '',
        userId: json['userId']?.toString() ?? '',
        name: json['name']?.toString() ?? 'User',
        email: json['email']?.toString() ?? '',
        orgId: json['orgId']?.toString() ?? '',
        orgName: json['orgName']?.toString() ?? 'SVR Agency',
        role: json['role']?.toString() ?? 'owner',
        plan: json['plan']?.toString() ?? 'professional',
        isDemo: json['isDemo'] == true,
      );
}

class DashboardStats {
  final int profiles;
  final int documents;
  final int templates;
  final int forms;
  final int needsReview;
  final String plan;

  const DashboardStats({
    required this.profiles,
    required this.documents,
    required this.templates,
    required this.forms,
    required this.needsReview,
    required this.plan,
  });

  factory DashboardStats.fromJson(Map<String, dynamic> json) => DashboardStats(
        profiles: (json['profiles'] as num?)?.toInt() ?? 0,
        documents: (json['documents'] as num?)?.toInt() ?? 0,
        templates: (json['templates'] as num?)?.toInt() ?? 0,
        forms: (json['forms'] as num?)?.toInt() ?? 0,
        needsReview: (json['needs_review'] as num?)?.toInt() ?? 0,
        plan: json['plan']?.toString() ?? 'free',
      );
}

class ProfileItem {
  final String id;
  final String label;
  final String department;
  final Map<String, String> fields;
  final String updatedAt;

  const ProfileItem({
    required this.id,
    required this.label,
    this.department = 'Operations',
    required this.fields,
    required this.updatedAt,
  });

  String get displayName => fields['name']?.isNotEmpty == true ? fields['name']! : label;
  String get phone => fields['phone'] ?? '';
  String get city => fields['city'] ?? '';
  int get filledCount => fields.values.where((v) => v.trim().isNotEmpty).length;

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'department': department,
        'fields': fields,
        'updated_at': updatedAt,
      };

  factory ProfileItem.fromJson(Map<String, dynamic> json) {
    final raw = json['fields'];
    final map = <String, String>{};
    if (raw is Map) {
      for (final e in raw.entries) {
        map[e.key.toString()] = e.value?.toString() ?? '';
      }
    }
    return ProfileItem(
      id: json['id']?.toString() ?? '',
      label: json['label']?.toString() ?? 'Profile',
      department: json['department']?.toString() ?? 'Operations',
      fields: map,
      updatedAt: json['updated_at']?.toString() ?? DateTime.now().toIso8601String(),
    );
  }
}

class DocumentItem {
  final String id;
  final String filename;
  final String status; // needs_review | verified
  final String createdAt;
  final String extractedText;
  final String docType;
  final String? profileId;
  final int confidence; // 0..100
  final bool isBlurry;
  final String? expiryDate;
  final String source; // upload | camera | whatsapp
  final int? sizeBytes;

  const DocumentItem({
    required this.id,
    required this.filename,
    required this.status,
    required this.createdAt,
    required this.extractedText,
    this.docType = 'KYC / General',
    this.profileId,
    this.confidence = 91,
    this.isBlurry = false,
    this.expiryDate,
    this.source = 'upload',
    this.sizeBytes,
  });

  String get preview => extractedText.replaceAll('\n', ' ').trim();
  bool get isVerified => status == 'verified';

  DocumentItem copyWith({
    String? status,
    String? extractedText,
    String? docType,
    String? profileId,
    String? expiryDate,
  }) =>
      DocumentItem(
        id: id,
        filename: filename,
        status: status ?? this.status,
        createdAt: createdAt,
        extractedText: extractedText ?? this.extractedText,
        docType: docType ?? this.docType,
        profileId: profileId ?? this.profileId,
        confidence: confidence,
        isBlurry: isBlurry,
        expiryDate: expiryDate ?? this.expiryDate,
        source: source,
        sizeBytes: sizeBytes,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'filename': filename,
        'status': status,
        'created_at': createdAt,
        'text_preview': extractedText,
        'extracted_text': extractedText,
        'doc_type': docType,
        'profile_id': profileId,
        'confidence': confidence,
        'is_blurry': isBlurry,
        'expiry_date': expiryDate,
        'source': source,
        'size_bytes': sizeBytes,
      };

  factory DocumentItem.fromJson(Map<String, dynamic> json) {
    final fn = json['filename']?.toString() ?? 'document.pdf';
    final text = json['extracted_text']?.toString() ?? json['text_preview']?.toString() ?? '';
    return DocumentItem(
      id: json['id']?.toString() ?? '',
      filename: fn,
      status: json['status']?.toString() ?? 'needs_review',
      createdAt: json['created_at']?.toString() ?? DateTime.now().toIso8601String(),
      extractedText: text,
      docType: json['doc_type']?.toString() ?? detectDocType(fn, text),
      profileId: json['profile_id']?.toString(),
      confidence: (json['confidence'] as num?)?.toInt() ?? 90,
      isBlurry: json['is_blurry'] == true,
      expiryDate: json['expiry_date']?.toString(),
      source: json['source']?.toString() ?? 'upload',
      sizeBytes: (json['size_bytes'] as num?)?.toInt(),
    );
  }
}

class TemplateField {
  final String key;
  final String label;
  final String type; // text | date | tel | email | number | textarea | select | checkbox
  final bool requiredField;
  final List<String> options;

  const TemplateField({
    required this.key,
    required this.label,
    this.type = 'text',
    this.requiredField = false,
    this.options = const [],
  });

  Map<String, dynamic> toJson() => {
        'key': key,
        'label': label,
        'type': type,
        'required': requiredField,
        if (options.isNotEmpty) 'options': options,
      };

  factory TemplateField.fromJson(Map<String, dynamic> json) => TemplateField(
        key: json['key']?.toString() ?? 'field',
        label: json['label']?.toString() ?? json['key']?.toString() ?? 'Field',
        type: json['type']?.toString() ?? 'text',
        requiredField: json['required'] == true,
        options: (json['options'] is List)
            ? (json['options'] as List).map((e) => e.toString()).toList()
            : const [],
      );
}

class FormTemplate {
  final String id;
  final String title;
  final String category; // company | labour | attendance | leave | advance | government | general
  final String department;
  final int version;
  final List<TemplateField> fields;

  const FormTemplate({
    required this.id,
    required this.title,
    required this.category,
    this.department = 'All Departments',
    this.version = 1,
    required this.fields,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category,
        'department': department,
        'version': version,
        'fields': fields.map((f) => f.toJson()).toList(),
      };

  factory FormTemplate.fromJson(Map<String, dynamic> json) {
    final raw = json['fields'];
    final list = <TemplateField>[];
    if (raw is List) {
      for (final f in raw) {
        if (f is Map) {
          list.add(TemplateField.fromJson(Map<String, dynamic>.from(f)));
        }
      }
    }
    return FormTemplate(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Template',
      category: json['category']?.toString() ?? 'general',
      department: json['department']?.toString() ?? 'All Departments',
      version: (json['version'] as num?)?.toInt() ?? 1,
      fields: list,
    );
  }
}

class FormRecord {
  final String id;
  final String title;
  final String? templateId;
  final int templateVersion;
  final Map<String, String> data;
  final String status; // draft | review | approved | archived
  final String createdAt;

  const FormRecord({
    required this.id,
    required this.title,
    this.templateId,
    this.templateVersion = 1,
    required this.data,
    required this.status,
    required this.createdAt,
  });

  FormRecord copyWith({String? status, Map<String, String>? data}) => FormRecord(
        id: id,
        title: title,
        templateId: templateId,
        templateVersion: templateVersion,
        data: data ?? this.data,
        status: status ?? this.status,
        createdAt: createdAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'template_id': templateId,
        'template_version': templateVersion,
        'data': data,
        'status': status,
        'created_at': createdAt,
      };

  factory FormRecord.fromJson(Map<String, dynamic> json) {
    final raw = json['data'];
    final map = <String, String>{};
    if (raw is Map) {
      for (final e in raw.entries) {
        map[e.key.toString()] = e.value?.toString() ?? '';
      }
    }
    return FormRecord(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Form Record',
      templateId: json['template_id']?.toString(),
      templateVersion: (json['template_version'] as num?)?.toInt() ?? 1,
      data: map,
      status: json['status']?.toString() ?? 'draft',
      createdAt: json['created_at']?.toString() ?? DateTime.now().toIso8601String(),
    );
  }
}

class TeamMember {
  final String id;
  final String name;
  final String email;
  final String role;

  const TeamMember({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'role': role,
      };

  factory TeamMember.fromJson(Map<String, dynamic> json) => TeamMember(
        id: json['id']?.toString() ?? '',
        name: json['name']?.toString() ?? 'Member',
        email: json['email']?.toString() ?? '',
        role: json['role']?.toString() ?? 'staff',
      );
}

class BillingPlan {
  final String id;
  final String name;
  final int? priceInr;
  final String membersLimit;
  final String docsLimit;
  final String storageLimit;

  const BillingPlan({
    required this.id,
    required this.name,
    required this.priceInr,
    required this.membersLimit,
    required this.docsLimit,
    this.storageLimit = '1 GB',
  });

  String get priceLabel {
    if (priceInr == null) return 'Custom';
    if (priceInr == 0) return 'Free';
    return '₹$priceInr/mo';
  }

  factory BillingPlan.fromJson(Map<String, dynamic> json) {
    final limits = json['limits'] is Map ? json['limits'] as Map : const {};
    return BillingPlan(
      id: json['id']?.toString() ?? 'free',
      name: json['name']?.toString() ?? 'Plan',
      priceInr: (json['price'] as num?)?.toInt(),
      membersLimit: limits['members']?.toString() ?? '1',
      docsLimit: limits['documents_month']?.toString() ?? '30',
      storageLimit: limits['storage_gb']?.toString() ?? '2 GB',
    );
  }
}

class AuditEvent {
  final String action;
  final String detail;
  final String createdAt;

  const AuditEvent({
    required this.action,
    required this.detail,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'action': action,
        'detail': detail,
        'created_at': createdAt,
      };

  factory AuditEvent.fromJson(Map<String, dynamic> json) => AuditEvent(
        action: json['action']?.toString() ?? 'event',
        detail: json['detail']?.toString() ?? '',
        createdAt: json['created_at']?.toString() ?? DateTime.now().toIso8601String(),
      );
}

class SyncQueueItem {
  final String id;
  final String action;
  final String detail;
  final String createdAt;

  const SyncQueueItem({
    required this.id,
    required this.action,
    required this.detail,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'action': action,
        'detail': detail,
        'created_at': createdAt,
      };

  factory SyncQueueItem.fromJson(Map<String, dynamic> json) => SyncQueueItem(
        id: json['id']?.toString() ?? '',
        action: json['action']?.toString() ?? '',
        detail: json['detail']?.toString() ?? '',
        createdAt: json['created_at']?.toString() ?? DateTime.now().toIso8601String(),
      );
}

class SyncConflict {
  final String id;
  final String entity;
  final String field;
  final String localValue;
  final String serverValue;

  const SyncConflict({
    required this.id,
    required this.entity,
    required this.field,
    required this.localValue,
    required this.serverValue,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'entity': entity,
        'field': field,
        'localValue': localValue,
        'serverValue': serverValue,
      };

  factory SyncConflict.fromJson(Map<String, dynamic> json) => SyncConflict(
        id: json['id']?.toString() ?? '',
        entity: json['entity']?.toString() ?? '',
        field: json['field']?.toString() ?? '',
        localValue: json['localValue']?.toString() ?? '',
        serverValue: json['serverValue']?.toString() ?? '',
      );
}

class WhatsAppIntakeItem {
  final String id;
  final String sender;
  final String filename;
  final bool consentGranted;
  final String receivedAt;
  final String status; // pending_review | imported

  const WhatsAppIntakeItem({
    required this.id,
    required this.sender,
    required this.filename,
    required this.consentGranted,
    required this.receivedAt,
    this.status = 'pending_review',
  });

  WhatsAppIntakeItem copyWith({String? status}) => WhatsAppIntakeItem(
        id: id,
        sender: sender,
        filename: filename,
        consentGranted: consentGranted,
        receivedAt: receivedAt,
        status: status ?? this.status,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'sender': sender,
        'filename': filename,
        'consentGranted': consentGranted,
        'receivedAt': receivedAt,
        'status': status,
      };

  factory WhatsAppIntakeItem.fromJson(Map<String, dynamic> json) => WhatsAppIntakeItem(
        id: json['id']?.toString() ?? '',
        sender: json['sender']?.toString() ?? '',
        filename: json['filename']?.toString() ?? '',
        consentGranted: json['consentGranted'] == true,
        receivedAt: json['receivedAt']?.toString() ?? DateTime.now().toIso8601String(),
        status: json['status']?.toString() ?? 'pending_review',
      );
}
