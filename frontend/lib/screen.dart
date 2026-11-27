import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'aquarium.dart';
import 'data_api.dart';
import 'demo_place.dart';
import 'design.dart';
import 'fish_api.dart';
import 'osm_map.dart';

class FishingTrip {
  FishingTrip(
    this.aquarium, [
    this.place = DemoPlace.fallback,
    CatalogCache? data,
  ]) : data = data ?? CatalogCache();

  /// 서버에서 가져온 가게·낚시터·예상 비용.
  final CatalogCache data;

  /// 시연 장소 (영도 동삼어촌체험휴양마을).
  final DemoPlace place;

  /// 마지막으로 보여 준 지도 — 전체 화면 지도가 같은 내용을 크게 보여 준다.
  MapSpec? lastMap;

  /// 폰에 저장되는 나의 어항.
  final AquariumStore aquarium;
  List<AquariumRecord> get records => aquarium.records;

  /// 지금 판별 결과를 어항에 이미 담았는지 (두 번 담기지 않게).
  bool saved = false;

  final choices = <String, int>{};
  final completed = <int>{};
  int rating = 0;
  String review = '';
  String equipment = '입문자 세트';

  /// The last photo taken with the camera button, shown on the result screen.
  Uint8List? photo;

  /// 백엔드가 판별한 결과 (어종·위험도·주의사항·누끼).
  FishResult? fish;
}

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
  static const ink = Color(0xff172a40);
  static const detailNames = {
    'starter-set': '입문자 세트',
    'float-set': '찌낚시 세트',
    'rod': '낚싯대 단품',
    'reel': '스피닝 릴',
    'life-jacket': '구명조끼',
    'net': '뜰채',
  };
  static const success = Color(0xff1a6e3e);

  /// Screens that describe the one reservation (HN-1128), so they follow the
  /// chosen party size and equipment instead of the Figma sample values.
  static const bookingRoutes = {
    'reservation',
    'return-guide',
    'review',
    'review-complete',
    'shop',
    'approve',
    'pickup',
    'check-return',
    'return-complete',
  };
  static const stock = 3;

  /// 실제로는 예약·승인·반납이 이루어지지 않는 시연용 화면들 (예약 흐름 전체).
  static const demoRoutes = {...bookingRoutes, 'equipment'};

  /// "시연 화면" 표시: 서비스의 핵심(가게 위치 확인 → 대여 → 낚시터 → 채비 → 어항)이 아니라
  /// 예약 흐름을 보여 주는 화면이라는 것을 알린다.
  Widget demoBanner() => Container(
    width: 390,
    height: 26,
    color: const Color(0xfffff3d6),
    alignment: Alignment.center,
    child: const Text(
      '시연 화면  ·  실제 예약은 이루어지지 않아요',
      style: TextStyle(
        fontFamily: 'Noto Sans KR',
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: Color(0xff8a5a00),
      ),
    ),
  );

  FishingTrip get trip => widget.trip;
  String get route => widget.route;
  int get party => (trip.choices['party'] ?? 0) == 0 ? 1 : 2;
  String get unit => trip.equipment.endsWith('세트') ? '세트' : '개';

  /// The first card's selection frame, reused so every selected card looks
  /// the same as the one Figma draws for card 0.
  DesignLayer? selectionFrame;

  static const icons = {'camera': Icons.photo_camera_outlined};

  @override
  void initState() {
    super.initState();
    loadScreenData();
  }

  /// 이 화면에 필요한 가게·낚시터·예상 비용을 서버에서 받아 온다 (받으면 화면을 다시 그린다).
  Future<void> loadScreenData() async {
    final data = trip.data;
    final shopId = data.selectedShopId;
    if (shopId == null) return;
    const needsShop = {
      'rental-map', 'spots', 'catalog', 'starter-set', 'float-set', 'rod',
      'reel', 'life-jacket', 'net',
    };
    if (!needsShop.contains(route)) return;
    await data.loadDetail(shopId);
    if (route == 'spots') {
      final spots = data.detail?.spots ?? const <SpotInfo>[];
      data.selectedSpotId ??= spots.isEmpty ? null : spots.first.id;
      if (mounted) setState(() {});
      await loadSpotData();
    } else if (mounted) {
      setState(() {});
    }
  }

  Future<void> loadSpotData() async {
    final data = trip.data;
    final shopId = data.selectedShopId, spotId = data.selectedSpotId;
    if (shopId == null || spotId == null) return;
    await data.loadSpot(spotId);
    await data.loadEstimate(shopId, spotId);
    if (mounted) setState(() {});
  }

  /// 지도에서 핀을 눌렀을 때: 대여점 지도에서는 가게를, 장소 추천에서는 낚시터를 고른다.
  void onPinTap(String id) {
    final data = trip.data;
    if (route == 'rental-map') {
      setState(() => data.selectShop(id));
      data.loadDetail(id).then((_) {
        if (mounted) setState(() {});
      });
    } else if (route == 'spots') {
      setState(() => data.selectedSpotId = id);
      loadSpotData();
    }
  }

  void move(String target) {
    final nav = Navigator.of(context);
    if (target == 'capture') {
      capture();
      return;
    }
    if (target == 'back') {
      if (nav.canPop()) {
        nav.pop();
      } else {
        nav.pushReplacementNamed('/');
      }
      return;
    }
    if (target == 'photo-map' &&
        route == 'estimate' &&
        trip.fish != null &&
        !trip.saved) {
      saveToAquarium();
      return;
    }
    if (target == 'review-complete' && trip.rating == 0) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('별점을 선택해 주세요.')));
      return;
    }
    if (target == 'reservation') {
      trip.equipment =
          detailNames[route] ??
          ((trip.choices['equipment'] ?? 0) == 0 ? '입문자 세트' : '낚싯대 단품');
    }
    if (target == 'home') {
      nav.pushNamedAndRemoveUntil('/', (_) => false);
    } else {
      nav.pushNamed('/$target');
    }
  }

  /// Opens the device camera, sends the photo to the backend for
  /// identification, then shows the result on the estimate screen.
  Future<void> capture() async {
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    final Uint8List photo;
    try {
      final shot = await ImagePicker().pickImage(
        source: ImageSource.camera,
        maxWidth: 1600,
      );
      if (shot == null) return;
      photo = await shot.readAsBytes();
    } on PlatformException {
      messenger.showSnackBar(
        const SnackBar(content: Text('카메라를 열 수 없어요. 카메라 권한을 확인해 주세요.')),
      );
      return;
    }
    if (!mounted) return;
    showLoading('물고기를 살펴보는 중이에요…');
    try {
      final fish = await identifyFish(photo);
      trip
        ..photo = photo
        ..fish = fish
        ..saved = false;
      nav.pop();
      if (mounted) move('estimate');
    } on FishApiException catch (e) {
      nav.pop();
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  void showLoading(String message) => showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => PopScope(
      canPop: false,
      child: AlertDialog(
        content: Row(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(width: 20),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    ),
  );

  /// 판별 결과를 나의 어항에 담는다: 현재 위치(GPS)와 가장 가까운 낚시터를 함께 기록한다.
  Future<void> saveToAquarium() async {
    final fish = trip.fish!;
    final nav = Navigator.of(context);
    showLoading('내 어항에 담는 중이에요…');
    final position = await currentPosition();
    final spot = position == null
        ? null
        : await nearestSpot(position.lat, position.lng);
    final cutout = fish.cutout == null ? null : await shrinkPng(fish.cutout!);
    final now = DateTime.now();
    await trip.aquarium.add(
      AquariumRecord(
        id: now.microsecondsSinceEpoch.toString(),
        nameKo: fish.identified ? fish.title : '확인되지 않은 어종',
        classId: fish.classId,
        danger: fish.danger,
        caughtAt: now,
        cutoutPng: cutout,
        lat: position?.lat,
        lng: position?.lng,
        spotId: spot?.id,
        spotName: spot?.name,
      ),
    );
    trip.saved = true;
    nav.pop();
    if (mounted) move('photo-map');
  }

  /// 홈의 "내 어항 N마리"와 사진 지도의 기록 카드를 저장된 기록으로 채운다.
  String? aquariumLabel(DesignLayer n) {
    final records = trip.records;
    if (route == 'home' && n.id == '17:74') return '${records.length}마리';
    if (route != 'photo-map') return null;
    final latest = records.isEmpty ? null : records.first;
    return switch (n.id) {
      '12:206' =>
        latest == null
            ? '아직 남긴 기록이 없어요'
            : '${latest.when}  ·  ${records.length}개 기록',
      '12:217' =>
        latest == null ? '첫 기록을 남겨 보세요' : (latest.spotName ?? '낚시터를 찾지 못했어요'),
      '12:218' =>
        latest == null
            ? '물고기를 찍으면 여기에 쌓여요'
            : '${latest.nameKo}  ·  ${latest.dangerLabel}',
      '12:219' =>
        latest == null
            ? ''
            : latest.lat == null
            ? '위치 권한이 없어 위치는 저장하지 못했어요'
            : '위도 ${latest.lat!.toStringAsFixed(4)}  ·  경도 ${latest.lng!.toStringAsFixed(4)}',
      _ => null,
    };
  }

  /// 어항 수조에서 헤엄치는 물고기 자리 (수조 350x202 안, 낚싯줄 오른쪽).
  static const fishSlots = [
    Offset(178, 76),
    Offset(244, 104),
    Offset(160, 124),
    Offset(238, 58),
    Offset(200, 146),
  ];

  List<Widget> aquariumFish() => [
    for (var i = 0; i < math.min(fishSlots.length, trip.records.length); i++)
      if (trip.records[i].cutoutPng != null)
        Positioned(
          left: fishSlots[i].dx,
          top: fishSlots[i].dy,
          width: 92,
          height: 52,
          child: _SwimmingFish(
            child: Image.memory(trip.records[i].cutoutPng!, fit: BoxFit.contain),
          ),
        ),
  ];

  /// Estimate screen: the sample texts (감성돔 추정 · 약 24 cm) are replaced
  /// with what the backend actually identified.
  String? fishLabel(DesignLayer n) {
    final fish = trip.fish;
    if (route != 'estimate' || fish == null) return null;
    final percent = '확신 ${(fish.confidence * 100).round()}%';
    return switch (n.id) {
      '12:165' => '사진으로 어종을 판별했어요.',
      '12:167' => fish.title,
      '12:195' => fish.identified
          ? '${fish.dangerLabel}  ·  $percent'
          : '비슷한 후보  ·  ${fish.candidateText}',
      '12:197' => fish.noticeTitle,
      '12:198' => fish.notice,
      '12:199' => 'AI 판별 결과라 실제와 다를 수 있어요',
      'I12:200;12:9' => trip.saved ? '사진 지도 보기' : '내 어항에 담기',
      _ => null,
    };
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
    backgroundColor: const Color(0xffeef3f6),
    body: FutureBuilder<DesignLayer>(
      future: widget.catalog.load(route),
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
                              // (아래 demoBanner는 상태바 바로 다음에 끼워 넣는다)
                            ]..insert(
                              demoRoutes.contains(route) &&
                                      !hasDeviceStatusBar &&
                                      screen.children.isNotEmpty &&
                                      screen.children.first.name == '시스템 상태바'
                                  ? 1
                                  : 0,
                              demoRoutes.contains(route)
                                  ? demoBanner()
                                  : const SizedBox.shrink(),
                            ),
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
    return SizedBox(
      width: section.box.width,
      height: section.box.height,
      child: layer(section),
    );
  }

  static DesignLayer? findLayer(DesignLayer n, String name) {
    if (n.name == name) return n;
    for (final child in n.children) {
      final found = findLayer(child, name);
      if (found != null) return found;
    }
    return null;
  }

  String label(DesignLayer n, bool checked) {
    if (fishLabel(n) case final text?) return text;
    if (aquariumLabel(n) case final text?) return text;
    if (dataLabel(n) case final text?) return text;
    if (n.text == '0/5 완료') return '${trip.completed.length}/5 완료';
    if (n.text == '마친 단계에 체크하세요' && trip.completed.length == 5) {
      return '촬영 안내 보기 ›';
    }
    if (n.text?.contains('완료 체크') == true && checked) return '✓   완료';
    if ((n.id == '12:245' || n.id == '12:260') && trip.rating > 0) {
      return '${trip.rating}점';
    }
    if (n.id == '12:263') {
      return trip.review.trim().isEmpty ? '남긴 한 줄 후기가 없어요.' : trip.review;
    }
    return place(booking(n.text ?? ''));
  }

  /// Figma 샘플의 해운대 문구를 시연 장소(영도 동삼)로 바꾼다.
  String place(String text) => text
      .replaceAll('미포 앞 대여점', shopName)
      .replaceAll('해운대 실내 낚시카페', trip.place.spotShort)
      .replaceAll('해운대 미포', '영도 동삼')
      .replaceAll('해운대구', trip.place.district)
      .replaceAll('시연용 가격', '가게 안내 기준')
      .replaceAll('1일 대여료 · 예시', '대여료 · 가게 안내 기준');

  /// 지금 고른 가게 이름 (서버에서 못 받았으면 시연 장소).
  String get shopName => trip.data.selectedShop?.shortName ?? trip.place.shortName;

  /// 서버 데이터로 채우는 글자. 해당 없으면 null.
  String? dataLabel(DesignLayer n) {
    final data = trip.data;
    final shop = data.selectedShop;
    final detail = data.detail;
    if (route == 'home' && n.id == 'I35:946;17:50') {
      return data.shops.isEmpty ? null : '근처 가게 ${data.shops.length}곳';
    }
    switch (route) {
      case 'rental-map':
        if (shop == null) return null;
        final rents = detail?.priceFor('낚싯대 단품') ?? '가게에 문의';
        return switch (n.id) {
          '12:61' => shop.shortName,
          '12:62' =>
            shop.featured
                ? '낚싯대 $rents  ·  구명조끼 ${detail?.priceFor('구명조끼') ?? '문의'}'
                : '대여 여부는 가게에 확인해 주세요',
          '12:63' =>
            shop.reviewCount > 0
                ? '${shop.address}  ·  후기 ${shop.reviewCount}개'
                : shop.address,
          _ => null,
        };
      case 'spots':
        final spot = data.selectedSpot;
        if (spot == null) return null;
        final e = data.estimate;
        return switch (n.id) {
          '12:115' => spot.name,
          '12:116' =>
            '${spot.waterKo}  ·  ${spot.fee}'
                '${spot.distanceKm == null ? '' : '  ·  가게에서 ${spot.distanceKm}km'}',
          '12:117' =>
            e != null
                ? (shop?.featured == true
                      ? '오늘 예상 비용 ${won(e.total)}  ·  장비는 빌리면 돼요'
                      : '오늘 예상 비용 약 ${won(e.total)}  ·  대여료는 참고값')
                : (spot.mainFish ?? '주요 어종 정보 없음'),
          _ => null,
        };
      default:
        break;
    }
    // 장비 목록·상세의 가격: 가게가 알려 준 것(낚싯대, 구명조끼)만 보여 주고 나머지는 문의.
    if (detail != null && RegExp(r'^[\d,]+원$').hasMatch(n.text ?? '')) {
      final item = detailNames[route] ?? catalogItem(n.id);
      if (item != null) return detail.priceFor(item, short: route == 'catalog');
    }
    return null;
  }

  /// 장비 목록 화면에서 가격 글자가 어느 장비 카드에 있는지.
  static const catalogCards = {
    'I35:1070': '입문자 세트',
    'I35:1083': '찌낚시 세트',
    'I35:1096': '낚싯대 단품',
    'I35:1109': '스피닝 릴',
    'I35:1122': '구명조끼',
    'I35:1135': '뜰채',
  };

  String? catalogItem(String id) {
    for (final e in catalogCards.entries) {
      if (id.startsWith(e.key)) return e.value;
    }
    return null;
  }

  /// 이 화면의 지도에 보여 줄 내용. 전체 화면 지도는 직전에 본 지도를 크게 보여 준다.
  MapSpec mapSpec() {
    final demo = LatLng(trip.place.lat, trip.place.lng);
    final MapSpec spec;
    switch (route) {
      case 'photo-map':
        final located = trip.records.where((r) => r.lat != null).toList();
        spec = MapSpec(
          located.isEmpty ? demo : LatLng(located.first.lat!, located.first.lng!),
          [
            // 오래된 기록부터 그려서 가장 최근 기록의 핀이 맨 위에 보이게 한다.
            for (final r in located.take(8).toList().reversed)
              MapPin(LatLng(r.lat!, r.lng!), r.nameKo),
          ],
        );
      case 'spots':
        final shop = trip.data.selectedShop;
        final spots = trip.data.detail?.spots ?? const <SpotInfo>[];
        final located = spots.where((s) => s.lat != null).toList();
        if (shop == null || located.isEmpty) {
          spec = MapSpec(demo, [MapPin(demo, trip.place.spotShort)]);
        } else {
          final shopPoint = LatLng(shop.lat, shop.lng);
          final selected = trip.data.selectedSpotId;
          // 가게와 추천 낚시터가 모두 보이도록 가운데와 확대 단계를 정한다.
          final points = [shopPoint, for (final s in located) LatLng(s.lat!, s.lng!)];
          final center = LatLng(
            points.map((p) => p.latitude).reduce((a, b) => a + b) / points.length,
            points.map((p) => p.longitude).reduce((a, b) => a + b) / points.length,
          );
          final far = points
              .map((p) => const Distance().as(LengthUnit.Kilometer, center, p))
              .reduce(math.max);
          spec = MapSpec(
            center,
            [
              MapPin(shopPoint, shop.shortName, kind: PinKind.shop),
              for (final s in located)
                MapPin(
                  LatLng(s.lat!, s.lng!),
                  s.name,
                  id: s.id,
                  kind: s.id == selected ? PinKind.selected : PinKind.other,
                ),
            ],
            zoom: far < 0.6 ? 15 : far < 1.5 ? 14 : far < 3 ? 13 : far < 6 ? 12 : far < 12 ? 11 : 10,
          );
        }
      case 'rental-map':
        final shops = trip.data.shops;
        if (shops.isEmpty) {
          spec = MapSpec(demo, [MapPin(demo, trip.place.shortName)]);
        } else {
          final selected = trip.data.selectedShopId;
          const dist = Distance();
          spec = MapSpec(
            demo,
            [
              for (final s in shops)
                // 시연 장소에서 8km 안의 가게만 지도에 찍는다.
                if (s.id == selected ||
                    dist.as(LengthUnit.Kilometer, demo, LatLng(s.lat, s.lng)) <= 8)
                  MapPin(
                    LatLng(s.lat, s.lng),
                    s.shortName,
                    id: s.id,
                    kind: s.id == selected ? PinKind.selected : PinKind.other,
                  ),
            ],
            zoom: 13,
          );
        }
      case 'map-fullscreen':
        return trip.lastMap ?? MapSpec(demo, [MapPin(demo, trip.place.shortName)]);
      default:
        spec = MapSpec(demo, [MapPin(demo, trip.place.shortName)]);
    }
    trip.lastMap = spec;
    return spec;
  }

  static bool isMapArt(String? art) =>
      art == '31-해운대-미포-실제-지도-핀은-시연-예시.png' ||
      art == '64-해운대-미포-전체-지도.png';

  /// Replaces the Figma sample booking (입문자 세트 × 2) with the user's choices.
  String booking(String text) {
    if (route == 'rental-map' || route == 'equipment') {
      return text.replaceAll(RegExp(r'·   2명$'), '·   $party명');
    }
    if (!bookingRoutes.contains(route)) return text;
    // Figma sample: 2 sets booked out of 3 in stock, 1 left after approval.
    return text
        .replaceAll('입문자 세트', trip.equipment)
        .replaceAll(RegExp(r'× \d'), '× $party')
        .replaceAllMapped(RegExp(r'(대여 가능 )?(\d)세트'), (m) {
          final sample = int.parse(m[2]!);
          final count = switch (sample) {
            2 => party,
            1 when m[1] != null => stock - party,
            _ => sample,
          };
          return '${m[1] ?? ''}$count$unit';
        });
  }

  /// Lets Korean wrap only at spaces, as Figma does, instead of mid-word.
  static String keepAll(String text) {
    bool hangul(int c) => c >= 0xac00 && c <= 0xd7a3;
    final out = StringBuffer();
    for (var i = 0; i < text.length; i++) {
      final c = text.codeUnitAt(i);
      if (i > 0) {
        final p = text.codeUnitAt(i - 1);
        final joined =
            text[i].trim().isNotEmpty && text[i - 1].trim().isNotEmpty;
        if (joined && (hangul(c) || hangul(p))) out.write('⁠');
      }
      out.writeCharCode(c);
    }
    return out.toString();
  }

  Widget layer(
    DesignLayer n, {
    int? star,
    bool checked = false,
    bool hideDefault = false,
  }) {
    final isChoice =
        RegExp(r'^선택 [01]$').hasMatch(n.name) &&
        n.box.top > 0 &&
        n.children.any((child) => child.name == n.name);
    final choice = isChoice ? int.parse(n.name.split(' ').last) : null;
    final selected = choice != null && (trip.choices[route] ?? 0) == choice;
    final checkButton =
        RegExp(r'^체크 [0-4]$').hasMatch(n.name) && n.id.startsWith('11:');
    final step = checkButton ? int.parse(n.name.split(' ').last) : null;
    checked = checked || (step != null && trip.completed.contains(step));
    star = RegExp(r'^[1-5]점$').hasMatch(n.name) ? int.parse(n.name[0]) : star;
    hideDefault = hideDefault || (isChoice && (trip.choices[route] ?? 0) != 0);
    if (hideDefault && (n.name == '선택 테두리' || n.text == '✓')) {
      return const SizedBox.shrink();
    }
    // The mascot's white outline is a Figma vector exported without its path,
    // so it would draw as a white rectangle behind the otter.
    if (n.name == '캐릭터 윤곽') return const SizedBox.shrink();
    // 지도 위의 샘플 핀은 실제 지도의 핀으로 대신한다.
    if (n.name.startsWith('플로팅 선택 핀') || n.id == '54:872') {
      return const SizedBox.shrink();
    }
    // 홈의 '해운대 앞바다' 날씨 카드는 가짜 예시 관측값이고 날씨는 서비스 범위가 아니라 숨긴다.
    if (route == 'home' && n.id == '35:314') return const SizedBox.shrink();
    // 홈 수조: 담은 물고기가 있으면 샘플 물고기 대신 내가 잡은 물고기를 헤엄치게 한다.
    if (route == 'home' &&
        n.id == 'I17:201;17:178' &&
        trip.records.isNotEmpty) {
      return const SizedBox.shrink();
    }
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
    } else if (n.id == '12:168' && trip.photo != null) {
      // Estimate screen: the background-removed fish (or the photo if the
      // cutout failed) replaces the sample drawing.
      final cutout = trip.fish?.cutout;
      child = ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: cutout != null
            ? Image.memory(cutout, fit: BoxFit.contain)
            : Image.memory(trip.photo!, fit: BoxFit.cover),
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
      final done = checked && n.text!.contains('완료 체크');
      child = Text(
        keepAll(label(n, checked)),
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
          color: done ? success : n.fill ?? ink,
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
              child: isMapArt(art)
                  // 해운대 지도 그림 대신 실제 OpenStreetMap 지도
                  ? OsmMap(
                      spec: mapSpec(),
                      interactive: route == 'map-fullscreen',
                      onPinTap: onPinTap,
                    )
                  : Image.asset(
                      'assets/art/$art',
                      fit: BoxFit.fill,
                      excludeFromSemantics: true,
                    ),
            ),
          for (final item in n.children)
            Positioned(
              left: item.box.left,
              top: item.box.top,
              width: item.box.width,
              height: item.box.height,
              child: layer(
                item,
                star: star,
                checked: checked,
                hideDefault: hideDefault,
              ),
            ),
          if (route == 'home' && n.id == '17:201') ...aquariumFish(),
          // 사진 지도: 가장 최근에 담은 물고기 사진을 카드 오른쪽에 보여 준다.
          if (route == 'photo-map' &&
              n.id == '12:216' &&
              trip.records.isNotEmpty &&
              trip.records.first.cutoutPng != null)
            Positioned(
              left: 232,
              top: 8,
              width: 104,
              height: 66,
              child: Image.memory(
                trip.records.first.cutoutPng!,
                fit: BoxFit.contain,
              ),
            ),
          if (selected && choice != 0 && selectionFrame != null)
            for (final card in n.children.where((c) => c.name == n.name))
              Positioned(
                left: card.box.left,
                top: card.box.top,
                width: card.box.width,
                height: card.box.height,
                child: IgnorePointer(child: layer(selectionFrame!)),
              ),
          // Setup guide header: fill the progress track as steps are checked.
          if (n.id == '40:709')
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: n.box.width * trip.completed.length / 5,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xff1858aa), Color(0xff1d6db1)],
                  ),
                  borderRadius: BorderRadius.circular(n.radius),
                ),
              ),
            ),
        ],
      );
      if (n.fill != null ||
          n.border != null ||
          n.gradient != null ||
          checked && checkButton) {
        child = DecoratedBox(
          decoration: BoxDecoration(
            color: checked && checkButton ? const Color(0xffd8f4df) : n.fill,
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
    if (n.name == '첫 기록' && route == 'home') {
      child = _SwimmingFish(child: child);
    }
    VoidCallback? action;
    if (n.target != null) action = () => move(n.target!);
    if (choice != null) {
      action = () => setState(() => trip.choices[route] = choice);
    }
    if (step != null) {
      action = () => setState(() {
        if (!trip.completed.remove(step)) trip.completed.add(step);
      });
    }
    if (n.id == '40:717' && trip.completed.length == 5) {
      action = () => move('photo-guide');
    }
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
