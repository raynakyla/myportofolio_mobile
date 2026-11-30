import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:myportofolio_mobile/auth/auth_state.dart';
import 'package:myportofolio_mobile/main.dart';
import 'package:myportofolio_mobile/screens/experience_detail_page.dart';
import 'package:myportofolio_mobile/screens/experience_list_page.dart';
import 'package:myportofolio_mobile/screens/home_page.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/widgets/experience_card.dart';
import 'package:myportofolio_mobile/widgets/portfolio_action_card.dart';
import 'package:myportofolio_mobile/widgets/portfolio_drawer.dart';
import 'package:provider/provider.dart';

const first = {
  'id': '26c530b1-5de2-4279-a3b4-719c3972797f',
  'title': 'Design fellowship',
  'description': 'Developed accessible experiences with the design team.',
  'category': 'personal-project',
};
final second = {
  ...first,
  'id': 'aaad6faa-09d7-456b-a0ce-117788d2c44b',
  'title': 'Community festival',
  'category': 'community',
  'ended_at': '2025-02-10T14:30:00Z',
  'thumbnail': 'https://example.invalid/missing.png',
};

http.Response collection(List<Object?> data) =>
    http.Response(jsonEncode(data), 200);

ApiClient client(
  Future<http.Response> Function() handle, {
  Map<String, String>? detail,
  VoidCallback? onDetail,
}) {
  final api = ApiClient(
    client: MockClient((request) {
      expect(request.method, 'GET');
      expect(request.headers.containsKey('Authorization'), isFalse);
      if (request.url.path != '/api/v1/experiences/') {
        expect(request.url.path, '/api/v1/experiences/${detail!['id']}/');
        onDetail?.call();
        return Future.value(http.Response(jsonEncode(detail), 200));
      }
      return handle();
    }),
  );
  addTearDown(api.close);
  return api;
}

Future<void> launch(WidgetTester tester, ApiClient api) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(fontFamily: 'DM Sans'),
      home: ExperienceListPage(apiClient: api),
    ),
  );
  await tester.pump();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    for (final font in {
      'DM Sans': 'dm_sans/DMSans-Variable.ttf',
      'Playfair Display': 'playfair_display/PlayfairDisplay-Variable.ttf',
    }.entries) {
      await (FontLoader(
        font.key,
      )..addFont(rootBundle.load('assets/fonts/${font.value}'))).load();
    }
  });

  testWidgets(
    'public Home and drawer select one collection above the same Home',
    (tester) async {
      var calls = 0;
      final api = client(() async {
        calls++;
        return collection([]);
      });
      await tester.pumpWidget(MyApp(apiClient: api));
      final home = tester.element(find.byType(MyHomePage));
      final label = PortfolioDestination.experiences.label;
      await tester.ensureVisible(find.text(label));
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(find.byType(ExperienceListPage), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(tester.element(find.byType(MyHomePage)), same(home));
      Future<void> choose(Finder open, {required bool selected}) async {
        await tester.tap(open);
        await tester.pumpAndSettle();
        final tile = find.widgetWithText(ListTile, label);
        await tester.scrollUntilVisible(
          tile,
          150,
          scrollable: find.descendant(
            of: find.byType(PortfolioDrawer),
            matching: find.byType(Scrollable),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.widget<ListTile>(tile).selected, selected);
        await tester.tap(tile);
        await tester.pumpAndSettle();
      }

      await choose(find.byType(DrawerButton), selected: false);
      final page = tester.element(find.byType(ExperienceListPage));
      await choose(find.byTooltip('Open navigation'), selected: true);
      expect(tester.element(find.byType(ExperienceListPage)), same(page));
      expect(calls, 2);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(tester.element(find.byType(MyHomePage)), same(home));
    },
  );

  testWidgets(
    'a changed action caption still opens the typed destination by keyboard',
    (tester) async {
      final auth = AuthState(client(() async => collection([])));
      addTearDown(auth.dispose);
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: auth,
          child: MaterialApp(
            home: const Scaffold(
              body: ItemCard(
                item: ItemHomepage(
                  PortfolioDestination.experiences,
                  Icons.book,
                  Colors.white,
                  Colors.black,
                  label: 'Logout',
                ),
              ),
            ),
            routes: {
              PortfolioDestination.experiences.routeName: (_) =>
                  const Scaffold(body: Text('Collection destination')),
            },
          ),
        ),
      );
      expect(find.text('Logout'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('Collection destination'), findsOneWidget);
    },
  );

  testWidgets(
    'one stored Future survives rebuilds and renders ordered public data',
    (tester) async {
      final pending = Completer<http.Response>();
      var calls = 0;
      var detailCalls = 0;
      final fresh = {...second, 'title': 'Updated festival title'};
      final api = client(
        () {
          calls++;
          return pending.future;
        },
        detail: fresh,
        onDetail: () => detailCalls++,
      );
      await launch(tester, api);
      expect(find.bySemanticsLabel('Loading experiences'), findsOneWidget);
      await launch(tester, api);
      expect(calls, 1);
      pending.complete(collection([first, second]));
      await tester.pumpAndSettle();
      expect(
        tester
            .widgetList<ExperienceCard>(find.byType(ExperienceCard))
            .map((card) => card.experience.title),
        [first['title'], second['title']],
      );
      for (final label in [
        'Personal Project',
        'Ongoing',
        'Dates unavailable',
        'Community',
        'Completed',
        'Until February 2025',
      ]) {
        expect(find.text(label), findsOneWidget);
      }
      // Both an absent thumbnail and an HTTP image failure resolve to artwork.
      await tester.ensureVisible(find.text('Community festival'));
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel(RegExp('no thumbnail available')),
        findsWidgets,
      );
      final secondCard = find.byKey(ValueKey(second['id']));
      expect(
        find.descendant(
          of: secondCard,
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Semantics &&
                widget.properties.label ==
                    'Abstract artwork, no thumbnail available',
          ),
        ),
        findsOneWidget,
      );
      final list = tester.element(find.byType(ExperienceListPage));
      final position = tester
          .state<ScrollableState>(find.byType(Scrollable))
          .position;
      final offset = position.pixels;
      await tester.tap(find.text('Community festival'));
      await tester.pumpAndSettle();
      expect(
        find.widgetWithText(ExperienceDetailPage, fresh['title']!),
        findsOneWidget,
      );
      expect(detailCalls, 1);
      await tester.tap(find.byTooltip('Back to experiences'));
      await tester.pumpAndSettle();
      expect(tester.element(find.byType(ExperienceListPage)), same(list));
      expect(position.pixels, offset);
      expect(calls, 1);
    },
  );

  testWidgets('retry and refresh recover from safe error and empty states', (
    tester,
  ) async {
    var calls = 0;
    final api = client(() async {
      calls++;
      return switch (calls) {
        1 || 3 => http.Response('<html>private error</html>', 503),
        2 => collection([]),
        _ => collection([first]),
      };
    });
    await launch(tester, api);
    await tester.pumpAndSettle();
    expect(find.text("Couldn't load experiences."), findsOneWidget);
    expect(find.textContaining('private error'), findsNothing);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('A new chapter awaits.'), findsOneWidget);
    Future<void> pull() async {
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 380));
      await tester.pumpAndSettle();
    }

    await pull();
    expect(find.text('Try again'), findsOneWidget);
    await pull();
    expect(find.text(first['title']!), findsOneWidget);
    await tester.tap(find.byTooltip('Refresh experiences'));
    await tester.pumpAndSettle();
    expect(calls, 5);
  });

  for (final width in [320.0, 390.0, 768.0, 1280.0]) {
    testWidgets('long entries fit at ${width}px with 200% text', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 844);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final title = 'Long portfolio title ' * 12;
      final description =
          'An extended description with additional details. ' * 18;
      final entry = {...first, 'title': title, 'description': description};
      await launch(
        tester,
        client(() async => collection([entry]), detail: entry),
      );
      await tester.pumpAndSettle();
      final text = tester.widget<Text>(find.text(title));
      expect(text.overflow, TextOverflow.ellipsis);
      await tester.ensureVisible(find.text('View details'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('View details'));
      await tester.pumpAndSettle();
      expect(
        find.widgetWithText(ExperienceDetailPage, description),
        findsOneWidget,
      );
      expect(tester.widget<Text>(find.text(description)).maxLines, isNull);
      await tester.ensureVisible(find.text('Reference UUID'));
      await tester.pumpAndSettle();
      expect(find.text('Reference UUID').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
