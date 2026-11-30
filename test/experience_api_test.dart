import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:myportofolio_mobile/config/api_config.dart';
import 'package:myportofolio_mobile/models/experience.dart';
import 'package:myportofolio_mobile/models/experience_data.dart';
import 'package:myportofolio_mobile/services/api_client.dart';

void main() {
  const firstId = '26c530b1-5de2-4279-a3b4-719c3972797f';
  const secondId = 'aaad6faa-09d7-456b-a0ce-117788d2c44b';
  const first = {
    'id': firstId,
    'title': 'Studio • Design',
    'description': 'Built a design system.',
    'category': 'personal-project',
    'thumbnail': null,
    'started_at': '2025-01-01T09:00:00Z',
    'ended_at': null,
    'star_count': 3,
    'is_starred': false,
  };
  final second = {
    ...first,
    'id': secondId,
    'title': 'Community festival',
    'category': 'community',
    'thumbnail': 'https://example.com/festival.png',
    'started_at': null,
    'ended_at': '2025-02-10T14:30:00Z',
    'star_count': 0,
  };

  ApiClient api(
    Future<http.Response> Function(http.Request) handler, {
    Duration timeout = const Duration(seconds: 15),
  }) {
    final mock = MockClient(handler);
    addTearDown(mock.close);
    return ApiClient(client: mock, timeout: timeout);
  }

  http.Response jsonResponse(Object? body) =>
      http.Response.bytes(utf8.encode(jsonEncode(body)), 200);

  Matcher failure(ApiOperation operation, ApiFailureKind kind, [int? code]) =>
      isA<ApiException>()
          .having((error) => error.operation, 'operation', operation)
          .having((error) => error.kind, 'kind', kind)
          .having((error) => error.statusCode, 'status', code)
          .having(
            (error) => error.toString(),
            'safe message',
            isNot(contains('PRIVATE')),
          );

  void expectPublicGet(http.Request request, String path) {
    expect(request.method, 'GET');
    expect(request.url, Uri.parse(ApiConfig.baseUrl).resolve(path));
    expect(request.headers['Accept'], 'application/json');
    expect(
      request.headers.keys.any((key) => key.toLowerCase() == 'authorization'),
      isFalse,
    );
  }

  test('public list decodes UTF-8 and preserves server ordering', () async {
    final client = api((request) async {
      expectPublicGet(request, '/api/v1/experiences/');
      return jsonResponse([first, second]);
    });

    final List<Experience> result = await client.getExperiences();

    expect(result.map((item) => item.id), [firstId, secondId]);
    expect(result.first.title, first['title']);
    expect(result.first.category, ExperienceCategory.personalProject);
    expect(result.first.thumbnail, isNull);
    expect(result.first.startedAt, DateTime.utc(2025, 1, 1, 9));
    expect(result.first.isOngoing, isTrue);
    expect(result.first.starCount, 3);
    expect(result.first.isStarred, isFalse);
    expect(result.last.category, ExperienceCategory.community);
    expect(result.last.thumbnail, second['thumbnail']);
    expect(result.last.startedAt, isNull);
    expect(result.last.endedAt, DateTime.utc(2025, 2, 10, 14, 30));
    expect(result.last.isOngoing, isFalse);
  });

  test('an empty array returns an empty typed list', () async {
    final client = api((_) async => jsonResponse([]));
    expect(await client.getExperiences(), isEmpty);
  });

  test('public detail normalizes the UUID for the Django route', () async {
    final client = api((request) async {
      expectPublicGet(request, '/api/v1/experiences/$secondId/');
      return jsonResponse(second);
    });

    final result = await client.getExperience(secondId.toUpperCase());

    expect(result.id, secondId);
    expect(result.title, second['title']);
    expect(result.endedAt, DateTime.utc(2025, 2, 10, 14, 30));
  });

  test('rejects invalid UUID path inputs before sending a request', () async {
    final client = api((_) => throw StateError('Unexpected request'));
    for (final id in [
      '',
      '../projects/',
      '$firstId?title=other',
      '$firstId\n',
    ]) {
      await expectLater(
        client.getExperience(id),
        throwsA(
          failure(ApiOperation.experienceDetail, ApiFailureKind.validation),
        ),
      );
    }
  });

  test('detail reports a missing Experience as notFound', () async {
    final client = api((_) async => http.Response('<html>PRIVATE</html>', 404));
    await expectLater(
      client.getExperience(firstId),
      throwsA(
        failure(ApiOperation.experienceDetail, ApiFailureKind.notFound, 404),
      ),
    );
  });

  test(
    'GET classifies server failures and unexpected success statuses',
    () async {
      for (final (status, kind) in [
        (500, ApiFailureKind.http),
        (204, ApiFailureKind.invalidResponse),
      ]) {
        final client = api((_) async => http.Response('PRIVATE', status));
        await expectLater(
          client.getExperiences(),
          throwsA(failure(ApiOperation.experiences, kind, status)),
        );
        await expectLater(
          client.getExperience(firstId),
          throwsA(failure(ApiOperation.experienceDetail, kind, status)),
        );
      }
    },
  );

  test('GET rejects malformed JSON and invalid UTF-8', () async {
    for (final reply in [
      http.Response('[{', 200),
      http.Response.bytes([0xff], 200),
    ]) {
      final client = api((_) async => reply);
      await expectLater(
        client.getExperiences(),
        throwsA(
          failure(
            ApiOperation.experiences,
            ApiFailureKind.invalidResponse,
            200,
          ),
        ),
      );
      await expectLater(
        client.getExperience(firstId),
        throwsA(
          failure(
            ApiOperation.experienceDetail,
            ApiFailureKind.invalidResponse,
            200,
          ),
        ),
      );
    }
  });

  test('list rejects unsupported roots and any malformed record', () async {
    final missingId = Map.of(first)..remove('id');
    for (final body in [
      null,
      {
        'results': [first],
      },
      [first, null],
      [first, missingId],
      [
        first,
        {...second, 'id': 'not-a-uuid'},
      ],
      [
        first,
        {...second, 'title': null},
      ],
      [
        first,
        {...second, 'category': 'personalProject'},
      ],
      [
        first,
        {...second, 'started_at': 'invalid'},
      ],
      [
        first,
        {...second, 'star_count': 2.5},
      ],
    ]) {
      await expectLater(
        api((_) async => jsonResponse(body)).getExperiences(),
        throwsA(
          failure(
            ApiOperation.experiences,
            ApiFailureKind.invalidResponse,
            200,
          ),
        ),
      );
    }
  });

  test('detail requires an object for the requested UUID', () async {
    for (final body in [
      [first],
      second,
      {...first, 'is_starred': 'yes'},
    ]) {
      await expectLater(
        api((_) async => jsonResponse(body)).getExperience(firstId),
        throwsA(
          failure(
            ApiOperation.experienceDetail,
            ApiFailureKind.invalidResponse,
            200,
          ),
        ),
      );
    }
  });

  test(
    'GET transport errors and timeouts are safe connection failures',
    () async {
      for (final client in [
        api((_) async => throw http.ClientException('PRIVATE socket details')),
        api((_) => Completer<http.Response>().future, timeout: Duration.zero),
      ]) {
        await expectLater(
          client.getExperiences(),
          throwsA(failure(ApiOperation.experiences, ApiFailureKind.connection)),
        );
        await expectLater(
          client.getExperience(firstId),
          throwsA(
            failure(ApiOperation.experienceDetail, ApiFailureKind.connection),
          ),
        );
      }
    },
  );
}
