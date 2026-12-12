import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:meditrack/core/errors/app_exception.dart';
import 'package:meditrack/core/network/api_client.dart';

ApiClient clientFor(
  Future<http.Response> Function(http.Request request) handler, {
  String? token = 'tok',
}) =>
    ApiClient(
      baseUrl: 'http://api.test',
      tokenProvider: () async => token,
      httpClient: MockClient(handler),
    );

http.Response json(int status, Object body) => http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json'},
    );

void main() {
  test('sends Bearer token and unwraps data', () async {
    late http.Request seen;
    final client = clientFor((req) async {
      seen = req;
      return json(200, {'success': true, 'message': 'OK', 'data': [1, 2]});
    });
    final data = await client.get('/api/medicines', query: {'limit': '5'});
    expect(data, [1, 2]);
    expect(seen.headers['Authorization'], 'Bearer tok');
    expect(seen.url.toString(), 'http://api.test/api/medicines?limit=5');
  });

  test('POST sends JSON body', () async {
    late http.Request seen;
    final client = clientFor((req) async {
      seen = req;
      return json(201, {'success': true, 'message': 'Created', 'data': {'id': 7}});
    });
    final data = await client.post('/api/medicines', body: {'name': 'A'});
    expect((data as Map)['id'], 7);
    expect(jsonDecode(seen.body), {'name': 'A'});
    expect(seen.headers['Content-Type'], contains('application/json'));
  });

  test('signed out (no token) throws AuthException without calling the API', () {
    var called = false;
    final client = clientFor((req) async {
      called = true;
      return json(200, {'data': null});
    }, token: null);
    expect(client.get('/x'), throwsA(isA<AuthException>()));
    expect(called, isFalse);
  });

  test('maps status codes to safe messages', () async {
    Future<Object> failWith(int status, [Map<String, dynamic>? body]) async {
      final client = clientFor((_) async =>
          json(status, body ?? {'success': false, 'message': 'internal SQL detail'}));
      try {
        await client.get('/x');
      } on Object catch (e) {
        return e;
      }
      return 'no error';
    }

    expect(await failWith(401), isA<AuthException>());
    expect(await failWith(404), isA<NotFoundException>());
    final server = await failWith(500) as AppException;
    expect(server.message, isNot(contains('SQL')));
    final notSynced = await failWith(
        403, {'success': false, 'message': 'x', 'code': 'PROFILE_NOT_SYNCED'}) as AppException;
    expect(notSynced.message, contains('profile'));
    final bad = await failWith(400, {'success': false, 'message': 'name: Required'})
        as AppException;
    expect(bad.message, 'name: Required');
  });

  test('network failure becomes a friendly message', () {
    final client = clientFor((_) async => throw http.ClientException('socket'));
    expect(
      client.get('/x'),
      throwsA(isA<AppException>().having((e) => e.message, 'message', contains('Cannot reach'))),
    );
  });

  test('non-JSON success body is an error, not a crash', () {
    final client = clientFor((_) async => http.Response('<html>', 200));
    expect(client.get('/x'), throwsA(isA<AppException>()));
  });
}
