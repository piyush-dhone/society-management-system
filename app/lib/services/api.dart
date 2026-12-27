import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

// The phone reaches the laptop's Flask through USB using:
//   adb reverse tcp:5000 tcp:5000      (run_app.ps1 does this for you)
// When the backend is deployed online, change this to its https:// address.
const baseUrl = 'http://127.0.0.1:5000';

class ApiException implements Exception {
  final String message;
  final int status;
  ApiException(this.message, this.status);

  @override
  String toString() => message;
}

String errorText(Object e) {
  if (e is ApiException) return e.message;
  return 'Cannot reach the server. Is Flask running, and did you run adb reverse?';
}

class Api {
  static Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  static Future<String?> token() async => (await _prefs).getString('token');
  static Future<String?> savedName() async => (await _prefs).getString('name');
  static Future<String?> savedRole() async => (await _prefs).getString('role');

  static Future<void> logout() async {
    final p = await _prefs;
    await p.remove('token');
    await p.remove('name');
    await p.remove('role');
  }

  static dynamic _handle(http.Response res) {
    dynamic data;
    try {
      data = jsonDecode(res.body);
    } catch (_) {
      data = null;
    }
    if (res.statusCode >= 400) {
      String msg = 'Request failed (${res.statusCode})';
      if (data is Map) {
        msg = (data['error'] ?? data['msg'] ?? msg).toString();
      }
      throw ApiException(msg, res.statusCode);
    }
    return data;
  }

  static Future<Map<String, String>> _headers({bool auth = false}) async {
    final h = <String, String>{'Content-Type': 'application/json'};
    if (auth) h['Authorization'] = 'Bearer ${await token()}';
    return h;
  }

  static Future<dynamic> _post(String path, Map<String, dynamic> body) async {
    final res = await http.post(
      Uri.parse('$baseUrl$path'),
      headers: await _headers(),
      body: jsonEncode(body),
    );
    return _handle(res);
  }

  static Future<dynamic> _authPost(String path, [Map<String, dynamic>? body]) async {
    final res = await http.post(
      Uri.parse('$baseUrl$path'),
      headers: await _headers(auth: true),
      body: body == null ? null : jsonEncode(body),
    );
    return _handle(res);
  }

  static Future<dynamic> _authGet(String path) async {
    final res = await http.get(
      Uri.parse('$baseUrl$path'),
      headers: await _headers(auth: true),
    );
    return _handle(res);
  }

  static Future<dynamic> _authPut(String path, Map<String, dynamic> body) async {
    final res = await http.put(
      Uri.parse('$baseUrl$path'),
      headers: await _headers(auth: true),
      body: jsonEncode(body),
    );
    return _handle(res);
  }

  static Future<dynamic> _authDelete(String path) async {
    final res = await http.delete(
      Uri.parse('$baseUrl$path'),
      headers: await _headers(auth: true),
    );
    return _handle(res);
  }

  // ---------- auth ----------
  static Future<Map<String, dynamic>> login(String email, String password) async {
    final data = await _post('/auth/login', {'email': email, 'password': password});
    final p = await _prefs;
    await p.setString('token', data['token'] as String);
    await p.setString('name', data['name'] as String);
    await p.setString('role', data['role'] as String);
    return Map<String, dynamic>.from(data as Map);
  }

  static Future<String> registerSociety({
    required String societyName,
    required String name,
    required String email,
    required String password,
  }) async {
    final data = await _post('/auth/register-society', {
      'society_name': societyName,
      'name': name,
      'email': email,
      'password': password,
    });
    return data['society_code'] as String;
  }

  static Future<void> registerResident({
    required String societyCode,
    required String name,
    required String flat,
    required String phone,
    required String email,
    required String password,
  }) async {
    await _post('/auth/register', {
      'society_code': societyCode,
      'name': name,
      'flat_number': flat,
      'phone': phone,
      'email': email,
      'password': password,
    });
  }

  // current user's own details (used by the profile page)
  static Future<Map<String, dynamic>> me() async {
    final data = await _authGet('/auth/me');
    return Map<String, dynamic>.from(data as Map);
  }

  // ---------- society ----------
  // any logged-in user: {name} (+ {code} for admin and staff)
  static Future<Map<String, dynamic>> societyInfo() async {
    final data = await _authGet('/society');
    return Map<String, dynamic>.from(data as Map);
  }

  // admin only
  static Future<String> renameSociety(String name) async {
    final data = await _authPut('/society', {'name': name});
    return data['name'] as String;
  }

  // ---------- admin ----------
  static Future<Map<String, dynamic>> society() async {
    final data = await _authGet('/admin/society');
    return Map<String, dynamic>.from(data as Map);
  }

  static Future<List<Map<String, dynamic>>> residents({String? status}) async {
    final q = status == null ? '' : '?status=$status';
    final data = await _authGet('/admin/residents$q');
    return (data as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  static Future<void> approve(int id) async {
    await _authPost('/admin/residents/$id/approve');
  }

  static Future<void> removeResident(int id) async {
    await _authDelete('/admin/residents/$id');
  }

  // admin only: add a resident directly (already approved)
  static Future<void> addResident({
    required String name,
    required String email,
    required String password,
    required String flat,
    required String phone,
  }) async {
    await _authPost('/admin/residents', {
      'name': name,
      'email': email,
      'password': password,
      'flat_number': flat,
      'phone': phone,
    });
  }

  // ---------- staff (admin only) ----------
  static Future<List<Map<String, dynamic>>> staff() async {
    final data = await _authGet('/admin/staff');
    return (data as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  static Future<void> addStaff({
    required String name,
    required String email,
    required String password,
    required String phone,
  }) async {
    await _authPost('/admin/staff', {
      'name': name,
      'email': email,
      'password': password,
      'phone': phone,
    });
  }

  static Future<void> removeStaff(int id) async {
    await _authDelete('/admin/staff/$id');
  }

  // ---------- announcements ----------
  static Future<List<Map<String, dynamic>>> announcements() async {
    final data = await _authGet('/announcements');
    return (data as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  // id == null creates a new one (admin and staff only)
  static Future<void> saveAnnouncement(int? id, String title, String body) async {
    final fields = {'title': title, 'body': body};
    if (id == null) {
      await _authPost('/announcements', fields);
    } else {
      await _authPut('/announcements/$id', fields);
    }
  }

  static Future<void> deleteAnnouncement(int id) async {
    await _authDelete('/announcements/$id');
  }

  // ---------- complaints ----------
  static Future<List<Map<String, dynamic>>> complaints() async {
    final data = await _authGet('/complaints');
    return (data as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  // residents only
  static Future<void> addComplaint(String title, String body, bool isPrivate) async {
    await _authPost('/complaints',
        {'title': title, 'body': body, 'is_private': isPrivate});
  }

  // staff and admin only
  static Future<void> setComplaintStatus(int id, String status) async {
    await _authPut('/complaints/$id/status', {'status': status});
  }

  // ---------- visitors ----------
  // staff and admin only
  static Future<List<Map<String, dynamic>>> visitors() async {
    final data = await _authGet('/visitors');
    return (data as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  // residents only
  static Future<void> addVisitor(Map<String, dynamic> fields) async {
    await _authPost('/visitors', fields);
  }

  // ---------- events ----------
  static Future<List<Map<String, dynamic>>> events() async {
    final data = await _authGet('/events');
    return (data as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  static Future<void> saveEvent(int? id, Map<String, dynamic> fields) async {
    if (id == null) {
      await _authPost('/events', fields);
    } else {
      await _authPut('/events/$id', fields);
    }
  }

  static Future<void> deleteEvent(int id) async {
    await _authDelete('/events/$id');
  }

  // ---------- maintenance bills ----------
  static Future<List<Map<String, dynamic>>> bills() async {
    final data = await _authGet('/bills');
    return (data as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  static Future<void> addBills(String title, int? amount, String dueDate) async {
    await _authPost(
        '/bills', {'title': title, 'amount': amount, 'due_date': dueDate});
  }

  static Future<void> setBillPaid(int id, bool paid) async {
    await _authPut('/bills/$id/paid', {'paid': paid});
  }
}
