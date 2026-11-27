import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'kit.dart';

/// "내 어항" in portrait fullscreen: the home tank's shore on top, then a deep
/// sea where the visitor's catch swims among other fish. Tapping a fish stops
/// it and tells what it is and where it was caught.
class AquariumScreen extends StatefulWidget {
  const AquariumScreen({super.key});

  @override
  State<AquariumScreen> createState() => _AquariumScreenState();
}

/// A fish in the tank: what it is, how it looks and how it swims.
class _Fish {
  const _Fish(
    this.name,
    this.note,
    this.back,
    this.belly,
    this.length,
    this.depth,
    this.speed,
    this.phase, {
    this.stripes = false,
    this.round = false,
    this.caught,
  });
  final String name, note;

  /// Where and when it was caught; null for fish not caught yet.
  final String? caught;
  final Color back, belly;

  /// Body length in points; [depth] is where it swims, 0 (top) to 1 (sand).
  final double length, depth;

  /// Screen widths per second; negative swims to the left. Fish always swim
  /// head first.
  final double speed;
  final double phase;
  final bool stripes, round;
}

/// The visitor's own catch, drawn from its photo.
const _mine = _Fish(
  '감성돔',
  '추정 체장 약 24 cm · 사진으로 추정한 값이에요.',
  Colors.white,
  Colors.white,
  150,
  0.44,
  -0.045,
  0.4,
  caught: '11월 28일 · 해운대 실내 낚시카페에서 잡았어요',
);

/// Fish of the Haeundae coast the visitor has not caught yet.
const _school = [
  _Fish(
    '고등어',
    '가을 방파제에 무리 지어 와요.',
    Color(0xff2f6f8f),
    Color(0xffdfeef2),
    54,
    0.12,
    0.10,
    0.0,
    stripes: true,
  ),
  _Fish(
    '고등어',
    '가을 방파제에 무리 지어 와요.',
    Color(0xff2f6f8f),
    Color(0xffdfeef2),
    46,
    0.17,
    0.10,
    0.12,
    stripes: true,
  ),
  _Fish(
    '전갱이',
    '방파제 가까이 무리로 다녀요. 찌낚시로 만나기 쉬워요.',
    Color(0xffb7a46a),
    Color(0xfff3efdc),
    40,
    0.30,
    -0.13,
    0.5,
  ),
  _Fish(
    '전갱이',
    '방파제 가까이 무리로 다녀요. 찌낚시로 만나기 쉬워요.',
    Color(0xffb7a46a),
    Color(0xfff3efdc),
    36,
    0.34,
    -0.13,
    0.62,
  ),
  _Fish(
    '볼락',
    '해 질 무렵 갯바위와 방파제 근처에 많아요.',
    Color(0xff9a4b3c),
    Color(0xffe9c3a9),
    50,
    0.55,
    0.07,
    0.3,
  ),
  _Fish(
    '복섬',
    '독이 있어 먹으면 안 돼요. 잡히면 맨손으로 만지지 말고 놓아주세요.',
    Color(0xffe0b43c),
    Color(0xfffbeec2),
    34,
    0.66,
    -0.06,
    0.8,
    round: true,
  ),
  _Fish(
    '노래미',
    '바위 근처 바닥 쪽에서 살아요.',
    Color(0xff6b5a45),
    Color(0xffd9cdb5),
    62,
    0.80,
    -0.05,
    0.15,
  ),
];

const _fishes = [..._school, _mine];

class _AquariumScreenState extends State<AquariumScreen>
    with SingleTickerProviderStateMixin {
  late final ticker = createTicker((elapsed) => setState(() => time = elapsed));
  Duration time = Duration.zero;

  /// The fish stopped by a tap, and when it was stopped.
  int? selected;
  double stoppedAt = 0;

  /// Seconds each fish has spent stopped, so it resumes where it stopped.
  final paused = List.filled(_fishes.length, 0.0);

  double get now => time.inMicroseconds / 1e6;

  /// Swimming time of fish [i].
  double clockOf(int i) => (i == selected ? stoppedAt : now) - paused[i];

  void select(int? i) => setState(() {
    if (selected case final last?) paused[last] += now - stoppedAt;
    selected = i == selected ? null : i;
    stoppedAt = now;
  });

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.disableAnimationsOf(context);
    if (still && ticker.isActive) ticker.stop();
    if (!still && !ticker.isActive) ticker.start();
  }

  @override
  void dispose() {
    ticker.dispose();
    SystemChrome.setPreferredOrientations([]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xff134a73),
    body: LayoutBuilder(
      builder: (context, size) {
        final width = size.maxWidth, height = size.maxHeight;
        // The shore band keeps the home tank's 350-point proportions.
        final s = width / 350;
        final inset = MediaQuery.paddingOf(context).top;
        final waterTop = inset + 82 * s;
        final sandTop = height - 70;
        final sea = sandTop - waterTop;
        return Stack(
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: waterTop + 1,
              child: const ColoredBox(color: Color(0xffe7fafb)),
            ),
            Positioned.fill(
              top: waterTop,
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xffc9ecef),
                      Color(0xff9fd6dc),
                      Color(0xff4ea3bd),
                      Color(0xff1f6f98),
                      Color(0xff134a73),
                    ],
                    stops: [0, 0.18, 0.45, 0.75, 1],
                  ),
                ),
              ),
            ),
            // Tapping open water lets a stopped fish swim on.
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => select(null),
                child: CustomPaint(
                  painter: _SeaPainter(now, waterTop, sandTop),
                ),
              ),
            ),
            for (final (i, fish) in _fishes.indexed)
              _swimmer(i, fish, width, waterTop + 24 + fish.depth * (sea - 60)),
            // Shore, dock and the fishing otter from the home tank.
            for (final (art, x, y, w, h) in const [
              ('20-하늘과-물가.png', 0.0, 0.0, 350.0, 82.0),
              ('21-낚시-자리.png', 0.0, 56.0, 96.0, 26.0),
              ('23-낚싯줄.png', 0.0, 0.0, 145.0, 86.0),
              ('24-찌-물결.png', 96.0, 70.0, 34.44, 9.84),
              ('25-찌.png', 109.0, 58.0, 16.0, 22.0),
              ('26-로고-원화.png', 24.0, -7.0, 86.4, 86.4),
            ])
              Positioned(
                left: x * s,
                top: inset + y * s,
                width: w * s,
                height: h * s,
                child: IgnorePointer(
                  child: Image.asset(
                    'assets/art/$art',
                    fit: BoxFit.fill,
                    excludeFromSemantics: true,
                  ),
                ),
              ),
            Positioned(
              left: 20,
              right: 20,
              bottom: 22,
              child: label(
                selected == null ? '물고기를 누르면 멈춰서 알려 줘요' : '빈 곳을 누르면 다시 헤엄쳐요',
                TypeScale.caption,
                weight: FontWeight.w500,
                color: const Color(0xff4e5866),
                align: TextAlign.center,
              ),
            ),
            if (selected case final i?)
              Positioned(
                left: 16,
                right: 16,
                bottom: 64,
                child: _card(_fishes[i]),
              ),
            Positioned(
              top: inset + 16,
              right: 16,
              child: Semantics(
                button: true,
                label: '전체 화면 닫기',
                child: Material(
                  color: Colors.white,
                  shape: const CircleBorder(),
                  elevation: 2,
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
        );
      },
    ),
  );

  /// What the stopped fish is and where it was caught.
  Widget _card(_Fish fish) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
    elevation: 3,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 8, 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    label(
                      fish.name,
                      TypeScale.title2,
                      weight: FontWeight.w700,
                      color: Palette.title,
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: fish.caught == null
                            ? const Color(0xffedf0f4)
                            : Palette.primary100,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: label(
                        fish.caught == null ? '아직 못 잡았어요' : '내가 잡은 물고기',
                        TypeScale.badge,
                        weight: FontWeight.w700,
                        color: fish.caught == null
                            ? const Color(0xff4e5866)
                            : Palette.primary700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                label(
                  fish.caught ?? '해운대 바다에 사는 물고기예요',
                  TypeScale.body2,
                  weight: FontWeight.w500,
                  color: Palette.ink,
                ),
                label(fish.note, TypeScale.body2, color: Palette.sub),
              ],
            ),
          ),
          IconButton(
            tooltip: '닫기',
            onPressed: () => select(null),
            icon: const Icon(Icons.close, color: Palette.sub),
          ),
        ],
      ),
    ),
  );

  /// Places fish [i] crossing the screen head first and coming back around.
  Widget _swimmer(int i, _Fish fish, double width, double top) {
    final t = clockOf(i);
    final span = width + fish.length * 2;
    final travelled = (fish.phase + t * fish.speed.abs() * width / span) % 1;
    final towardsRight = fish.speed > 0;
    final progress = towardsRight ? travelled : 1 - travelled;
    final x = progress * span - fish.length;
    final bob = math.sin(t * 2 + fish.phase * 10) * 4;
    final mine = identical(fish, _mine);
    // The photo faces left and the drawn fish face right; mirror as needed.
    final mirror = mine ? towardsRight : !towardsRight;
    final body = mine
        ? Image.asset(
            'assets/art/22-투명-사진.png',
            width: fish.length,
            excludeFromSemantics: true,
          )
        : CustomPaint(
            size: Size(fish.length, fish.length * 0.5),
            painter: _FishPainter(fish),
          );
    return Positioned(
      left: x - 12,
      top: top + bob - 12,
      child: Semantics(
        button: true,
        label: fish.name,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => select(i),
          // Padding keeps small fish easy to tap.
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                boxShadow: [
                  if (i == selected)
                    BoxShadow(
                      color: Colors.white.withValues(alpha: 0.7),
                      blurRadius: 18,
                      spreadRadius: 2,
                    ),
                ],
              ),
              child: Transform.flip(flipX: mirror, child: body),
            ),
          ),
        ),
      ),
    );
  }
}

/// Light rays, rising bubbles, the sand bottom and swaying seaweed.
class _SeaPainter extends CustomPainter {
  _SeaPainter(this.t, this.waterTop, this.sandTop);
  final double t, waterTop, sandTop;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final ray = Paint()..color = Colors.white.withValues(alpha: 0.10);
    for (final (x, spread) in [(0.15, 0.10), (0.45, 0.14), (0.78, 0.09)]) {
      canvas.drawPath(
        Path()
          ..moveTo(w * x, waterTop)
          ..lineTo(w * (x + 0.05), waterTop)
          ..lineTo(w * (x + spread + 0.12), sandTop * 0.85)
          ..lineTo(w * (x + spread), sandTop * 0.85)
          ..close(),
        ray,
      );
    }
    final bubble = Paint()
      ..color = Colors.white.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (var i = 0; i < 9; i++) {
      final rise = ((t * 0.12 + i * 0.137) % 1);
      final y = sandTop - rise * (sandTop - waterTop);
      final x = w * (0.08 + (i * 0.29) % 0.85) + math.sin(t * 2 + i) * 6;
      canvas.drawCircle(Offset(x, y), 2.5 + (i % 3), bubble);
    }
    final weed = Paint()
      ..color = const Color(0xff4f9d86)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 5;
    for (final (x, tall) in [
      (0.06, 110.0),
      (0.12, 80.0),
      (0.88, 130.0),
      (0.94, 90.0),
      (0.5, 70.0),
    ]) {
      final base = Offset(w * x, sandTop + 12);
      final sway = math.sin(t * 1.4 + x * 20) * 10;
      canvas.drawPath(
        Path()
          ..moveTo(base.dx, base.dy)
          ..quadraticBezierTo(
            base.dx - 14 + sway / 2,
            base.dy - tall / 2,
            base.dx + sway,
            base.dy - tall,
          ),
        weed,
      );
    }
    canvas.drawPath(
      Path()
        ..moveTo(0, sandTop + 10)
        ..quadraticBezierTo(w * 0.25, sandTop - 8, w * 0.5, sandTop + 4)
        ..quadraticBezierTo(w * 0.78, sandTop + 14, w, sandTop - 2)
        ..lineTo(w, size.height)
        ..lineTo(0, size.height)
        ..close(),
      Paint()..color = const Color(0xffe9e3c8),
    );
  }

  @override
  bool shouldRepaint(_SeaPainter old) => old.t != t;
}

/// A simple fish facing right.
class _FishPainter extends CustomPainter {
  const _FishPainter(this.fish);
  final _Fish fish;

  @override
  void paint(Canvas canvas, Size size) {
    final l = size.width, h = fish.round ? size.height * 1.3 : size.height;
    final cy = size.height / 2;
    final body = Path()
      ..moveTo(l, cy)
      ..quadraticBezierTo(l * 0.7, cy - h * 0.55, l * 0.25, cy)
      ..quadraticBezierTo(l * 0.7, cy + h * 0.55, l, cy)
      ..close();
    final tail = Path()
      ..moveTo(l * 0.28, cy)
      ..lineTo(0, cy - h * 0.38)
      ..lineTo(l * 0.08, cy)
      ..lineTo(0, cy + h * 0.38)
      ..close();
    canvas.drawPath(tail, Paint()..color = fish.back);
    canvas.drawPath(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [fish.back, fish.belly],
          stops: const [0.45, 0.7],
        ).createShader(Rect.fromLTWH(0, cy - h / 2, l, h)),
    );
    if (fish.stripes) {
      final stripe = Paint()
        ..color = const Color(0xff1d4a63)
        ..strokeWidth = 1.5;
      for (var i = 0; i < 4; i++) {
        final x = l * (0.45 + i * 0.1);
        canvas.drawLine(
          Offset(x, cy - h * 0.32),
          Offset(x - 3, cy - h * 0.12),
          stripe,
        );
      }
    }
    canvas.drawCircle(
      Offset(l * 0.84, cy - h * 0.08),
      math.max(1.6, l * 0.035),
      Paint()..color = const Color(0xff16222e),
    );
  }

  @override
  bool shouldRepaint(_FishPainter old) => old.fish != fish;
}
