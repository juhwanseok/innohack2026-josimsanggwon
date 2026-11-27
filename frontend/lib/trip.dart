import 'dart:math' as math;
import 'dart:typed_data';

/// A rental item of 미포 앞 대여점. Prices are per person (per item) per day.
class Gear {
  const Gear(this.name, this.route, this.price, {this.personal = true});
  final String name, route;
  final int price;

  /// Personal gear is rented one per person; shared gear (뜰채) once per group.
  final bool personal;
}

const gears = [
  Gear('입문자 세트', 'starter-set', 18000),
  Gear('찌낚시 세트', 'float-set', 22000),
  Gear('낚싯대 단품', 'rod', 8000),
  Gear('스피닝 릴', 'reel', 6000),
  Gear('구명조끼', 'life-jacket', 5000),
  Gear('뜰채', 'net', 4000, personal: false),
];

Gear gearNamed(String name) => gears.firstWhere((g) => g.name == name);
Gear? gearAt(String route) {
  for (final g in gears) {
    if (g.route == route) return g;
  }
  return null;
}

String won(int value) {
  final digits = value.toString();
  final out = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
    out.write(digits[i]);
  }
  return '$out원';
}

/// Everything the visitor chose during this run of the app.
class FishingTrip {
  final choices = <String, int>{};

  /// Party size once "함께 가요" is chosen.
  int groupSize = 2;

  /// Rental cart in the order items were added: gear name → quantity.
  final cart = <String, int>{};

  /// Whether the shop has approved the reservation (simulated).
  bool confirmed = false;

  int rating = 0;
  String review = '';

  /// The last photo taken with the camera, shown on the result screen.
  Uint8List? photo;

  static const minGroup = 2, maxGroup = 6;

  int get party => (choices['party'] ?? 0) == 1 ? groupSize : 1;
  bool get ownsGear => (choices['owned-gear'] ?? 0) == 1;

  /// What to rent for this party: a starter set each, or only life jackets
  /// for visitors who bring their own rod.
  Gear get recommended => gearNamed(ownsGear ? '구명조끼' : '입문자 세트');

  /// Items that give one person a rod to fish with.
  static const rods = ['입문자 세트', '찌낚시 세트', '낚싯대 단품'];

  int countOf(Iterable<String> names) =>
      names.fold(0, (sum, name) => sum + (cart[name] ?? 0));

  /// How the cart differs from one rod (and one life jacket, if any) per
  /// person; empty when it matches the party.
  List<String> partyMismatches() => [
    if (!ownsGear && countOf(rods) < party)
      '$party명인데 낚싯대가 ${countOf(rods)}개예요. ${party - countOf(rods)}개 더 필요해요.',
    if (!ownsGear && countOf(rods) > party)
      '낚싯대가 인원보다 ${countOf(rods) - party}개 많아요.',
    if ((cart['구명조끼'] ?? 0) case final jackets
        when jackets > 0 && jackets != party)
      '구명조끼는 한 사람에 하나씩, $party개가 필요해요. 지금 $jackets개예요.',
  ];

  /// Changes quantities so every person has one rod (and life jacket).
  void fitToParty() {
    if (!ownsGear) {
      final held = rods.where(cart.containsKey).toList();
      if (held.isEmpty) {
        add(gearNamed('입문자 세트'));
      } else {
        final diff = party - countOf(rods);
        final last = held.last;
        setQuantity(last, math.max(cart[last]! + diff, 0));
        if (countOf(rods) > party) {
          // Still too many: trim the other rods too.
          for (final name in held.reversed.where(cart.containsKey)) {
            final extra = countOf(rods) - party;
            if (extra <= 0) break;
            setQuantity(name, math.max(cart[name]! - extra, 0));
          }
        }
      }
    }
    if (cart.containsKey('구명조끼')) cart['구명조끼'] = party;
  }

  int defaultQuantity(Gear gear) => gear.personal ? party : 1;

  /// Adds [gear] for the party; an item already in the cart keeps its count.
  void add(Gear gear) =>
      cart.putIfAbsent(gear.name, () => defaultQuantity(gear));

  void setQuantity(String name, int quantity) {
    if (quantity <= 0) {
      cart.remove(name);
    } else {
      cart[name] = quantity;
    }
  }

  /// The cart, or the recommendation while the cart is still empty.
  Map<String, int> get booked =>
      cart.isEmpty ? {recommended.name: defaultQuantity(recommended)} : cart;

  /// The item the shop screens track: the first set, else the first item.
  String get mainItem => booked.keys.firstWhere(
    (name) => name.endsWith('세트'),
    orElse: () => booked.keys.first,
  );
  int get mainQuantity => booked[mainItem]!;
  int get total => booked.entries.fold(
    0,
    (sum, e) => sum + gearNamed(e.key).price * e.value,
  );
  String get summary =>
      booked.entries.map((e) => '${e.key} × ${e.value}').join(', ');
}
