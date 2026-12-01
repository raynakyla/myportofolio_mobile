import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:myportofolio_mobile/main.dart';
import 'package:myportofolio_mobile/screens/experience_detail_page.dart';
import 'package:myportofolio_mobile/screens/experience_list_page.dart';
import 'package:myportofolio_mobile/screens/home_page.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/widgets/portfolio_drawer.dart';

const uuid = '26c530b1-5de2-4279-a3b4-719c3972797f';
const entry = {
  'id': uuid,
  'title': 'A summer in the studio',
  'description': 'Full editorial notes.',
  'category': 'community',
  'started_at': '2025-01-01T00:30:00+07:00',
  'ended_at': '2025-04-14T11:05:00Z',
  'star_count': 7,
  'is_starred': false,
};
http.Response json(Object? body) => http.Response(jsonEncode(body), 200);

ApiClient publicApi(Future<http.Response> Function(http.Request) reply) {
  final api = ApiClient(
    client: MockClient((request) {
      expect(request.method, 'GET');
      expect(
        request.headers.keys.map((k) => k.toLowerCase()),
        isNot(contains('authorization')),
      );
      return reply(request);
    }),
  );
  addTearDown(api.close);
  return api;
}

Future<void> launch(
  WidgetTester tester,
  ApiClient api, {
  String id = uuid,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: ExperienceDetailPage(experienceId: id, apiClient: api),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets(
    'stores the UUID request, publishes UTC metadata and coalesces refresh',
    (tester) async {
      var calls = 0;
      final initial = Completer<http.Response>();
      final updated = Completer<http.Response>();
      final api = publicApi((request) {
        expect(request.url.path, '/api/v1/experiences/$uuid/');
        calls++;
        return calls == 1 ? initial.future : updated.future;
      });
      await launch(tester, api);
      expect(find.text('Loading experience…'), findsOneWidget);
      await launch(tester, api);
      initial.complete(json(entry));
      await tester.pumpAndSettle();
      for (final value in [
        'A summer in the studio',
        'Full editorial notes.',
        'Community',
        'Completed',
        'Tuesday, December 31, 2024 · 17:30 UTC',
        'Monday, April 14, 2025 · 11:05 UTC',
        '7',
        'Anonymous star state',
        'Unstarred',
        uuid,
      ]) {
        expect(find.text(value), findsOneWidget);
      }
      expect(calls, 1);
      final refresh = find.byTooltip('Refresh experience');
      await tester.tap(refresh);
      await tester.tap(refresh);
      await tester.pump();
      expect(calls, 2);
      expect(find.text('Loading experience…'), findsOneWidget);
      expect(find.text('Full editorial notes.'), findsNothing);
      updated.complete(
        json({...entry, 'title': 'Updated story', 'is_starred': true}),
      );
      await tester.pumpAndSettle();
      expect(find.text('Updated story'), findsOneWidget);
      expect(find.text('Starred'), findsOneWidget);
    },
  );

  testWidgets(
    'failed thumbnail keeps the story readable and a later 404 replaces it',
    (tester) async {
      var calls = 0;
      final api = publicApi(
        (_) async => ++calls == 1
            ? json({
                ...entry,
                'thumbnail': 'https://example.invalid/missing-detail.png',
              })
            : http.Response('private', 404),
      );
      await launch(tester, api);
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel(RegExp('no thumbnail available')),
        findsWidgets,
      );
      expect(find.text('Full editorial notes.'), findsOneWidget);
      final refresh = find.byTooltip('Refresh experience');
      final size = tester.getSize(refresh);
      expect(size.shortestSide, greaterThanOrEqualTo(48));
      await tester.tap(refresh);
      await tester.pumpAndSettle();
      expect(find.text('Experience not found'), findsOneWidget);
      expect(find.text('Full editorial notes.'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  for (final (name, failure, heading)
      in <(String, Future<http.Response> Function(), String)>[
        (
          'network',
          () async => throw http.ClientException('private transport details'),
          'Connection interrupted',
        ),
        (
          'server',
          () async => http.Response('<html>private</html>', 503),
          "Couldn't load this experience",
        ),
        (
          'invalid response',
          () async => json({'id': 'private'}),
          'Unable to read this experience',
        ),
        (
          'missing entry',
          () async => http.Response('private', 404),
          'Experience not found',
        ),
      ]) {
    testWidgets('$name offers a safe message and recovers on retry', (
      tester,
    ) async {
      var calls = 0;
      final api = publicApi(
        (_) async => ++calls == 1
            ? failure()
            : json({
                ...entry,
                'started_at': null,
                'ended_at': null,
                'thumbnail': 'bad URL',
              }),
      );
      await launch(tester, api);
      await tester.pumpAndSettle();
      expect(find.text(heading), findsOneWidget);
      expect(find.textContaining('private'), findsNothing);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(calls, 2);
      for (final value in ['Not recorded', 'Open-ended', 'Ongoing']) {
        expect(find.text(value), findsOneWidget);
      }
      expect(
        find.bySemanticsLabel(RegExp('no thumbnail available')),
        findsWidgets,
      );
    });
  }

  testWidgets(
    'late response from the previous UUID cannot replace the new story',
    (tester) async {
      final first = Completer<http.Response>();
      const next = 'aaad6faa-09d7-456b-a0ce-117788d2c44b';
      final api = publicApi(
        (request) async => request.url.path.endsWith('/$uuid/')
            ? first.future
            : json({...entry, 'id': next, 'title': 'Next story'}),
      );
      await launch(tester, api);
      await launch(tester, api, id: next);
      await tester.pumpAndSettle();
      first.complete(http.Response('private', 503));
      await tester.pumpAndSettle();
      expect(find.text('Next story'), findsOneWidget);
      expect(find.text('Try again'), findsNothing);
    },
  );

  testWidgets(
    'removed entry returns to the collection and drawer retains Home navigation',
    (tester) async {
      var listCalls = 0;
      var detailCalls = 0;
      final api = publicApi((request) async {
        if (request.url.path == '/api/v1/experiences/') {
          listCalls++;
          return json([entry]);
        }
        expect(request.url.path, '/api/v1/experiences/$uuid/');
        detailCalls++;
        return http.Response('private', 404);
      });
      await tester.pumpWidget(MyApp(apiClient: api));
      final home = tester.element(find.byType(MyHomePage));
      await tester.ensureVisible(find.text('View Experiences'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('View Experiences'));
      await tester.pumpAndSettle();
      final list = tester.element(find.byType(ExperienceListPage));
      Future<void> openDetail() async {
        await tester.ensureVisible(find.text('View details'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('View details'));
        await tester.pumpAndSettle();
        expect(find.text('Experience not found'), findsOneWidget);
      }

      Future<void> drawer(String label) async {
        await tester.tap(find.byTooltip('Open navigation'));
        await tester.pumpAndSettle();
        final tile = find.widgetWithText(ListTile, label);
        await tester.scrollUntilVisible(
          tile,
          130,
          scrollable: find.descendant(
            of: find.byType(PortfolioDrawer),
            matching: find.byType(Scrollable),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(tile);
        await tester.pumpAndSettle();
      }

      await openDetail();
      await tester.tap(find.text('Return to collection'));
      await tester.pumpAndSettle();
      expect(tester.element(find.byType(ExperienceListPage)), same(list));
      await openDetail();
      await drawer('View Experiences');
      expect(tester.element(find.byType(ExperienceListPage)), same(list));
      await openDetail();
      await drawer('Home');
      expect(tester.element(find.byType(MyHomePage)), same(home));
      expect(listCalls, 1);
      expect(detailCalls, 3);
    },
  );

  testWidgets('refresh supports keyboard activation with reduced motion', (
    tester,
  ) async {
    var calls = 0;
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await launch(
      tester,
      publicApi((_) async {
        calls++;
        return json(entry);
      }),
    );
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(calls, 2);
  });
}
