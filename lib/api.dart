import 'dart:convert';
import 'package:http/http.dart' as http;

class OwnerApi {
  OwnerApi(this.baseUrl, {this.token = '', http.Client? client}) : _client = client ?? http.Client();
  final String baseUrl;
  final String token;
  final http.Client _client;
  Uri _uri(String path) => Uri.parse('${baseUrl.replaceAll(RegExp(r'/+$'), '')}$path');

  Future<Map<String, dynamic>> request(String method, String path, {Map<String, dynamic>? body}) async {
    final headers = <String, String>{'Accept': 'application/json'};
    if (token.isNotEmpty) headers['Authorization'] = 'Bearer $token';
    if (body != null) headers['Content-Type'] = 'application/json';
    final uri = _uri(path);
    http.Response response;
    switch (method) {
      case 'POST': response = await _client.post(uri, headers: headers, body: jsonEncode(body ?? {})); break;
      case 'PATCH': response = await _client.patch(uri, headers: headers, body: jsonEncode(body ?? {})); break;
      case 'PUT': response = await _client.put(uri, headers: headers, body: jsonEncode(body ?? {})); break;
      case 'DELETE': response = await _client.delete(uri, headers: headers); break;
      default: response = await _client.get(uri, headers: headers);
    }
    Map<String, dynamic> data;
    try { data = jsonDecode(response.body) as Map<String, dynamic>; }
    catch (_) { throw Exception('Server returned an unreadable response (${response.statusCode}). Check URL and API version.'); }
    if (response.statusCode < 200 || response.statusCode >= 300 || data['ok'] == false) {
      throw Exception(data['message'] ?? 'Request failed (${response.statusCode}).');
    }
    return data;
  }

  Future<Map<String, dynamic>> login(String username, String password) => request('POST', '/api/mobile/owner/login', body: {'username': username, 'password': password});
  Future<Map<String, dynamic>> dashboard() => request('GET', '/api/mobile/owner/dashboard');
  Future<List<dynamic>> tickets({String q = '', String status = ''}) async {
    final query = <String, String>{}; if(q.isNotEmpty) query['q'] = q; if(status.isNotEmpty) query['status'] = status;
    final suffix = query.isEmpty ? '' : '?${Uri(queryParameters: query).query}';
    return (await request('GET', '/api/mobile/owner/tickets$suffix'))['tickets'] as List<dynamic>;
  }
  Future<Map<String, dynamic>> ticket(String id) async => (await request('GET', '/api/mobile/owner/tickets/$id'))['ticket'] as Map<String, dynamic>;
  Future<Map<String, dynamic>> saveTicket(Map<String, dynamic> data, {String? id}) async =>
      (await request(id == null ? 'POST' : 'PATCH', id == null ? '/api/mobile/owner/tickets' : '/api/mobile/owner/tickets/$id', body: data))['ticket'] as Map<String, dynamic>;
  Future<void> deleteTicket(String id) async { await request('DELETE', '/api/mobile/owner/tickets/$id'); }
  Future<Map<String, dynamic>> rotateQr(String id) async => (await request('POST', '/api/mobile/owner/tickets/$id/rotate-qr'))['ticket'] as Map<String, dynamic>;
  Future<List<dynamic>> liveTechnicians() async => (await request('GET', '/api/mobile/owner/technicians/live'))['technicians'] as List<dynamic>;
  Future<List<dynamic>> leads({String q = ''}) async {
    final suffix = q.isEmpty ? '' : '?${Uri(queryParameters: {'q': q}).query}';
    return (await request('GET', '/api/mobile/owner/leads$suffix'))['leads'] as List<dynamic>;
  }
  Future<Map<String, dynamic>> saveLead(Map<String, dynamic> data, {String? id}) async =>
      (await request(id == null ? 'POST' : 'PATCH', id == null ? '/api/mobile/owner/leads' : '/api/mobile/owner/leads/$id', body: data))['lead'] as Map<String, dynamic>;
  Future<void> deleteLead(String id) async { await request('DELETE', '/api/mobile/owner/leads/$id'); }
  Future<Map<String, dynamic>> company() async => (await request('GET', '/api/mobile/owner/company'))['company'] as Map<String, dynamic>;
  Future<Map<String, dynamic>> saveCompany(Map<String, dynamic> data) async => (await request('PUT', '/api/mobile/owner/company', body: data))['company'] as Map<String, dynamic>;
}
