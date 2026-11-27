import 'dart:convert';
import 'dart:io';

import 'package:first_fishing/main.dart';
import 'package:first_fishing/design.dart';
import 'package:first_fishing/kit.dart';
import 'package:first_fishing/trip.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Reads the files directly: going through rootBundle here would cache
  // futures that the widget test below then awaits in another zone.
  test('Tappable layers lie inside their parents, so taps reach them', () {
    final tappable = RegExp(r'^(선택 [01]|체크 [0-4]|[1-5]점)$');
    final outside = <String>[];
    for (final file
        in Directory('assets/screens').listSync().whereType<File>()) {
      void walk(DesignLayer n, List<DesignLayer> ancestors) {
        if (n.target != null || tappable.hasMatch(n.name)) {
          var rect = n.box;
          for (final parent in ancestors.reversed) {
            // A scroll view holds content taller than itself.
            if (parent.name.contains('세로 스크롤')) break;
            final bounds = Offset.zero & parent.box.size;
            if (!bounds.inflate(0.5).contains(rect.topLeft) ||
                !bounds.inflate(0.5).contains(rect.bottomRight)) {
              outside.add('${file.path}: ${n.name} is outside ${parent.name}');
              break;
            }
            rect = rect.shift(parent.box.topLeft);
          }
        }
        for (final child in n.children) {
          walk(child, [...ancestors, n]);
        }
      }

      walk(DesignLayer(jsonDecode(file.readAsStringSync())), []);
    }
    expect(outside, isEmpty);
  });
  test('The cart follows the party size and prices are per person', () {
    final trip =
        FishingTrip()
          ..choices['party'] = 1
          ..groupSize = 3;
    expect(trip.summary, '입문자 세트 × 3');
    trip
      ..add(gearNamed('구명조끼'))
      ..add(gearNamed('뜰채'));
    expect(trip.cart, {'구명조끼': 3, '뜰채': 1});
    expect(trip.total, 5000 * 3 + 4000);
    // Shop screens track the set even when something else went in first.
    trip.add(gearNamed('입문자 세트'));
    expect((trip.mainItem, trip.mainQuantity), ('입문자 세트', 3));
    trip
      ..setQuantity('입문자 세트', 0)
      ..setQuantity('구명조끼', 0);
    expect(trip.summary, '뜰채 × 1');
  });
  test('The booking check compares rods and life jackets with the party', () {
    final trip =
        FishingTrip()
          ..choices['party'] = 1
          ..groupSize = 4;
    trip
      ..add(gearNamed('입문자 세트'))
      ..setQuantity('입문자 세트', 1)
      ..add(gearNamed('찌낚시 세트'))
      ..setQuantity('찌낚시 세트', 5)
      ..add(gearNamed('구명조끼'))
      ..setQuantity('구명조끼', 2);
    expect(trip.partyMismatches(), hasLength(2));
    trip.fitToParty();
    expect(trip.partyMismatches(), isEmpty);
    expect(trip.countOf(FishingTrip.rods), 4);
    expect(trip.cart['구명조끼'], 4);
    trip.choices['owned-gear'] = 1;
    trip.setQuantity('찌낚시 세트', 0);
    expect(trip.partyMismatches(), isEmpty, reason: 'own rods are not counted');
  });
  testWidgets('Every design route renders with its bundled artwork', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final files =
        manifest
            .listAssets()
            .where((p) => p.startsWith('assets/screens/'))
            .toList();
    expect(files, hasLength(31));
    final catalog = DesignCatalog();
    final images = <String>{};
    void inspect(DesignLayer node) {
      for (final art in [node.art, node.selectedArt].nonNulls) {
        images.add('assets/art/$art');
      }
      for (final child in node.children) {
        inspect(child);
      }
    }

    await tester.pumpWidget(const FishingApp());
    for (final file in files) {
      final route = file.split('/').last.split('.').first;
      inspect(await catalog.load(route));
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      navigator.pushReplacementNamed('/$route');
      await tester.pumpAndSettle();
      expect(find.text('9:41'), findsOneWidget, reason: route);
      expect(tester.takeException(), isNull, reason: route);
    }
    // Screens built in code rather than exported from Figma.
    for (final route in [
      'booking',
      for (var i = 0; i < 5; i++) 'setup-step-$i',
      'aquarium',
    ]) {
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      navigator.pushReplacementNamed('/$route');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: route);
    }
    for (final image in images) {
      expect(
        (await rootBundle.load(image)).lengthInBytes,
        greaterThan(0),
        reason: image,
      );
    }
  });
  testWidgets('Every Figma text fits its box at the type scale size', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final font = File('assets/fonts/NotoSansKR.ttf').readAsBytesSync();
      await (FontLoader('Noto Sans KR')
        ..addFont(Future.value(ByteData.sublistView(font)))).load();
    });
    final misfits = <String>[];
    for (final file
        in Directory('assets/screens').listSync().whereType<File>()) {
      void walk(DesignLayer n) {
        final text = n.text;
        if (text != null && text != '9:41' && !text.startsWith('©')) {
          final scale = TypeScale.of(n.size, text);
          final weight = switch (n.weight) {
            'Bold' => FontWeight.w700,
            'Medium' => FontWeight.w500,
            _ => FontWeight.w400,
          };
          final painter = TextPainter(
            text: TextSpan(
              text: keepAll(text),
              style: textStyle(scale, weight: weight),
            ),
            textDirection: TextDirection.ltr,
          );
          // Same rules as the renderer: paragraphs wrap in their box, single
          // lines get a box grown by the size change.
          final wraps =
              n.box.height > (n.line ?? n.size * 1.45) * 1.6 &&
              !text.contains('\n');
          if (wraps) {
            painter.layout(maxWidth: n.box.width);
            if (painter.height > n.box.height + 1) {
              misfits.add('${file.path} $text: too tall');
            }
          } else {
            painter.layout();
            final grow = scale.size > n.size ? scale.size / n.size : 1.0;
            final room = n.box.width * grow + (grow > 1 ? 2 : 0);
            if (painter.width > room + 1) {
              misfits.add('${file.path} $text: too wide');
            }
          }
          painter.dispose();
        }
        for (final child in n.children) {
          walk(child);
        }
      }

      walk(DesignLayer(jsonDecode(file.readAsStringSync())));
    }
    expect(misfits, isEmpty);
  });
}
