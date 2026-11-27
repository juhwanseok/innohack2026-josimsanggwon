import 'dart:convert';
import 'package:flutter/services.dart';

/// A local design layer. Children use their parent's 390-point artboard space.
class DesignLayer {
  DesignLayer(Map<String, dynamic> data)
    : id = data['id'],
      name = data['name'],
      target = data['target'],
      art = data['art'],
      icon = data['icon'],
      widget = data['widget'],
      selectedArt = data['selectedArt'],
      text = data['text'],
      box = _rect(data['box']),
      fill = _color(data['fill']),
      border = _color(data['border']),
      gradient = (data['gradient'] as List?)
          ?.map((e) => Color(e as int))
          .toList(),
      radius = (data['radius'] as num?)?.toDouble() ?? 0,
      clip = data['clip'] == true,
      size = (data['size'] as num?)?.toDouble() ?? 14,
      line = (data['line'] as num?)?.toDouble(),
      weight = data['weight'],
      align = data['align'],
      children = [
        for (final child in data['children'] ?? []) DesignLayer(child),
      ];

  static Color? _color(int? value) => value == null ? null : Color(value);
  static Rect _rect(List<dynamic> box) => Rect.fromLTWH(
    box[0].toDouble(),
    box[1].toDouble(),
    box[2].toDouble(),
    box[3].toDouble(),
  );

  final String id, name;

  /// Layers added by hand rather than exported from Figma may name a Material
  /// [icon] or a native [widget] drawn in its box (see screen.dart).
  final String? target, art, icon, widget, selectedArt, text, weight, align;
  final Rect box;
  final Color? fill, border;
  final List<Color>? gradient;
  final double radius, size;
  final double? line;
  final bool clip;
  final List<DesignLayer> children;
}

class DesignCatalog {
  final _cache = <String, Future<DesignLayer>>{};
  Future<DesignLayer> load(String route) => _cache.putIfAbsent(route, () async {
    final source = await rootBundle.loadString('assets/screens/$route.json');
    return DesignLayer(jsonDecode(source));
  });
}
