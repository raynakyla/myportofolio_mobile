import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:myportofolio_mobile/config/api_config.dart';
import 'package:myportofolio_mobile/models/experience.dart';
import 'package:myportofolio_mobile/models/experience_data.dart';
import 'package:myportofolio_mobile/services/api_client.dart';

import 'support/auth_test_support.dart';

void main() {
  final token = sessionTestToken();
  final draft = Experience(
    id: '26c530b1-5de2-4279-a3b4-719c3972797f',
    title: 'Draft title',
    description: 'Designed a portfolio.',
    category: ExperienceCategory.personalProject,
    startedAt: DateTime.parse('2025-01-01T16:00:00+07:00'),
    starCount: 12,
    isStarred: true,
  );
  const writable = {
    'title': 'Draft title',
    'description': 'Designed a portfolio.',
    'category': 'personal-project',
    'thumbnail': null,
    'started_at': '2025-01-01T09:00:00.000Z',
    'ended_at': null,
  };
  const confirmedId = '8556ce82-72e1-4f83-904d-5fba9e35db54';
  final confirmed = {
    ...writable,
    'id': confirmedId,
    'title': 'Confirmed Experience ✨',
    'star_count': 0,
    'is_starred': false,
  };

  ApiClient api(
    Future<http.Response> Function(http.Request) handler, {
    Duration timeout = const Duration(seconds: 15),
  }) {
    final mock = MockClient(handler);
    addTearDown(mock.close);
    return ApiClient(client: mock, timeout: timeout);
  }

  http.Response reply(String body, int statusCode) =>
      http.Response.bytes(utf8.encode(body), statusCode);

  Matcher failure(ApiFailureKind kind, [int? code]) => isA<ApiException>()
      .having(
        (error) => error.operation,
        'operation',
        ApiOperation.createExperience,
      )
      .having((error) => error.kind, 'kind', kind)
      .having((error) => error.statusCode, 'status', code)
      .having(
        (error) =>
            error.toString().contains(token) ||
            error.toString().contains('PRIVATE'),
        'exposes fixture or server data',
        false,
      );

  test(
    'POST sends only writable JSON and returns the 201 server object',
    () async {
      final client = api((request) async {
        expect(request.method, 'POST');
        expect(
          request.url,
          Uri.parse(ApiConfig.baseUrl).resolve('/api/v1/experiences/'),
        );
        expect(request.headers['Content-Type'], 'application/json');
        expect(request.headers['Accept'], 'application/json');
        expect(request.headers['Authorization'] == 'Token $token', isTrue);
        expect(jsonDecode(request.body), writable);
        return reply(jsonEncode(confirmed), 201);
      });

      final result = await client.createExperience(draft, token: token);

      expect(result.id, confirmedId);
      expect(result.title, confirmed['title']);
      expect(result.category, ExperienceCategory.personalProject);
      expect(result.startedAt, DateTime.utc(2025, 1, 1, 9));
      expect(result.thumbnail, isNull);
      expect(result.endedAt, isNull);
      expect(result.isOngoing, isTrue);
      expect(result.starCount, 0);
      expect(result.isStarred, isFalse);
    },
  );

  for (final (code, body, kind) in [
    (
      400,
      '{"title":["PRIVATE validation details"]}',
      ApiFailureKind.validation,
    ),
    (401, '{"detail":"Invalid token."}', ApiFailureKind.invalidToken),
    (403, '{"detail":"Permission denied."}', ApiFailureKind.forbidden),
    (403, '{"detail":"Invalid token."}', ApiFailureKind.forbidden),
    (500, '<html>PRIVATE traceback</html>', ApiFailureKind.http),
    (200, jsonEncode(confirmed), ApiFailureKind.invalidResponse),
    (202, jsonEncode(confirmed), ApiFailureKind.invalidResponse),
    (204, '', ApiFailureKind.invalidResponse),
  ]) {
    test('POST $code maps to ${kind.name}', () async {
      final client = api((_) async => reply(body, code));
      await expectLater(
        client.createExperience(draft, token: token),
        throwsA(failure(kind, code)),
      );
    });
  }

  test('POST rejects malformed or incomplete 201 confirmations', () async {
    for (final body in [
      '<html>PRIVATE</html>',
      '[]',
      jsonEncode(writable),
      jsonEncode({...confirmed, 'id': null}),
      jsonEncode({...confirmed, 'id': '  '}),
      jsonEncode({...confirmed, 'id': 'not-a-uuid'}),
      jsonEncode({'id': confirmedId}),
      jsonEncode({...confirmed, 'thumbnail': 123}),
    ]) {
      final client = api((_) async => reply(body, 201));
      await expectLater(
        client.createExperience(draft, token: token),
        throwsA(failure(ApiFailureKind.invalidResponse, 201)),
      );
    }
  });

  test('rejects locally invalid tokens before sending a request', () async {
    final client = api((_) => throw StateError('Unexpected request'));
    await expectLater(
      client.createExperience(draft, token: ''),
      throwsA(failure(ApiFailureKind.invalidToken)),
    );
  });

  test(
    'a transport failure returns a safe error after exactly one POST',
    () async {
      var requestCount = 0;
      final client = api((_) async {
        requestCount++;
        throw http.ClientException('PRIVATE $token');
      });

      await expectLater(
        client.createExperience(draft, token: token),
        throwsA(failure(ApiFailureKind.connection)),
      );
      expect(requestCount, 1);
    },
  );

  test('a timed out POST is never replayed, even after a late 201', () async {
    final pending = Completer<http.Response>();
    var requestCount = 0;
    final client = api((_) {
      requestCount++;
      return pending.future;
    }, timeout: Duration.zero);

    await expectLater(
      client.createExperience(draft, token: token),
      throwsA(failure(ApiFailureKind.connection)),
    );
    pending.complete(reply(jsonEncode(confirmed), 201));
    await Future<void>.delayed(Duration.zero);

    expect(requestCount, 1);
  });
}
