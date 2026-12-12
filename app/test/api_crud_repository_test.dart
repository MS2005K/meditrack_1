import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:meditrack/core/errors/app_exception.dart';
import 'package:meditrack/core/network/api_client.dart';
import 'package:meditrack/data/models/medicine.dart';
import 'package:meditrack/data/repositories/api_crud_repository.dart';

Map<String, dynamic> medicineJson(int id) => {
      'id': id,
      'name': 'Paracetamol',
      'dosage': '500mg',
      'form': 'Tablet',
      'instructions': null,
      'start_date': '2026-01-01',
      'end_date': null,
      'notes': null,
      'created_at': '2026-01-01T00:00:00.000Z',
      'updated_at': '2026-01-01T00:00:00.000Z',
    };

http.Response ok(Object data, [int status = 200]) => http.Response(
      jsonEncode({'success': true, 'message': 'OK', 'data': data}),
      status,
    );

void main() {
  final requests = <http.Request>[];

  ApiCrudRepository<Medicine> repo(Future<http.Response> Function(http.Request) h) {
    requests.clear();
    final client = ApiClient(
      baseUrl: 'http://api.test',
      tokenProvider: () async => 't',
      httpClient: MockClient((r) async {
        requests.add(r);
        return h(r);
      }),
    );
    return ApiCrudRepository<Medicine>(
      client: client,
      path: '/api/medicines',
      fromJson: Medicine.fromJson,
      toJson: (m) => m.toJson(),
    );
  }

  Medicine draft({int? id}) => Medicine(
        id: id,
        name: 'Paracetamol',
        dosage: '500mg',
        form: 'Tablet',
        startDate: DateTime(2026, 1, 1),
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      );

  test('list parses items', () async {
    final r = repo((_) async => ok([medicineJson(1), medicineJson(2)]));
    final items = await r.list();
    expect(items.map((m) => m.id), [1, 2]);
    expect(requests.single.url.queryParameters['limit'], '500');
  });

  test('create POSTs without id or user_id and returns the saved item', () async {
    final r = repo((_) async => ok(medicineJson(9), 201));
    final saved = await r.create(draft());
    expect(saved.id, 9);
    final body = jsonDecode(requests.single.body) as Map<String, dynamic>;
    expect(body.containsKey('id'), isFalse);
    expect(body.containsKey('user_id'), isFalse);
    expect(body['start_date'], '2026-01-01');
    expect(requests.single.method, 'POST');
  });

  test('update PUTs to /id and delete DELETEs', () async {
    final r = repo((_) async => ok(medicineJson(3)));
    await r.update(draft(id: 3));
    expect(requests.last.method, 'PUT');
    expect(requests.last.url.path, '/api/medicines/3');
    await r.delete(3);
    expect(requests.last.method, 'DELETE');
  });

  test('update without id is rejected locally', () {
    final r = repo((_) async => ok(medicineJson(1)));
    expect(r.update(draft()), throwsA(isA<NotFoundException>()));
    expect(requests, isEmpty);
  });

  test('malformed server data becomes a safe error', () {
    final r = repo((_) async => ok([
          {'id': 1}
        ]));
    expect(r.list(), throwsA(isA<AppException>()));
  });
}
