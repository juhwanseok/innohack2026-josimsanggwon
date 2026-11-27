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
