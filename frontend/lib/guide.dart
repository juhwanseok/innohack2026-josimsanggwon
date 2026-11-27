import 'package:flutter/material.dart';

import 'guide_info.dart';
import 'home_button.dart';
import 'kit.dart';
import 'trip.dart';

/// 채비 가이드: 완성된 화면 그림(assets/guide)을 한 장씩 보여 주고,
/// 그림 위의 카드·버튼 자리에 투명한 눌림 영역을 얹어 이동한다.
///
/// 길: setup(장소) → guide-sea / guide-fresh(낚시 방법) → guide-<방법> 4단계
///     → guide-hub(채비 연결·릴대 조립·매듭 묶기 더 보기)

class GuideMethod {
  const GuideMethod(this.id, this.name);
  final String id, name;
}

/// 선택 화면에서 위에서부터 차례로 놓인 낚시 방법 (그림과 같은 순서).
const seaMethods = [
  GuideMethod('sea_wontu', '원투낚시'),
  GuideMethod('sea_relzzi', '릴찌낚시'),
  GuideMethod('sea_minjang', '민장대낚시'),
  GuideMethod('sea_lure', '루어낚시'),
  GuideMethod('sea_boat', '선상 외줄낚시'),
];
const freshMethods = [
  GuideMethod('fresh_bunga', '붕어대낚시'),
  GuideMethod('fresh_reelcast', '릴 던질낚시'),
  GuideMethod('fresh_gyeonji', '견지낚시'),
  GuideMethod('fresh_lure', '민물 루어낚시'),
  GuideMethod('fresh_fly', '플라이낚시'),
];

/// 단계 그림이 몇 장인가: 채비 연결 7, 릴대 조립 4, 낚시 방법별 4.
int guidePages(String id) => id == 'rig' ? 7 : 4;

/// 가이드 화면의 route 이름들 (`/guide-...`).
bool isGuideRoute(String route) => route == 'setup' || route.startsWith('guide-');

Widget guideScreenFor(String route, FishingTrip trip) {
  final id = route == 'setup' ? 'place' : route.substring('guide-'.length);
  return switch (id) {
    'place' => _SelectScreen(id: 'place', trip: trip),
    'sea' || 'fresh' => _SelectScreen(id: id, trip: trip),
    'hub' => const _HubScreen(),
    _ => _SeriesScreen(id: id),
  };
}

/// 그림 위에 얹는 눌림 영역. 값은 그림 크기에 대한 비율(0~1).
class _Hot {
  const _Hot(this.label, this.x0, this.y0, this.x1, this.y1, this.onTap);
  final String label;
  final double x0, y0, x1, y1;
  final VoidCallback onTap;
}

/// 그림 한 장을 화면 가운데에 맞춰 그리고, 그림의 위·아래 가장자리 색으로 배경을 채운다.
class _ImageFrame extends StatelessWidget {
  const _ImageFrame({required this.name, this.hotspots = const []});
  final String name;
  final List<_Hot> hotspots;

  @override
  Widget build(BuildContext context) {
    final info = guideInfo[name]!;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(info.$2), Color(info.$3)],
        ),
      ),
      child: Center(
        child: AspectRatio(
          aspectRatio: info.$1,
          child: LayoutBuilder(
            builder: (context, box) => Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  'assets/guide/$name.jpg',
                  fit: BoxFit.fill,
                  semanticLabel: name,
                  gaplessPlayback: true,
                ),
                for (final h in hotspots)
                  Positioned(
                    left: h.x0 * box.maxWidth,
                    top: h.y0 * box.maxHeight,
                    width: (h.x1 - h.x0) * box.maxWidth,
                    height: (h.y1 - h.y0) * box.maxHeight,
                    child: Semantics(
                      button: true,
                      label: h.label,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: h.onTap,
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 그림 화면 공통 틀: 왼쪽 위 홈 버튼, 오른쪽 위 뒤로 버튼.
class _GuideScaffold extends StatelessWidget {
  const _GuideScaffold({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Palette.page,
    body: Stack(
      fit: StackFit.expand,
      children: [
        child,
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const HomeButton(),
                const Spacer(),
                Semantics(
                  button: true,
                  label: '뒤로',
                  child: Tooltip(
                    message: '뒤로',
                    child: Material(
                      color: const Color(0xffe8f1fc),
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () {
                          final nav = Navigator.of(context);
                          if (nav.canPop()) {
                            nav.pop();
                          } else {
                            nav.pushReplacementNamed('/');
                          }
                        },
                        child: const SizedBox.square(
                          dimension: 40,
                          child: Icon(
                            Icons.arrow_back_rounded,
                            size: 22,
                            color: Color(0xff1f6fd0),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

/// 장소 선택 · 낚시 방법 선택 화면.
class _SelectScreen extends StatelessWidget {
  const _SelectScreen({required this.id, required this.trip});
  final String id;
  final FishingTrip trip;

  /// 카드가 놓인 세로 구간 (그림 높이에 대한 비율).
  static const _placeRows = [(0.33, 0.53), (0.54, 0.74)];
  static const _methodRows = [
    (0.241, 0.344),
    (0.359, 0.461),
    (0.476, 0.578),
    (0.586, 0.688),
    (0.703, 0.805),
  ];

  /// 빌리는 세트에 맞춰 먼저 권하는 곳: 민물용 세트만 빌렸다면 민물, 아니면 바다.
  bool get freshFirst =>
      trip.cart.containsKey('민물용 세트') && !trip.cart.containsKey('바다용 세트');

  @override
  Widget build(BuildContext context) {
    void go(String route) => Navigator.of(context).pushNamed('/$route');
    final hots = <_Hot>[];
    if (id == 'place') {
      hots
        ..add(_Hot('민물낚시', .06, _placeRows[0].$1, .94, _placeRows[0].$2,
            () => go('guide-fresh')))
        ..add(_Hot('바다낚시', .06, _placeRows[1].$1, .94, _placeRows[1].$2,
            () => go('guide-sea')))
        ..add(_Hot('선택하고 다음으로', .43, .855, .95, .93,
            () => go(freshFirst ? 'guide-fresh' : 'guide-sea')));
    } else {
      final methods = id == 'sea' ? seaMethods : freshMethods;
      for (var i = 0; i < methods.length; i++) {
        hots.add(_Hot(methods[i].name, .07, _methodRows[i].$1, .93,
            _methodRows[i].$2, () => go('guide-${methods[i].id}')));
      }
      hots.add(_Hot('선택하고 다음으로', .42, .87, .95, .945,
          () => go('guide-${methods.first.id}')));
    }
    return _GuideScaffold(child: _ImageFrame(name: id, hotspots: hots));
  }
}

/// 단계별 그림 (낚시 방법 4단계, 채비 연결 7단계, 릴대 조립 4단계).
class _SeriesScreen extends StatefulWidget {
  const _SeriesScreen({required this.id});
  final String id;

  @override
  State<_SeriesScreen> createState() => _SeriesScreenState();
}

class _SeriesScreenState extends State<_SeriesScreen> {
  final controller = PageController();
  int page = 0;

  int get count => guidePages(widget.id);

  void next() {
    if (page >= count - 1) {
      Navigator.of(context).pushNamed('/guide-hub');
    } else {
      controller.nextPage(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _GuideScaffold(
    child: PageView.builder(
      controller: controller,
      itemCount: count,
      onPageChanged: (i) => setState(() => page = i),
      itemBuilder: (context, i) => _ImageFrame(
        name: '${widget.id}_${i + 1}',
        hotspots: [
          _Hot(
            i == count - 1 ? '마치기' : '다음 단계',
            .38,
            .85,
            .96,
            .95,
            next,
          ),
        ],
      ),
    ),
  );
}

/// 낚시 방법 가이드를 마친 뒤: 더 필요한 가이드로 가거나 홈으로 돌아간다.
class _HubScreen extends StatelessWidget {
  const _HubScreen();

  @override
  Widget build(BuildContext context) {
    void go(String route) => Navigator.of(context).pushNamed('/$route');
    return Scaffold(
      backgroundColor: Palette.page,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const HomeButton(),
                  const Spacer(),
                  IconButton(
                    tooltip: '뒤로',
                    icon: const Icon(Icons.arrow_back_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                '조립을 마쳤어요!',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: Palette.title,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                '더 필요한 가이드가 있으면 골라 보세요.',
                style: TextStyle(fontSize: 15, color: Palette.sub),
              ),
              const SizedBox(height: 24),
              _HubCard('채비 부품 연결하기', '찌·봉돌·도래·바늘 7단계', () => go('guide-rig')),
              _HubCard('릴대 조립하기', '낚싯대에 릴 달기 4단계', () => go('guide-reel')),
              _HubCard('매듭 묶기', '바늘에 줄 묶는 법 7단계', () => go('knot-guide')),
              _HubCard('다른 낚시 방법 보기', '장소부터 다시 고르기', () {
                Navigator.of(context).pushNamedAndRemoveUntil(
                  '/setup',
                  (route) => route.isFirst,
                );
              }),
              const Spacer(),
              AppButton('채비 세팅 마치고 홈으로', onTap: () => HomeButton.goHome(context)),
            ],
          ),
        ),
      ),
    );
  }
}

class _HubCard extends StatelessWidget {
  const _HubCard(this.title, this.subtitle, this.onTap);
  final String title, subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Palette.cardBorder),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: Palette.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(fontSize: 14, color: Palette.sub),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Palette.primary),
            ],
          ),
        ),
      ),
    ),
  );
}
