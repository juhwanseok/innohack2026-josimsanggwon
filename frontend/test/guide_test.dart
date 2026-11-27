import 'package:first_fishing/main.dart';
import 'package:first_fishing/kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// 그림 위의 눌림 영역 (Semantics 라벨로 찾는다).
Finder hot(String label) => find
    .byWidgetPredicate((w) => w is Semantics && w.properties.label == label)
    .hitTestable();

void main() {
  testWidgets('채비 가이드: 장소 → 방법 → 4단계 → 더 보기 → 홈', (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(FishingApp());
    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    nav.pushNamed('/setup');
    await tester.pumpAndSettle();
    await tester.tap(hot('바다낚시'));
    await tester.pumpAndSettle();
    await tester.tap(hot('원투낚시'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      await tester.tap(hot('다음 단계'));
      await tester.pumpAndSettle();
    }
    await tester.tap(hot('마치기'));
    await tester.pumpAndSettle();
    expect(find.text('조립을 마쳤어요!'), findsOneWidget);
    await tester.tap(find.byType(AppButton));
    await tester.pumpAndSettle();
    expect(nav.canPop(), isFalse);
  });
}
