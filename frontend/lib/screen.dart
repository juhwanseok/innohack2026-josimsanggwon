import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'design.dart';
import 'kit.dart';
import 'trip.dart';

/// Draws one screen exported from Figma (`assets/screens/<route>.json`).
class FishingScreen extends StatefulWidget {
  const FishingScreen({
    super.key,
    required this.route,
    required this.catalog,
    required this.trip,
  });
  final String route;
  final DesignCatalog catalog;
  final FishingTrip trip;
  @override
  State<FishingScreen> createState() => _FishingScreenState();
}

class _FishingScreenState extends State<FishingScreen> {
  static const ink = Palette.ink;

  /// Screens that describe the one reservation (HN-1128), so they follow the
  /// cart instead of the Figma sample (입문자 세트 × 2 out of 3 in stock).
  static const bookingRoutes = {
    'reservation',
    'reservation-done',
    'return-guide',
    'review',
    'review-complete',
    'shop',
    'approve',
    'pickup',
    'check-return',
    'return-complete',
  };
  static const stock = 8;

  /// Chapter progress in each header as (step, total); null hides it.
  static const progress = <String, (int, int)?>{
    'welcome': null,
    'party': null,
    'owned-gear': null,
    'setup': null,
    'rental-map': (1, 5),
    'catalog': (2, 5),
    'equipment': (2, 5),
    'starter-set': (2, 5),
    'float-set': (2, 5),
    'rod': (2, 5),
    'reel': (2, 5),
    'life-jacket': (2, 5),
    'net': (2, 5),
    'spots': (3, 5),
    'reservation': (5, 5),
    'reservation-done': (5, 5),
  };

  static const icons = {
    'camera': Icons.photo_camera_outlined,
    'guide': Icons.straighten,
    'expand': Icons.open_in_full,
  };

  FishingTrip get trip => widget.trip;
  String get route => widget.route;

  /// The fullscreen aquarium reuses the home screen's tank.
  String get source => route == 'aquarium' ? 'home' : route;
  int get party => trip.party;
  String get unit => trip.mainItem.endsWith('세트') ? '세트' : '개';

  /// The rental item a detail page is about.
  Gear? get gear => gearAt(route);

  bool get stepsHidden =>
      progress.containsKey(route) && progressFor(route) == null;

  /// The first card's selection frame, reused so every selected card looks
  /// the same as the one Figma draws for card 0.
  DesignLayer? selectionFrame;

  /// Simulated approval by the shop while "예약을 요청했어요" is shown.
  Timer? approval;

  (int, int)? progressFor(String route) =>
      route == 'spots' && trip.cart.isEmpty ? null : progress[route];

  @override
  void initState() {
    super.initState();
    if (route == 'aquarium') {
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    }
    if (route == 'reservation' && !trip.confirmed) {
      approval = Timer(const Duration(seconds: 3), confirm);
    }
  }

  @override
  void dispose() {
    approval?.cancel();
    if (route == 'aquarium') {
      SystemChrome.setPreferredOrientations([]);
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
    super.dispose();
  }

  void confirm() {
    approval?.cancel();
    if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
    trip.confirmed = true;
    Navigator.of(context).pushReplacementNamed('/reservation-done');
  }

  void move(String target) {
    final nav = Navigator.of(context);
    switch (target) {
      case 'capture':
        askGuide();
        return;
      case 'back':
        if (nav.canPop()) {
          nav.pop();
        } else {
          nav.pushReplacementNamed('/');
        }
        return;
      case 'home':
        nav.pushNamedAndRemoveUntil('/', (_) => false);
        return;
      case 'checkout':
        if (trip.cart.isEmpty) trip.add(trip.recommended);
        nav.pushNamed('/spots');
        return;
      case 'spot-next':
        nav.pushNamed(trip.cart.isEmpty ? '/rental-map' : '/booking');
        return;
      case 'reservation-done':
        confirm();
        return;
      case 'review-complete' when trip.rating == 0:
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('별점을 선택해 주세요.')));
        return;
      case 'reservation' when route == 'equipment':
        // Menu "장비 선택": rent the chosen item, then pick a spot.
        final choice = trip.choices['equipment'] ?? 0;
        trip.add(gearNamed(choice == 0 ? '입문자 세트' : '낚싯대 단품'));
        nav.pushNamed('/spots');
        return;
    }
    nav.pushNamed('/$target');
  }

  void addToCart(Gear gear) {
    setState(() => trip.add(gear));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            '장바구니에 담았어요  ·  ${gear.name} ${trip.cart[gear.name]}개'
            '  (모두 ${trip.cart.length}종)',
          ),
        ),
      );
  }

  /// Asks whether to see the photo guide before opening the camera.
  Future<void> askGuide() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xffdde2e8),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Image.asset(
                    'assets/art/37-로고-원화.png',
                    width: 56,
                    height: 56,
                    excludeFromSemantics: true,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: label(
                      '촬영 가이드를 먼저 볼까요?',
                      20,
                      weight: FontWeight.w700,
                      color: Palette.title,
                      line: 28,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              label(
                '줄자와 함께 찍는 방법을 보면 크기를 더 정확하게 추정할 수 있어요.',
                15,
                color: Palette.sub,
                line: 22,
              ),
              const SizedBox(height: 20),
              AppButton(
                '가이드 보고 찍기',
                onTap: () => Navigator.pop(context, 'guide'),
              ),
              const SizedBox(height: 10),
              AppButton(
                '바로 촬영하기',
                secondary: true,
                onTap: () => Navigator.pop(context, 'camera'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted) return;
    if (choice == 'guide') move('photo-guide');
    if (choice == 'camera') capture();
  }

  /// Opens the device camera; a taken photo goes to the estimate screen.
  Future<void> capture() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final shot = await ImagePicker().pickImage(
        source: ImageSource.camera,
        maxWidth: 1600,
      );
      if (shot == null) return;
      trip.photo = await shot.readAsBytes();
      if (mounted) move('estimate');
    } on PlatformException {
      messenger.showSnackBar(
        const SnackBar(content: Text('카메라를 열 수 없어요. 카메라 권한을 확인해 주세요.')),
      );
    }
  }

  Future<void> menu() async {
    final next = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final entry in {
              'welcome': '출조 준비',
              'equipment': '장비 선택',
              'shop': '업소 현황',
            }.entries)
              ListTile(
                title: Text(entry.value),
                onTap: () => Navigator.pop(context, entry.key),
              ),
          ],
        ),
      ),
    );
    if (mounted && next != null) move(next);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: route == 'aquarium'
        ? const Color(0xff0f2740)
        : Palette.page,
    body: FutureBuilder<DesignLayer>(
      future: widget.catalog.load(source),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: TextButton(
              onPressed: () => move('home'),
              child: const Text('홈으로 돌아가기'),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final screen = snapshot.requireData;
        if (route == 'aquarium') return aquarium(screen);
        selectionFrame = findLayer(screen, '선택 테두리');
        final hasDeviceStatusBar = MediaQuery.viewPaddingOf(context).top > 0;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.dark,
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, viewport) {
                final scale = math.min(viewport.maxWidth / 390, 1.0);
                final height = viewport.maxHeight / scale;
                return Center(
                  child: SizedBox(
                    width: 390 * scale,
                    height: viewport.maxHeight,
                    child: FittedBox(
                      alignment: Alignment.topCenter,
                      fit: BoxFit.fill,
                      child: SizedBox(
                        width: 390,
                        height: height,
                        child: ColoredBox(
                          color: Colors.white,
                          child: Column(
                            children: [
                              for (final section in screen.children)
                                if (!hasDeviceStatusBar ||
                                    section.name != '시스템 상태바')
                                  sectionWidget(section),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    ),
  );

  /// "내 어항" on its own, as large as the landscape screen allows.
  Widget aquarium(DesignLayer home) {
    final tank = findLayer(home, '내 어항 · 수조')!.children.first;
    return SafeArea(
      child: Stack(
        children: [
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 44),
              child: FittedBox(
                child: SizedBox(
                  width: tank.box.width,
                  height: tank.box.height,
                  child: layer(tank),
                ),
              ),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            bottom: 12,
            child: label(
              '내 어항  ·  1마리  ·  감성돔 약 24 cm (추정)  ·  11월 28일',
              14,
              weight: FontWeight.w500,
              color: Colors.white,
              align: TextAlign.center,
              line: 22,
            ),
          ),
          Positioned(
            top: 20,
            right: 20,
            child: Semantics(
              button: true,
              label: '전체 화면 닫기',
              child: Material(
                color: Colors.white,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => Navigator.of(context).pop(),
                  child: const SizedBox.square(
                    dimension: 48,
                    child: Icon(Icons.close, color: Palette.ink),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget sectionWidget(DesignLayer section) {
    if (section.name.contains('세로 스크롤')) {
      final content = section.children.first;
      return Expanded(
        child: SingleChildScrollView(
          child: SizedBox(
            width: 390,
            height: content.box.height,
            child: layer(content),
          ),
        ),
      );
    }
    if (route == 'map-fullscreen' && section.art != null) {
      return Expanded(
        child: FittedBox(
          fit: BoxFit.fill,
          child: SizedBox(
            width: section.box.width,
            height: section.box.height,
            child: layer(section),
          ),
        ),
      );
    }
    if (section.name.contains('푸터')) {
      if (footer() case final footer?) return footer;
    }
    return SizedBox(
      width: section.box.width,
      height: section.box.height,
      child: layer(section),
    );
  }

  /// Footers whose buttons are not in the Figma file.
  Widget? footer() {
    if (gear case final gear?) {
      final inCart = trip.cart.containsKey(gear.name);
      return FooterBar(
        flex: const [2, 3],
        children: [
          AppButton(
            inCart ? '담았어요 ✓' : '장바구니 담기',
            secondary: true,
            onTap: () => addToCart(gear),
          ),
          AppButton(
            '예약하기',
            onTap: () {
              trip.add(gear);
              move('spots');
            },
          ),
        ],
      );
    }
    return switch (route) {
      'camera' => FooterBar(
        flex: const [2, 3],
        children: [
          AppButton('홈으로', secondary: true, onTap: () => move('home')),
          AppButton('카메라 촬영하기', onTap: capture),
        ],
      ),
      'setup' => FooterBar(
        children: [AppButton('세팅 마치고 홈으로', onTap: () => move('home'))],
      ),
      _ => null,
    };
  }

  static DesignLayer? findLayer(DesignLayer n, String name) {
    if (n.name == name) return n;
    for (final child in n.children) {
      final found = findLayer(child, name);
      if (found != null) return found;
    }
    return null;
  }

  String text(DesignLayer n) {
    final text = n.text ?? '';
    if ((n.id == '12:245' || n.id == '12:260') && trip.rating > 0) {
      return '${trip.rating}점';
    }
    if (n.id == '12:263') {
      return trip.review.trim().isEmpty ? '남긴 한 줄 후기가 없어요.' : trip.review;
    }
    final recommended = trip.recommended;
    final count = trip.defaultQuantity(recommended);
    switch (text) {
      case '2명 이상' when (trip.choices['party'] ?? 0) == 1:
        return '${trip.groupSize}명';
      case '출조 준비 마치기':
        return '장비 빌리러 가기';
      case '처음이라면 세트부터 살펴보세요.':
        if (trip.ownsGear) return '장비가 있다면 구명조끼만 빌려도 돼요.';
        return party == 1
            ? '처음이라면 ${recommended.name} 하나면 충분해요.'
            : '$party명이면 ${recommended.name} $count개를 추천해요.';
      case '1일 대여료 · 예시':
        return '1일 대여료 · 1인 기준';
      case '대여점 지도 보기':
        return trip.cart.isEmpty
            ? '${recommended.name} $count개로 예약하기'
            : '담은 장비 ${trip.cart.length}종 예약하기';
      case '찌와 미끼까지 들어 있어요.\n이 세트로 빌려볼까요?' when party > 1:
        return '$party명이면 $party세트를 추천해요.\n찌와 미끼까지 들어 있어요.';
      case '1일 대여료' when gear != null:
        return gear!.personal ? '1일 대여료 · 1인 기준' : '1일 대여료 · 1개 기준';
      case '시연용 가격  ·  미포 앞 대여점에서 수령' when gear != null:
        return gear!.personal && party > 1
            ? '$party명이면 ${won(gear!.price * party)}  ·  미포 앞 대여점에서 수령'
            : '시연용 가격  ·  미포 앞 대여점에서 수령';
      case '장비 세팅 시작하기':
        return trip.cart.isEmpty ? '장비 빌리러 가기' : '이 장소로 예약하기';
      case '카메라 열기':
        return '다음 안내 보기';
      case '근처 낚시 장소 보기' when route == 'reservation':
        return '예약 확정 확인하기';
    }
    return booking(text);
  }

  /// Replaces the Figma sample booking with the visitor's party and cart.
  String booking(String text) {
    if (route == 'rental-map' || route == 'equipment' || route == 'home') {
      return text
          .replaceAll(RegExp(r'·   2명$'), '·   $party명')
          .replaceAll('3세트', '$stock세트');
    }
    if (!bookingRoutes.contains(route)) return text;
    final quantity = trip.mainQuantity;
    return text
        .replaceAllMapped(
          RegExp(r'입문자 세트( × \d)?'),
          (m) => m[1] == null ? trip.mainItem : trip.summary,
        )
        .replaceAllMapped(RegExp(r'(대여 가능 )?(\d)세트'), (m) {
          final count = switch (int.parse(m[2]!)) {
            2 => quantity,
            1 when m[1] != null => math.max(stock - quantity, 0),
            3 => stock,
            final sample => sample,
          };
          return '${m[1] ?? ''}$count$unit';
        });
  }

  /// Where a child sits in its parent; the chapter title moves up to the
  /// back button's line when the step progress above it is hidden.
  /// Centred button labels get the whole button, since some are now longer
  /// than the Figma sample text.
  Rect boxOf(DesignLayer parent, DesignLayer item) {
    if (parent.name == '챕터 안내' && item.text != null && stepsHidden) {
      return item.box.shift(const Offset(0, -12.5));
    }
    if (parent.name == '버튼 면' && item.text != null && item.align == 'CENTER') {
      return Rect.fromLTWH(
        12,
        item.box.top,
        parent.box.width - 24,
        item.box.height,
      );
    }
    // Replaced left-aligned text may run past its Figma box: let it use the
    // rest of the row rather than shrink.
    if (item.text != null && item.align == 'LEFT' && text(item) != item.text) {
      return Rect.fromLTWH(
        item.box.left,
        item.box.top,
        math.max(item.box.width, parent.box.width - item.box.left),
        item.box.height,
      );
    }
    return item.box;
  }

  Widget layer(DesignLayer n, {int? star, bool hideDefault = false}) {
    final isChoice =
        RegExp(r'^선택 [01]$').hasMatch(n.name) &&
        n.box.top > 0 &&
        n.children.any((child) => child.name == n.name);
    final choice = isChoice ? int.parse(n.name.split(' ').last) : null;
    final selected = choice != null && (trip.choices[route] ?? 0) == choice;
    // Setup guide: the old "완료 체크" buttons now open each step's guide.
    final setupButton =
        RegExp(r'^체크 [0-4]$').hasMatch(n.name) && n.id.startsWith('11:');
    final setupStep = setupButton ? int.parse(n.name.split(' ').last) : null;
    star = RegExp(r'^[1-5]점$').hasMatch(n.name) ? int.parse(n.name[0]) : star;
    hideDefault = hideDefault || (isChoice && (trip.choices[route] ?? 0) != 0);
    if (hideDefault && (n.name == '선택 테두리' || n.text == '✓')) {
      return const SizedBox.shrink();
    }
    // The mascot's white outline is a Figma vector exported without its path,
    // so it would draw as a white rectangle behind the otter.
    if (n.name == '캐릭터 윤곽') return const SizedBox.shrink();
    if (n.name == '크게 보기' && route == 'aquarium') {
      return const SizedBox.shrink();
    }
    if (n.name == '진행바와 수치' && progress.containsKey(route)) {
      final p = progressFor(route);
      return p == null
          ? const SizedBox.shrink()
          : StepProgress(step: p.$1, total: p.$2);
    }
    if (n.widget == 'party-count') return partyCount();
    final art = n.selectedArt != null && (star ?? 6) <= trip.rating
        ? n.selectedArt
        : n.art;
    final fontWeight = switch (n.weight) {
      'Bold' => FontWeight.w700,
      'Medium' => FontWeight.w500,
      'SemiBold' || 'Semi Bold' => FontWeight.w600,
      _ => FontWeight.w400,
    };
    Widget child;
    if (icons[n.icon] case final icon?) {
      child = Icon(icon, size: n.box.shortestSide, color: n.fill ?? ink);
    } else if (setupStep != null) {
      child = DecoratedBox(
        decoration: BoxDecoration(
          color: Palette.primary50,
          borderRadius: BorderRadius.circular(n.radius),
        ),
        child: Center(
          child: label(
            '단계별로 따라 하기  ›',
            15,
            weight: FontWeight.w700,
            color: Palette.primary700,
            line: 23,
          ),
        ),
      );
    } else if (n.id == '12:168' && trip.photo != null) {
      // Estimate screen: the photo just taken replaces the sample drawing.
      child = ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.memory(trip.photo!, fit: BoxFit.cover),
      );
    } else if (n.id == '12:248') {
      child = TextFormField(
        initialValue: trip.review,
        onChanged: (value) => trip.review = value,
        style: TextStyle(fontSize: n.size, color: ink),
        decoration: InputDecoration(
          isCollapsed: true,
          hintText: n.text,
          border: InputBorder.none,
        ),
      );
    } else if (n.text != null) {
      // Text with its own line breaks keeps them and shrinks to fit instead
      // of wrapping again into a line the box has no room for.
      final wraps =
          n.box.height > (n.line ?? n.size * 1.45) * 1.6 &&
          n.id != '17:42' &&
          !n.text!.contains('\n');
      child = Text(
        keepAll(text(n)),
        textScaler: TextScaler.noScaling,
        softWrap: wraps,
        overflow: TextOverflow.visible,
        textAlign: switch (n.align) {
          'CENTER' => TextAlign.center,
          'RIGHT' => TextAlign.right,
          _ => TextAlign.left,
        },
        style: TextStyle(
          fontSize: n.size,
          height: (n.line ?? n.size * 1.45) / n.size,
          fontFamily: 'Noto Sans KR',
          fontWeight: fontWeight,
          fontVariations: [FontVariation('wght', fontWeight.value.toDouble())],
          color: n.fill ?? ink,
        ),
      );
      if (!wraps) {
        child = FittedBox(
          fit: BoxFit.scaleDown,
          alignment: switch (n.align) {
            'CENTER' => Alignment.topCenter,
            'RIGHT' => Alignment.topRight,
            _ => Alignment.topLeft,
          },
          child: child,
        );
      }
    } else {
      child = Stack(
        clipBehavior: Clip.none,
        children: [
          if (art != null)
            Positioned.fill(
              child: Image.asset(
                'assets/art/$art',
                fit: BoxFit.fill,
                excludeFromSemantics: true,
              ),
            ),
          for (final item in n.children)
            Positioned.fromRect(
              rect: boxOf(n, item),
              child: layer(item, star: star, hideDefault: hideDefault),
            ),
          if (selected && choice != 0 && selectionFrame != null)
            for (final card in n.children.where((c) => c.name == n.name))
              Positioned.fromRect(
                rect: card.box,
                child: IgnorePointer(child: layer(selectionFrame!)),
              ),
        ],
      );
      if (n.fill != null || n.border != null || n.gradient != null) {
        child = DecoratedBox(
          decoration: BoxDecoration(
            color: n.fill,
            gradient: n.gradient == null
                ? null
                : LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: n.gradient!,
                  ),
            borderRadius: BorderRadius.circular(n.radius),
          ),
          child: child,
        );
        if (n.border != null) {
          child = DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              border: Border.all(
                color: n.border!,
                width: n.name == '선택 테두리' ? 2 : 1,
              ),
              borderRadius: BorderRadius.circular(n.radius),
            ),
            child: child,
          );
        }
      }
      if (n.clip) {
        child = ClipRRect(
          borderRadius: BorderRadius.circular(n.radius),
          child: child,
        );
      }
    }
    if (n.name == '첫 기록' && (route == 'home' || route == 'aquarium')) {
      child = _SwimmingFish(child: child);
    }
    VoidCallback? action;
    if (n.target != null && !(route == 'aquarium' && n.target == 'aquarium')) {
      action = () => move(n.target!);
    }
    if (choice != null) {
      action = () => setState(() => trip.choices[route] = choice);
    }
    if (setupStep != null) action = () => move('setup-step-$setupStep');
    if (n.id == '17:42') action = menu;
    if (route == 'review' && RegExp(r'^[1-5]점$').hasMatch(n.name)) {
      final rating = star!;
      action = () => setState(() => trip.rating = rating);
    }
    if (action == null) return child;
    return Semantics(
      button: true,
      label: n.name,
      child: InkWell(onTap: action, child: child),
    );
  }

  /// "함께 가요": how many people, including the visitor.
  Widget partyCount() {
    if ((trip.choices['party'] ?? 0) != 1) return const SizedBox.shrink();
    return SoftCard(
      padding: const EdgeInsets.fromLTRB(18, 14, 14, 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                label(
                  '함께 가는 인원',
                  17,
                  weight: FontWeight.w700,
                  color: Palette.title,
                  line: 26,
                ),
                label('나를 포함해 골라 주세요.', 13, color: Palette.sub, line: 20),
              ],
            ),
          ),
          CountStepper(
            value: trip.groupSize,
            unit: '명',
            min: FishingTrip.minGroup,
            max: FishingTrip.maxGroup,
            onChanged: (value) => setState(() => trip.groupSize = value),
          ),
        ],
      ),
    );
  }
}

class _SwimmingFish extends StatefulWidget {
  const _SwimmingFish({required this.child});
  final Widget child;

  @override
  State<_SwimmingFish> createState() => _SwimmingFishState();
}

class _SwimmingFishState extends State<_SwimmingFish>
    with SingleTickerProviderStateMixin {
  late final controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      controller.stop();
      controller.value = 0;
    } else if (!controller.isAnimating) {
      controller.repeat(reverse: true);
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    child: widget.child,
    builder: (_, child) => Transform.translate(
      offset: Offset(-12 * Curves.easeInOut.transform(controller.value), 0),
      child: child,
    ),
  );

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }
}
