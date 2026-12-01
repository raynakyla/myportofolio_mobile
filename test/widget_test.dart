import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myportofolio_mobile/main.dart';
import 'package:myportofolio_mobile/screens/experience_form_page.dart';
import 'package:myportofolio_mobile/screens/home_page.dart';
import 'package:myportofolio_mobile/widgets/portfolio_action_card.dart';
import 'package:myportofolio_mobile/widgets/portfolio_brand_panel.dart';
import 'package:myportofolio_mobile/widgets/portfolio_drawer.dart';

import 'support/auth_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final body = FontLoader('DM Sans')
      ..addFont(rootBundle.load('assets/fonts/dm_sans/DMSans-Variable.ttf'));
    final heading = FontLoader('Playfair Display')
      ..addFont(
        rootBundle.load(
          'assets/fonts/playfair_display/PlayfairDisplay-Variable.ttf',
        ),
      )
      ..addFont(
        rootBundle.load(
          'assets/fonts/playfair_display/PlayfairDisplay-Italic-Variable.ttf',
        ),
      );
    await Future.wait([body.load(), heading.load()]);
  });

  testWidgets('shows owner identity and all menu items', (tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('2506657283'), findsOneWidget);
    expect(find.text('Rayna Kayla Rayvanka'), findsWidgets);
    expect(find.text('PBP F'), findsOneWidget);
    expect(find.text('View Projects'), findsOneWidget);
    expect(find.text('Add Experience'), findsOneWidget);
    expect(find.text('Add Project'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
    expect(find.text('View Experiences'), findsOneWidget);
    expect(find.byType(ItemCard), findsNWidgets(5));
    expect(find.byKey(const ValueKey('home_brand_name')), findsOneWidget);
    expect(find.text('MYPORTFOLIO'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final width in [320.0, 390.0, 1280.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('full brand fits at width $width and text scale $scale', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 844);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpWidget(const MyApp());
        await tester.pumpAndSettle();

        final name = find.byKey(const ValueKey('home_brand_name'));
        final label = find.byKey(const ValueKey('home_brand_label'));
        final nameWidget = tester.widget<Text>(name);
        final paragraph = tester.renderObject<RenderParagraph>(name);
        expect(nameWidget.data, 'Rayna Kayla Rayvanka');
        expect(nameWidget.style!.fontFamily, 'Playfair Display');
        expect(nameWidget.style!.fontSize, width < 600 ? 26 : 30);
        expect(
          paragraph.textScaler.scale(nameWidget.style!.fontSize!),
          nameWidget.style!.fontSize! * scale,
        );
        expect(tester.widget<Text>(label).style!.fontFamily, 'DM Sans');
        expect(paragraph.didExceedMaxLines, isFalse);
        expect(
          tester.renderObject<RenderParagraph>(label).didExceedMaxLines,
          isFalse,
        );
        final appBar = tester.getRect(find.byType(AppBar));
        for (final text in [name, label]) {
          final bounds = tester.getRect(text);
          expect(appBar.contains(bounds.topLeft), isTrue);
          expect(appBar.contains(bounds.bottomRight), isTrue);
        }
        if (width < 600) {
          expect(
            tester.getRect(label).bottom,
            lessThan(tester.getRect(name).top),
          );
          final lines = paragraph
              .getBoxesForSelection(
                const TextSelection(baseOffset: 0, extentOffset: 20),
              )
              .map((box) => box.top)
              .toSet();
          expect(lines.length, scale == 1 ? 2 : 3);
        }
        expect(
          find.descendant(
            of: find.byType(PortfolioBrandPanel),
            matching: find.byType(BackdropFilter),
          ),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('Login cancellation keeps the original Home', (tester) async {
    await tester.pumpWidget(const MyApp());
    final home = tester.element(find.byType(MyHomePage));
    await tester.ensureVisible(find.text('Login'));
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('login_username')), findsOneWidget);
    await tester.ensureVisible(find.text('Cancel'));
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(tester.element(find.byType(MyHomePage)), same(home));
  });

  testWidgets('fits a narrow viewport without overflow', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MyApp());

    expect(tester.takeException(), isNull);
    expect(find.text('View Projects'), findsOneWidget);
    expect(find.text('Add Experience'), findsOneWidget);
    expect(find.text('Add Project'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
  });

  for (final width in [320.0, 390.0]) {
    testWidgets('Home and drawer fit 200 percent text at $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 740);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(MyApp(authState: await signedInTestAuth()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('Add Experience'));
      expect(find.text('Add Experience').hitTestable(), findsOneWidget);

      await tester.tap(find.byType(DrawerButton));
      await tester.pumpAndSettle();
      final homeTile = find.widgetWithText(ListTile, 'Home');
      final formTile = find.widgetWithText(ListTile, 'Add Experience');
      expect(tester.widget<ListTile>(homeTile).selected, isTrue);
      await tester.ensureVisible(formTile);
      expect(tester.getSize(formTile).height, greaterThanOrEqualTo(64));
      expect(tester.takeException(), isNull);
      await tester.tap(formTile);
      await tester.pumpAndSettle();
      expect(find.byType(ExperienceFormPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  for (final width in [390.0, 1280.0]) {
    testWidgets('drawer reuses Home and keeps Back predictable at $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MyApp(authState: await signedInTestAuth()));

      final home = tester.element(find.byType(MyHomePage));
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      Finder drawerTile(String label) => find.descendant(
        of: find.byType(PortfolioDrawer),
        matching: find.widgetWithText(ListTile, label),
      );
      Future<void> openDrawer() async {
        await tester.tap(find.byType(DrawerButton));
        await tester.pumpAndSettle();
      }

      await openDrawer();
      expect(tester.widget<ListTile>(drawerTile('Home')).selected, isTrue);
      await tester.tap(drawerTile('Home'));
      await tester.pumpAndSettle();
      expect(
        tester.state<ScaffoldState>(find.byType(Scaffold)).isDrawerOpen,
        isFalse,
      );
      expect(navigator.canPop(), isFalse);

      for (var cycle = 0; cycle < 3; cycle++) {
        await openDrawer();
        await tester.tap(drawerTile('Add Experience'));
        await tester.pumpAndSettle();
        final form = tester.element(find.byType(ExperienceFormPage));
        expect(navigator.canPop(), isTrue);
        expect(find.byType(MyHomePage, skipOffstage: false), findsOneWidget);
        expect(
          find.byType(ExperienceFormPage, skipOffstage: false),
          findsOneWidget,
        );

        await openDrawer();
        expect(
          tester.widget<ListTile>(drawerTile('Add Experience')).selected,
          isTrue,
        );
        await tester.tap(drawerTile('Add Experience'));
        await tester.pumpAndSettle();
        expect(tester.element(find.byType(ExperienceFormPage)), same(form));
        expect(
          tester.state<ScaffoldState>(find.byType(Scaffold)).isDrawerOpen,
          isFalse,
        );

        await openDrawer();
        await tester.tap(drawerTile('Home'));
        await tester.pumpAndSettle();
        expect(tester.element(find.byType(MyHomePage)), same(home));
        expect(
          find.byType(ExperienceFormPage, skipOffstage: false),
          findsNothing,
        );
        expect(navigator.canPop(), isFalse);
      }

      await openDrawer();
      await tester.tap(drawerTile('Add Experience'));
      await tester.pumpAndSettle();
      await openDrawer();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(ExperienceFormPage), findsOneWidget);
      expect(
        tester.state<ScaffoldState>(find.byType(Scaffold)).isDrawerOpen,
        isFalse,
      );
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(tester.element(find.byType(MyHomePage)), same(home));
      expect(navigator.canPop(), isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets('opens Experience and returns Home at width $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(MyApp(authState: await signedInTestAuth()));
      await tester.ensureVisible(find.text('Add Experience'));
      await tester.tap(find.text('Add Experience'));
      await tester.pumpAndSettle();

      expect(find.byType(ExperienceFormPage), findsOneWidget);
      expect(find.text('Experience Studio'), findsOneWidget);
      expect(find.text('A new chapter.'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      expect(find.byType(ExperienceFormPage), findsNothing);
      expect(find.text('Hi, I’m Vanka.'), findsOneWidget);
      expect(find.text('Add Experience'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
