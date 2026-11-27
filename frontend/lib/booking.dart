import 'package:flutter/material.dart';
import 'kit.dart';
import 'trip.dart';

/// "예약": review the cart and the chosen spot, then request the reservation.
class BookingScreen extends StatefulWidget {
  const BookingScreen({super.key, required this.trip});
  final FishingTrip trip;

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  FishingTrip get trip => widget.trip;

  @override
  void initState() {
    super.initState();
    if (trip.cart.isEmpty) trip.add(trip.recommended);
  }

  @override
  Widget build(BuildContext context) => DesignFrame(
    header: const FlowHeader(crumb: '첫 낚시 / 예약', step: 4, total: 5),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        label(
          '예약 내용을 확인해 주세요',
          TypeScale.title1,
          weight: FontWeight.w700,
          color: Palette.title,
        ),
        const SizedBox(height: 4),
        label(
          '미포 앞 대여점   ·   ${trip.party}명',
          TypeScale.body2,
          color: Palette.sub,
        ),
        const SizedBox(height: 16),
        _partyCheck(),
        const SizedBox(height: 12),
        _InfoCard(
          heading: '수령',
          value: '11월 28일 오전 9시',
          note: '미포 앞 대여점 수령 창구',
        ),
        const SizedBox(height: 12),
        _InfoCard(
          heading: '낚시 장소',
          value: '해운대 실내 낚시카페',
          note: '실내  ·  난이도 쉬움  ·  대여점에서 650 m',
        ),
        const SizedBox(height: 28),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: label(
                '대여 장비',
                TypeScale.title2,
                weight: FontWeight.w700,
                color: Palette.title,
              ),
            ),
            label('1일 대여료 · 1인 기준', TypeScale.caption, color: Palette.sub),
          ],
        ),
        const SizedBox(height: 8),
        for (final entry in trip.cart.entries.toList()) _itemRow(entry),
        if (trip.cart.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: label('담은 장비가 없어요.', TypeScale.body2, color: Palette.sub),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () async {
              await Navigator.of(context).pushNamed('/catalog');
              if (mounted) setState(() {});
            },
            icon: const Icon(Icons.add, size: 18, color: Palette.primary700),
            label: label(
              '장비 더 담기',
              TypeScale.body2,
              weight: FontWeight.w700,
              color: Palette.primary700,
            ),
          ),
        ),
        const Divider(height: 24, color: Palette.cardBorder),
        Row(
          children: [
            Expanded(
              child: label(
                '합계  ·  ${trip.party}명 1일',
                TypeScale.body1,
                weight: FontWeight.w500,
                color: Palette.body,
              ),
            ),
            label(won(trip.total), TypeScale.title2, weight: FontWeight.w700),
          ],
        ),
        const SizedBox(height: 6),
        label(
          '시연용 가격이에요. 인원에 맞춰 수량을 바꿀 수 있어요.',
          TypeScale.caption,
          color: Palette.sub,
        ),
      ],
    ),
    footer: FooterBar(
      home: true,
      children: [
        AppButton(
          trip.cart.isEmpty ? '장비를 담아 주세요' : '예약 요청하기',
          onTap: trip.cart.isEmpty
              ? null
              : () {
                  trip.confirmed = false;
                  Navigator.of(context).pushNamed('/reservation');
                },
        ),
      ],
    ),
  );

  /// Whether the cart has one rod (and life jacket) for each person.
  Widget _partyCheck() {
    final problems = trip.partyMismatches();
    final ok = problems.isEmpty;
    return SoftCard(
      color: ok ? Palette.successBg : Palette.warningBg,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                ok ? Icons.check_circle_outline : Icons.warning_amber_rounded,
                size: 20,
                color: ok ? Palette.success : const Color(0xfff59e0b),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: label(
                  ok
                      ? '${trip.party}명 인원에 맞게 담았어요'
                      : '${trip.party}명 인원과 수량이 맞지 않아요',
                  TypeScale.title3,
                  weight: FontWeight.w700,
                  color: ok ? Palette.success : Palette.warning,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          if (ok)
            label(
              trip.ownsGear
                  ? '가진 낚싯대를 쓰신다고 해서 낚싯대 수는 세지 않았어요.'
                  : '한 사람에 낚싯대 하나씩, ${trip.countOf(FishingTrip.rods)}개예요.',
              TypeScale.body2,
              color: Palette.body,
            ),
          for (final problem in problems)
            label('·  $problem', TypeScale.body2, color: Palette.warning),
          if (!ok) ...[
            const SizedBox(height: 10),
            AppButton(
              '인원에 맞추기',
              secondary: true,
              onTap: () => setState(trip.fitToParty),
            ),
          ],
        ],
      ),
    );
  }

  Widget _itemRow(MapEntry<String, int> entry) {
    final gear = gearNamed(entry.key);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Palette.cardBorder)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                label(gear.name, TypeScale.title3, weight: FontWeight.w700),
                label(
                  '${gear.personal ? '1인' : '1개'} ${won(gear.price)}'
                  '  ·  ${won(gear.price * entry.value)}',
                  TypeScale.caption,
                  color: Palette.sub,
                ),
              ],
            ),
          ),
          CountStepper(
            value: entry.value,
            unit: '개',
            onChanged: (q) => setState(() => trip.setQuantity(gear.name, q)),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.heading,
    required this.value,
    required this.note,
  });
  final String heading, value, note;

  @override
  Widget build(BuildContext context) => SoftCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        label(
          heading,
          TypeScale.body2,
          weight: FontWeight.w700,
          color: const Color(0xff103b70),
        ),
        const SizedBox(height: 6),
        label(value, TypeScale.title3, weight: FontWeight.w700),
        const SizedBox(height: 2),
        label(note, TypeScale.caption, color: Palette.sub),
      ],
    ),
  );
}
