import 'dart:async';
import 'dart:convert';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:myportofolio_mobile/auth/auth_state.dart';
import 'package:myportofolio_mobile/main.dart';
import 'package:myportofolio_mobile/models/experience_data.dart';
import 'package:myportofolio_mobile/screens/experience_form_page.dart';
import 'package:myportofolio_mobile/screens/login_page.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/widgets/experience_summary_dialog.dart';

import 'support/auth_test_support.dart';

Finder field(String name) => find.byKey(ValueKey(name));

const savedId = '26c530b1-5de2-4279-a3b4-719c3972797f';

http.Response created(http.Request request) => http.Response(
  jsonEncode({
    ...jsonDecode(request.body) as Map<String, dynamic>,
    'id': savedId,
  }),
  201,
);

Future<AuthState> openForm(
  WidgetTester tester, {
  double width = 390,
  double height = 844,
  Future<http.Response> Function(http.Request)? handle,
  Duration timeout = const Duration(seconds: 15),
}) async {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  late AuthState auth;
  final api = ApiClient(
    timeout: timeout,
    client: MockClient((request) async {
      if (request.url.path.endsWith('/auth/token/')) {
        return tokenResponse(sessionTestToken());
      }
      expect(request.url.path, '/api/v1/experiences/');
      if (request.method == 'POST') {
        expect(
          request.headers['Authorization'] == 'Token ${auth.token}',
          isTrue,
        );
      }
      if (handle != null) return handle(request);
      expect(request.method, 'POST');
      return created(request);
    }),
  );
  addTearDown(api.close);
  auth = AuthState(api);
  addTearDown(auth.dispose);
  expect(await auth.login('test-owner', sessionTestToken()), isTrue);
  await tester.pumpWidget(MyApp(apiClient: api, authState: auth));
  await tester.ensureVisible(find.text('Add Experience'));
  await tester.tap(find.text('Add Experience'));
  await tester.pumpAndSettle();
  return auth;
}

Future<void> enter(WidgetTester tester, String name, String text) async {
  await tester.ensureVisible(field(name));
  await tester.enterText(field(name), text);
  await tester.pump();
}

Future<void> chooseCategory(WidgetTester tester) async {
  await tester.ensureVisible(field('category'));
  await tester.tap(field('category'));
  await tester.pumpAndSettle();
  // The options come from Experience.EXPERIENCE_CHOICES, not Project categories.
  for (final category in ExperienceCategory.values) {
    expect(find.text(category.label).last, findsOneWidget);
  }
  await tester.tap(find.text('Community').last);
  await tester.pumpAndSettle();
}

Future<void> fillRequired(WidgetTester tester) async {
  await enter(tester, 'title', '  Panitia kampus  ');
  await enter(
    tester,
    'description',
    '  Menyelenggarakan kegiatan komunitas.  ',
  );
  await chooseCategory(tester);
}

Future<void> save(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Save experience'));
  await tester.tap(find.text('Save experience'));
  await tester.pumpAndSettle();
}

void expectSummary(WidgetTester tester, String name, String value) {
  expect(tester.widget<Text>(field('summary_$name')).data, value);
}

Future<void> closeSummary(WidgetTester tester) async {
  expect(find.byType(AlertDialog), findsOneWidget);
  final form = tester.element(find.byType(ExperienceFormPage));
  await tester.tap(find.widgetWithText(TextButton, 'Close'));
  await tester.pumpAndSettle();
  expect(find.byType(AlertDialog), findsNothing);
  expect(find.byType(ExperienceSummaryDialog), findsNothing);
  expect(tester.element(find.byType(ExperienceFormPage)), same(form));
}

Future<void> setCompleted(WidgetTester tester) async {
  await tester.ensureVisible(find.byType(SwitchListTile));
  await tester.tap(find.byType(SwitchListTile));
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    // Use the bundled fonts for responsive layout checks, as widget_test does.
    for (final entry in {
      'DM Sans': ['assets/fonts/dm_sans/DMSans-Variable.ttf'],
      'Playfair Display': [
        'assets/fonts/playfair_display/PlayfairDisplay-Variable.ttf',
        'assets/fonts/playfair_display/PlayfairDisplay-Italic-Variable.ttf',
      ],
    }.entries) {
      final loader = FontLoader(entry.key);
      for (final asset in entry.value) {
        loader.addFont(rootBundle.load(asset));
      }
      await loader.load();
    }
  });

  testWidgets(
    'one POST uses writable fields and the collection reloads server data',
    (tester) async {
      final response = Completer<http.Response>();
      var posts = 0;
      var lists = 0;
      final canonical = {
        'id': savedId,
        'title': 'Published title',
        'description': 'Reviewed story',
        'category': 'community',
        'star_count': 3,
      };
      await openForm(
        tester,
        handle: (request) async {
          if (request.method == 'GET') {
            lists++;
            expect(request.headers.containsKey('Authorization'), isFalse);
            return http.Response(jsonEncode([canonical]), 200);
          }
          posts++;
          expect(jsonDecode(request.body), {
            'title': 'Panitia kampus',
            'description': 'Menyelenggarakan kegiatan komunitas.',
            'category': 'community',
            'thumbnail': null,
            'started_at': '2026-05-20T10:00:00.000Z',
            'ended_at': null,
          });
          return response.future;
        },
      );
      await fillRequired(tester);
      await enter(tester, 'started_at', '2026-05-20 10:00');
      final button = find.text('Save experience');
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.tap(button);
      await tester.pump();
      expect(posts, 1);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Saving experience…'),
            )
            .onPressed,
        isNull,
      );
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.byType(ExperienceFormPage), findsOneWidget);
      response.complete(http.Response(jsonEncode(canonical), 201));
      await tester.pumpAndSettle();
      expectSummary(tester, 'id', savedId);
      expectSummary(tester, 'title', 'Published title');
      expectSummary(tester, 'star_count', '3');
      await tester.tap(find.text('View experiences'));
      await tester.pumpAndSettle();
      expect(lists, 1);
      expect(find.text('Published title'), findsOneWidget);
      expect(
        find.byType(ExperienceFormPage, skipOffstage: false),
        findsNothing,
      );
    },
  );

  for (final (status, message) in [
    (400, 'server rejected'),
    (403, 'permission'),
    (503, 'could not confirm'),
    (201, 'could not be read'),
    (0, 'may already be saved'),
  ]) {
    testWidgets(
      'failure $status preserves the draft, shows a SnackBar and keeps the session',
      (tester) async {
        var posts = 0;
        final auth = await openForm(
          tester,
          timeout: const Duration(milliseconds: 200),
          handle: (_) async {
            posts++;
            if (status == 0) return Completer<http.Response>().future;
            return http.Response('private response', status);
          },
        );
        await fillRequired(tester);
        await save(tester);
        await tester.pump(const Duration(milliseconds: 250));
        await tester.pumpAndSettle();
        expect(auth.isLoggedIn, isTrue);
        expect(
          find.descendant(
            of: find.byType(SnackBar),
            matching: find.textContaining(message),
          ),
          findsOneWidget,
        );
        expect(find.textContaining('private response'), findsNothing);
        expect(find.byType(ExperienceSummaryDialog), findsNothing);
        expect(
          tester.widget<TextFormField>(field('title')).controller!.text,
          '  Panitia kampus  ',
        );
        expect(posts, 1);
      },
    );
  }

  for (final cancel in [true, false]) {
    testWidgets(
      '401 preserves the draft across reauthentication, cancel=$cancel',
      (tester) async {
        var posts = 0;
        final auth = await openForm(
          tester,
          handle: (r) async =>
              ++posts == 1 ? http.Response('{}', 401) : created(r),
        );
        await fillRequired(tester);
        await save(tester);
        expect(auth.isLoggedIn, isFalse);
        expect(find.byType(LoginPage), findsOneWidget);
        if (cancel) {
          await tester.ensureVisible(find.text('Cancel'));
          await tester.tap(find.text('Cancel'));
        } else {
          await tester.enterText(field('login_username'), 'test-owner');
          await tester.enterText(field('login_password'), sessionTestToken());
          final login = find.widgetWithText(FilledButton, 'Login');
          await tester.ensureVisible(login);
          await tester.tap(login);
        }
        await tester.pumpAndSettle();
        expect(auth.isLoggedIn, !cancel);
        expect(posts, 1);
        expect(
          tester.widget<TextFormField>(field('description')).controller!.text,
          '  Menyelenggarakan kegiatan komunitas.  ',
        );
        if (!cancel) {
          await tester.pump(const Duration(seconds: 5));
          await tester.pumpAndSettle();
          await save(tester);
          expect(posts, 2);
          expect(find.byType(ExperienceSummaryDialog), findsOneWidget);
        }
      },
    );
  }

  testWidgets('late 401 after disposal leaves a newer session intact', (
    tester,
  ) async {
    final response = Completer<http.Response>();
    final auth = await openForm(tester, handle: (_) => response.future);
    await fillRequired(tester);
    await save(tester);
    final old = auth.token!;
    auth.invalidateSession(old);
    await auth.login('replacement', sessionTestToken());
    final replacement = auth.token;
    await tester.pumpWidget(const SizedBox());
    response.complete(http.Response('{}', 401));
    await tester.pumpAndSettle();
    expect(auth.token == replacement, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'session loss before Save requires login and an explicit submission',
    (tester) async {
      var posts = 0;
      final auth = await openForm(
        tester,
        handle: (request) async {
          posts++;
          return created(request);
        },
      );
      await fillRequired(tester);
      auth.invalidateSession(auth.token!);
      await save(tester);
      expect(posts, 0);
      await tester.enterText(field('login_username'), 'test-owner');
      await tester.enterText(field('login_password'), sessionTestToken());
      final login = find.widgetWithText(FilledButton, 'Login');
      await tester.ensureVisible(login);
      await tester.tap(login);
      await tester.pumpAndSettle();
      expect(posts, 0);
      expect(
        tester.widget<TextFormField>(field('title')).controller!.text,
        '  Panitia kampus  ',
      );
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await save(tester);
      expect(posts, 1);
      expect(find.byType(ExperienceSummaryDialog), findsOneWidget);
    },
  );

  testWidgets(
    'the direct creation route guards entry and cancellation returns Home',
    (tester) async {
      await tester.pumpWidget(const MyApp());
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      navigator.pushNamed('/experience/add');
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);
      expect(field('title'), findsNothing);
      await tester.ensureVisible(find.text('Cancel'));
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Add Experience'), findsOneWidget);
      expect(navigator.canPop(), isFalse);
    },
  );

  testWidgets('empty and whitespace-only required fields are rejected', (
    tester,
  ) async {
    await openForm(
      tester,
      handle: (_) async => fail('Invalid input sent a request'),
    );
    await save(tester);
    expect(find.text('Title is required.'), findsOneWidget);
    expect(find.text('Story is required.'), findsOneWidget);
    expect(find.text('Choose a category.'), findsOneWidget);

    expect(find.byType(ExperienceSummaryDialog), findsNothing);
    expect(find.byType(AlertDialog), findsNothing);
    // Save scrolls back to the first invalid field on a phone.
    expect(field('title').hitTestable(), findsOneWidget);

    await enter(tester, 'title', '   ');
    await enter(tester, 'description', ' \n ');
    await save(tester);
    expect(find.text('Title is required.'), findsOneWidget);
    expect(find.text('Story is required.'), findsOneWidget);

    expect(find.byType(ExperienceSummaryDialog), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'rejects a title over the Django limit and invalid optional URLs',
    (tester) async {
      await openForm(tester);
      await fillRequired(tester);
      await enter(tester, 'title', 'x' * 256);
      for (final url in [
        'bukan-url',
        'javascript:alert(1)',
        'https://',
        'https://exa mple.com',
        'https://example..com',
        'https://-example.com',
        'https://999.999.999.999',
        'https://example.com:99999',
        'https://example.com/${'x' * 200}',
      ]) {
        await enter(tester, 'thumbnail', url);
        await save(tester);
        expect(
          find.text('Title must be 255 characters or fewer.'),
          findsOneWidget,
        );
        expect(find.textContaining('Enter a valid HTTP'), findsOneWidget);

        expect(find.byType(ExperienceSummaryDialog), findsNothing);
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Save reaches the first remaining error and edits revalidate', (
    tester,
  ) async {
    await openForm(tester);
    await fillRequired(tester);
    await enter(tester, 'thumbnail', 'bukan-url');
    await enter(tester, 'started_at', '2026-02-30 10:00');
    // Errors appear after the first Save attempt, then update on edits.
    expect(find.textContaining('Enter a valid HTTP'), findsNothing);
    await save(tester);
    expect(field('thumbnail').hitTestable(), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    await enter(tester, 'thumbnail', 'https://example.com/photo.jpg');
    await tester.pumpAndSettle();
    expect(find.textContaining('Enter a valid HTTP'), findsNothing);
    await save(tester);
    expect(field('started_at').hitTestable(), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    await enter(tester, 'started_at', '2026-05-20 10:00');
    await tester.pumpAndSettle();
    expect(
      find.text('Enter a valid UTC date using YYYY-MM-DD HH:mm.'),
      findsNothing,
    );

    await setCompleted(tester);
    expect(
      find.text('Enter an end date or mark the experience as ongoing.'),
      findsOneWidget,
    );
    await enter(tester, 'ended_at', '2026-05-19 10:00');
    expect(
      find.text('End date must be on or after the start date.'),
      findsOneWidget,
    );
    await setCompleted(tester);
    expect(
      find.text('End date must be on or after the start date.'),
      findsNothing,
    );
    await save(tester);
    expect(find.byType(AlertDialog), findsOneWidget);
    await closeSummary(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'rejects impossible dates, reversed dates, and missing end for completed work',
    (tester) async {
      await openForm(tester);
      await fillRequired(tester);
      await enter(tester, 'started_at', '2026-02-30 10:00');
      await save(tester);
      expect(
        find.text('Enter a valid UTC date using YYYY-MM-DD HH:mm.'),
        findsOneWidget,
      );

      expect(find.byType(ExperienceSummaryDialog), findsNothing);

      await enter(tester, 'started_at', '2026-05-20 10:00');
      await setCompleted(tester);
      await save(tester);
      expect(
        find.text('Enter an end date or mark the experience as ongoing.'),
        findsOneWidget,
      );
      await enter(tester, 'ended_at', '2026-05-19 10:00');
      await save(tester);
      expect(
        find.text('End date must be on or after the start date.'),
        findsOneWidget,
      );

      expect(find.byType(ExperienceSummaryDialog), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  for (final width in [390.0, 1280.0]) {
    testWidgets(
      'valid ongoing experience allows empty optional fields at $width',
      (tester) async {
        await openForm(tester, width: width);
        await fillRequired(tester);
        expect(
          tester.widget<TextFormField>(field('ended_at')).enabled,
          isFalse,
        );
        await save(tester);
        expect(find.text('Experience saved.'), findsOneWidget);
        expectSummary(tester, 'title', 'Panitia kampus');
        expectSummary(
          tester,
          'description',
          'Menyelenggarakan kegiatan komunitas.',
        );
        expectSummary(tester, 'category', 'Community');
        expectSummary(tester, 'thumbnail', 'Not provided');
        expectSummary(tester, 'started_at', 'Not provided');
        expectSummary(tester, 'is_ongoing', 'Yes');
        expectSummary(tester, 'ended_at', 'Open-ended');
        await closeSummary(tester);
        expect(
          tester.widget<TextFormField>(field('title')).controller!.text,
          isEmpty,
        );
        expect(
          tester.widget<TextFormField>(field('description')).controller!.text,
          isEmpty,
        );
        expect(
          tester
              .state<FormFieldState<ExperienceCategory>>(field('category'))
              .value,
          isNull,
        );
        expect(
          tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
          isTrue,
        );
        expect(tester.takeException(), isNull);
        await fillRequired(tester);

        await enter(tester, 'description', 'Keterangan diperbarui.');

        await save(tester);
        expectSummary(tester, 'description', 'Keterangan diperbarui.');
        await closeSummary(tester);
      },
    );
  }

  testWidgets(
    'valid completed dates can become ongoing and stale end dates are cleared',
    (tester) async {
      await openForm(tester);
      await fillRequired(tester);
      await enter(tester, 'thumbnail', '  https://example.com/photo.jpg  ');
      await enter(tester, 'started_at', '2026-05-20 10:00');
      await setCompleted(tester);
      await enter(tester, 'ended_at', '2026-06-21 17:35');
      await save(tester);
      expectSummary(tester, 'thumbnail', 'https://example.com/photo.jpg');
      expectSummary(tester, 'started_at', '2026-05-20 10:00 UTC');
      expectSummary(tester, 'is_ongoing', 'No');
      expectSummary(tester, 'ended_at', '2026-06-21 17:35 UTC');
      await closeSummary(tester);
      for (final name in ['thumbnail', 'started_at', 'ended_at']) {
        expect(
          tester.widget<TextFormField>(field(name)).controller!.text,
          isEmpty,
        );
      }
      await fillRequired(tester);
      await setCompleted(tester);
      await enter(tester, 'ended_at', '2026-06-21 17:35');
      await setCompleted(tester);
      expect(
        tester.widget<TextFormField>(field('ended_at')).controller!.text,
        isEmpty,
      );
      expect(tester.widget<TextFormField>(field('ended_at')).enabled, isFalse);

      await save(tester);
      expectSummary(tester, 'is_ongoing', 'Yes');
      expectSummary(tester, 'ended_at', 'Open-ended');
      await closeSummary(tester);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'form scrolls with keyboard insets and retains input when its drawer closes',
    (tester) async {
      await openForm(tester);
      await enter(tester, 'title', 'Tetap tersimpan di form');
      tester.view.viewInsets = const FakeViewPadding(bottom: 320);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Save experience'));
      expect(find.text('Save experience').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byType(DrawerButton));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, 'Add Experience'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextFormField>(field('title')).controller!.text,
        'Tetap tersimpan di form',
      );
      expect(tester.takeException(), isNull);
    },
  );

  for (final width in [320.0, 390.0, 1280.0]) {
    testWidgets(
      'form errors remain readable at 200 percent text and width $width',
      (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await openForm(tester, width: width);
        await enter(tester, 'thumbnail', 'bukan-url');
        await save(tester);
        for (final message in [
          'Title is required.',
          'Story is required.',
          'Choose a category.',
          'Enter a valid HTTP or HTTPS URL of up to 200 characters.',
        ]) {
          final error = find.text(message);
          expect(error, findsOneWidget);
          await tester.ensureVisible(error);
          expect(error.hitTestable(), findsOneWidget);
          expect(
            tester.renderObject<RenderParagraph>(error).didExceedMaxLines,
            isFalse,
          );
        }
        expect(find.byType(ExperienceSummaryDialog), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('long summary scrolls while Close stays reachable at $width', (
      tester,
    ) async {
      await openForm(tester, width: width, height: width < 600 ? 640 : 900);
      if (width == 320) {
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpAndSettle();
      }
      await fillRequired(tester);
      final description = List.generate(
        60,
        (index) =>
            'Paragraf $index: Mengatur kegiatan, berkolaborasi dengan tim, '
            'dan mempelajari hal baru dalam pengalaman ini.',
      ).join('\n\n');
      await enter(tester, 'description', description);
      await save(tester);
      expectSummary(tester, 'description', description);
      expect(find.text('Close').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);

      final scrollable = find.descendant(
        of: field('summary_scroll'),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        field('summary_ended_at'),
        600,
        scrollable: scrollable,
        maxScrolls: 100,
      );
      await tester.pumpAndSettle();
      expect(field('summary_ended_at').hitTestable(), findsOneWidget);
      expect(find.text('Close').hitTestable(), findsOneWidget);
      await closeSummary(tester);
      expect(
        tester.widget<TextFormField>(field('description')).controller!.text,
        isEmpty,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'Save supports keyboard focus and only submits a mouse press on release',
    (tester) async {
      await openForm(tester, width: 1280);
      await fillRequired(tester);
      await tester.ensureVisible(find.text('Save experience'));
      Focus.of(tester.element(find.text('Save experience'))).requestFocus();
      await tester.pumpAndSettle();
      expect(
        Focus.of(tester.element(find.text('Save experience'))).hasFocus,
        isTrue,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.byType(ExperienceSummaryDialog), findsOneWidget);
      await closeSummary(tester);

      await fillRequired(tester);
      await tester.ensureVisible(find.text('Save experience'));
      await tester.pumpAndSettle();
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer();
      await mouse.moveTo(tester.getCenter(find.text('Save experience')));
      await tester.pumpAndSettle();
      await mouse.down(tester.getCenter(find.text('Save experience')));
      await tester.pump(const Duration(milliseconds: 150));
      expect(find.byType(ExperienceSummaryDialog), findsNothing);
      await mouse.up();
      await tester.pumpAndSettle();
      expect(find.byType(ExperienceSummaryDialog), findsOneWidget);
      await closeSummary(tester);
      expect(tester.takeException(), isNull);
    },
  );
}
