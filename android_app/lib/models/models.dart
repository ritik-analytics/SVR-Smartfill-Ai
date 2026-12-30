import 'dart:convert';

/// Masks sensitive Indian identifiers (e.g., Aadhaar 12-digit numbers) by keeping only last 4 digits.
String maskSensitiveId(String raw) {
  final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.length >= 12) {
    return 'XXXX-XXXX-${digits.substring(digits.length - 4)}';
  }
  if (raw.length >= 8 && raw.contains(RegExp(r'^[A-Za-z]{5}[0-9]{4}[A-Za-z]$'))) {
    // PAN style masking: XXXXX1234F
    return 'XXXXX${raw.substring(5).toUpperCase()}';
  }
  return raw;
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
        plan: json['plan']?.toString() ?? 'free',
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
  final Map<String, String> fields;
  final String updatedAt;

  const ProfileItem({
    required this.id,
    required this.label,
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
  final int? sizeBytes;

  const DocumentItem({
    required this.id,
    required this.filename,
    required this.status,
    required this.createdAt,
    required this.extractedText,
    this.docType = 'General',
    this.sizeBytes,
  });

  String get preview => extractedText.replaceAll('\n', ' ').trim();
  bool get isVerified => status == 'verified';

  DocumentItem copyWith({String? status, String? extractedText, String? docType}) => DocumentItem(
        id: id,
        filename: filename,
        status: status ?? this.status,
        createdAt: createdAt,
        extractedText: extractedText ?? this.extractedText,
        docType: docType ?? this.docType,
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
        'size_bytes': sizeBytes,
      };

  factory DocumentItem.fromJson(Map<String, dynamic> json) => DocumentItem(
        id: json['id']?.toString() ?? '',
        filename: json['filename']?.toString() ?? 'document.pdf',
        status: json['status']?.toString() ?? 'needs_review',
        createdAt: json['created_at']?.toString() ?? DateTime.now().toIso8601String(),
        extractedText:
            json['extracted_text']?.toString() ?? json['text_preview']?.toString() ?? '',
        docType: json['doc_type']?.toString() ?? 'Document',
        sizeBytes: (json['size_bytes'] as num?)?.toInt(),
      );
}

class TemplateField {
  final String key;
  final String label;
  final String type; // text | date | tel | email | number | textarea | select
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
  final String category; // general | company | labour | government
  final List<TemplateField> fields;

  const FormTemplate({
    required this.id,
    required this.title,
    required this.category,
    required this.fields,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category,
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
      fields: list,
    );
  }
}

class FormRecord {
  final String id;
  final String title;
  final String? templateId;
  final Map<String, String> data;
  final String status; // draft | review | approved | archived
  final String createdAt;

  const FormRecord({
    required this.id,
    required this.title,
    this.templateId,
    required this.data,
    required this.status,
    required this.createdAt,
  });

  FormRecord copyWith({String? status, Map<String, String>? data}) => FormRecord(
        id: id,
        title: title,
        templateId: templateId,
        data: data ?? this.data,
        status: status ?? this.status,
        createdAt: createdAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'template_id': templateId,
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

  const BillingPlan({
    required this.id,
    required this.name,
    required this.priceInr,
    required this.membersLimit,
    required this.docsLimit,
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

/// Helper to safely parse OCR text into key-value suggestions for human review.
Map<String, String> suggestFieldsFromOcr(String text) {
  final result = <String, String>{};
  final lines = LineSplitter.split(text).map((l) => l.trim()).where((l) => l.isNotEmpty);
  for (final line in lines) {
    if (line.contains(':')) {
      final parts = line.split(':');
      final key = parts.first.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');
      final value = parts.sublist(1).join(':').trim();
      if (key.isEmpty || value.isEmpty) continue;
      if (key.contains('name') && !key.contains('father')) {
        result['name'] = value;
      } else if (key.contains('father') || key.contains('guardian')) {
        result['father_name'] = value;
      } else if (key.contains('dob') || key.contains('birth')) {
        result['dob'] = value;
      } else if (key.contains('phone') || key.contains('mobile')) {
        result['phone'] = value;
      } else if (key.contains('address')) {
        result['address'] = value;
      } else if (key.contains('aadhaar') || key.contains('uid')) {
        result['aadhaar_masked'] = maskSensitiveId(value);
      } else if (key.contains('pan')) {
        result['pan_masked'] = maskSensitiveId(value);
      } else if (key.contains('email')) {
        result['email'] = value;
      }
    }
  }
  return result;
}
