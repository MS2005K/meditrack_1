import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:meditrack/core/errors/app_exception.dart';
import 'package:meditrack/core/network/api_client.dart';
import 'package:meditrack/core/services/api_backed_auth_service.dart';

import 'support/fake_auth_service.dart';

http.Response profile({String name = 'Ali', String? phone}) => http.Response(
      jsonEncode({
        'success': true,
        'message': 'OK',
        'data': {'id': 1, 'email': 'a@x.com', 'name': name, 'phone': phone, 'bio': null},
      }),
      200,
    );

void main() {
  late FakeAuthService inner;
  late List<http.Request> calls;

  ApiBackedAuthService build(Future<http.Response> Function(http.Request) h) {
    calls = [];
    final api = ApiClient(
      baseUrl: 'http://api.test',
      tokenProvider: () async => 't',
      httpClient: MockClient((r) async {
        calls.add(r);
        return h(r);
      }),
    );
    return ApiBackedAuthService(inner, api);
  }

  setUp(() => inner = FakeAuthService());

  test('sign-up syncs the profile and merges server name/phone', () async {
    final service = build((_) async => profile(name: 'Ali K', phone: '+92 300 1234567'));
    final user = await service.signUp(
        name: 'Ali', email: 'a@x.com', password: 'Passw0rd!', phone: '+92 300 1234567');
    expect(calls.first.url.path, '/api/auth/sync');
    expect(user.name, 'Ali K');
    expect(user.phone, '+92 300 1234567');
    expect(service.currentUser?.phone, '+92 300 1234567');
  });

  test('if sync fails the identity session is closed again', () async {
    final service = build((_) async => http.Response('{"success":false}', 500));
    await expectLater(
      service.signUp(name: 'Ali', email: 'a@x.com', password: 'Passw0rd!'),
      throwsA(isA<AppException>()),
    );
    expect(inner.currentUser, isNull);
    expect(service.currentUser, isNull);
  });

  test('delete account calls the API then signs out locally', () async {
    final service = build((_) async => profile());
    await service.signUp(name: 'Ali', email: 'a@x.com', password: 'Passw0rd!');
    await service.deleteAccount();
    expect(calls.last.method, 'DELETE');
    expect(calls.last.url.path, '/api/users/me');
    expect(service.currentUser, isNull);
  });

  test('update profile sends PUT before changing identity', () async {
    final service = build((_) async => profile(name: 'New', phone: '+92 311 0000000'));
    await service.signUp(name: 'Ali', email: 'a@x.com', password: 'Passw0rd!');
    final user = await service.updateProfile(name: 'New', phone: '+92 311 0000000');
    expect(calls.last.method, 'PUT');
    expect(user.name, 'New');
  });
}
