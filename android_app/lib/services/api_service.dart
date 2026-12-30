import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../models/models.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  ApiException(this.message, {this.statusCode});
  @override
  String toString() => message;
}

class SvrApiService {
  String baseUrl;
  String? token;
  String? orgId;

  SvrApiService({
    this.baseUrl = 'http://10.0.2.2:8000',
    this.token,
    this.orgId,
  });

  String get _cleanBase => baseUrl.trim().replaceAll(RegExp(r'/+$'), '');

  Map<String, String> _headers({bool jsonBody = true}) => {
        if (jsonBody) 'Content-Type': 'application/json',
        if (token != null && token!.isNotEmpty) 'Authorization': 'Bearer $token',
        if (orgId != null && orgId!.isNotEmpty) 'X-Org-Id': orgId!,
      };

  dynamic _decode(http.Response res) {
    dynamic body;
    try {
      body = res.body.isEmpty ? {} : jsonDecode(res.body);
    } catch (_) {
      body = {'detail': 'Unexpected server response (${res.statusCode})'};
    }
    if (res.statusCode >= 200 && res.statusCode < 300) return body;
    final detail = body is Map ? body['detail']?.toString() : null;
    throw ApiException(detail ?? 'Request failed (${res.statusCode})', statusCode: res.statusCode);
  }

  Future<Map<String, dynamic>> health() async {
    final res = await http
        .get(Uri.parse('$_cleanBase/api/health'))
        .timeout(const Duration(seconds: 6));
    return Map<String, dynamic>.from(_decode(res) as Map);
  }

  Future<UserSession> login(String email, String password) async {
    final res = await http
        .post(
          Uri.parse('$_cleanBase/api/auth/login'),
          headers: _headers(),
          body: jsonEncode({'email': email.trim(), 'password': password}),
        )
        .timeout(const Duration(seconds: 10));
    final d = Map<String, dynamic>.from(_decode(res) as Map);
    final user = Map<String, dynamic>.from(d['user'] as Map? ?? {});
    final org = Map<String, dynamic>.from(d['organization'] as Map? ?? {});
    return UserSession(
      token: d['access_token']?.toString() ?? '',
      userId: user['id']?.toString() ?? '',
      name: user['name']?.toString() ?? 'User',
      email: user['email']?.toString() ?? email,
      orgId: org['id']?.toString() ?? '',
      orgName: org['name']?.toString() ?? 'Workspace',
      role: org['role']?.toString() ?? 'staff',
      plan: org['plan']?.toString() ?? 'free',
    );
  }

  Future<UserSession> register({
    required String name,
    required String email,
    required String password,
    required String organization,
  }) async {
    final res = await http
        .post(
          Uri.parse('$_cleanBase/api/auth/register'),
          headers: _headers(),
          body: jsonEncode({
            'name': name.trim(),
            'email': email.trim(),
            'password': password,
            'organization': organization.trim(),
          }),
        )
        .timeout(const Duration(seconds: 10));
    final d = Map<String, dynamic>.from(_decode(res) as Map);
    final user = Map<String, dynamic>.from(d['user'] as Map? ?? {});
    final org = Map<String, dynamic>.from(d['organization'] as Map? ?? {});
    return UserSession(
      token: d['access_token']?.toString() ?? '',
      userId: user['id']?.toString() ?? '',
      name: user['name']?.toString() ?? name,
      email: user['email']?.toString() ?? email,
      orgId: org['id']?.toString() ?? '',
      orgName: org['name']?.toString() ?? organization,
      role: org['role']?.toString() ?? 'owner',
      plan: org['plan']?.toString() ?? 'free',
    );
  }

  Future<DashboardStats> dashboard() async {
    final res = await http
        .get(Uri.parse('$_cleanBase/api/dashboard'), headers: _headers())
        .timeout(const Duration(seconds: 10));
    return DashboardStats.fromJson(Map<String, dynamic>.from(_decode(res) as Map));
  }

  Future<List<ProfileItem>> profiles() async {
    final res = await http
        .get(Uri.parse('$_cleanBase/api/profiles'), headers: _headers())
        .timeout(const Duration(seconds: 10));
    final list = _decode(res) as List;
    return list.map((e) => ProfileItem.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  }

  Future<void> createProfile(String label, Map<String, String> fields) async {
    final res = await http
        .post(
          Uri.parse('$_cleanBase/api/profiles'),
          headers: _headers(),
          body: jsonEncode({'label': label, 'fields': fields}),
        )
        .timeout(const Duration(seconds: 10));
    _decode(res);
  }

  Future<void> updateProfile(String id, String label, Map<String, String> fields) async {
    final res = await http
        .put(
          Uri.parse('$_cleanBase/api/profiles/$id'),
          headers: _headers(),
          body: jsonEncode({'label': label, 'fields': fields}),
        )
        .timeout(const Duration(seconds: 10));
    _decode(res);
  }

  Future<List<DocumentItem>> documents() async {
    final res = await http
        .get(Uri.parse('$_cleanBase/api/documents'), headers: _headers())
        .timeout(const Duration(seconds: 10));
    final list = _decode(res) as List;
    return list.map((e) => DocumentItem.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  }

  Future<DocumentItem> uploadDocument(String filename, Uint8List bytes) async {
    final req = http.MultipartRequest('POST', Uri.parse('$_cleanBase/api/documents'));
    req.headers.addAll(_headers(jsonBody: false));
    req.files.add(http.MultipartFile.fromBytes('file', bytes, filename: filename));
    final streamed = await req.send().timeout(const Duration(seconds: 30));
    final res = await http.Response.fromStream(streamed);
    final d = Map<String, dynamic>.from(_decode(res) as Map);
    return DocumentItem.fromJson(d);
  }

  Future<List<FormTemplate>> templates() async {
    final res = await http
        .get(Uri.parse('$_cleanBase/api/templates'), headers: _headers())
        .timeout(const Duration(seconds: 10));
    final list = _decode(res) as List;
    return list.map((e) => FormTemplate.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  }

  Future<void> createTemplate(FormTemplate t) async {
    final res = await http
        .post(
          Uri.parse('$_cleanBase/api/templates'),
          headers: _headers(),
          body: jsonEncode({
            'title': t.title,
            'category': t.category,
            'fields': t.fields.map((f) => f.toJson()).toList(),
          }),
        )
        .timeout(const Duration(seconds: 10));
    _decode(res);
  }

  Future<List<FormRecord>> forms() async {
    final res = await http
        .get(Uri.parse('$_cleanBase/api/forms'), headers: _headers())
        .timeout(const Duration(seconds: 10));
    final list = _decode(res) as List;
    return list.map((e) => FormRecord.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  }

  Future<void> createForm({
    required String title,
    String? templateId,
    required Map<String, String> data,
    String status = 'draft',
  }) async {
    final res = await http
        .post(
          Uri.parse('$_cleanBase/api/forms'),
          headers: _headers(),
          body: jsonEncode({
            'title': title,
            'template_id': templateId,
            'data': data,
            'status': status,
          }),
        )
        .timeout(const Duration(seconds: 10));
    _decode(res);
  }

  Future<List<TeamMember>> team() async {
    final res = await http
        .get(Uri.parse('$_cleanBase/api/team'), headers: _headers())
        .timeout(const Duration(seconds: 10));
    final list = _decode(res) as List;
    return list.map((e) => TeamMember.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  }

  Future<void> inviteMember(String email, String role) async {
    final res = await http
        .post(
          Uri.parse('$_cleanBase/api/team'),
          headers: _headers(),
          body: jsonEncode({'email': email.trim(), 'role': role}),
        )
        .timeout(const Duration(seconds: 10));
    _decode(res);
  }

  Future<(List<BillingPlan>, String)> billingPlans() async {
    final res = await http
        .get(Uri.parse('$_cleanBase/api/billing/plans'), headers: _headers())
        .timeout(const Duration(seconds: 10));
    final d = Map<String, dynamic>.from(_decode(res) as Map);
    final raw = d['plans'] as List? ?? [];
    final plans = raw.map((e) => BillingPlan.fromJson(Map<String, dynamic>.from(e as Map))).toList();
    return (plans, d['note']?.toString() ?? '');
  }

  Future<List<AuditEvent>> audit() async {
    final res = await http
        .get(Uri.parse('$_cleanBase/api/audit'), headers: _headers())
        .timeout(const Duration(seconds: 10));
    final list = _decode(res) as List;
    return list.map((e) => AuditEvent.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  }
}
