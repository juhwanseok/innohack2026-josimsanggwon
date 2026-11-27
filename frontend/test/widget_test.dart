import 'dart:convert';
import 'dart:io';

import 'package:first_fishing/main.dart';
import 'package:first_fishing/design.dart';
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
    for (final file in Directory(
      'assets/screens',
    ).listSync().whereType<File>()) {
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
    final files = manifest
        .listAssets()
        .where((p) => p.startsWith('assets/screens/'))
        .toList();
    expect(files, hasLength(29));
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
    for (final image in images) {
      expect(
        (await rootBundle.load(image)).lengthInBytes,
        greaterThan(0),
        reason: image,
      );
    }
  });
}
