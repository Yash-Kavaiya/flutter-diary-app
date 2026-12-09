import 'dart:ui';

/// One pen stroke, stored as vector data so drawings stay sharp and can be
/// replayed later.
class Stroke {
  const Stroke({
    required this.points,
    required this.color,
    required this.width,
    this.isEraser = false,
  });

  final List<Offset> points;
  final int color;
  final double width;
  final bool isEraser;

  Stroke copyWithPoint(Offset point) => Stroke(
    points: [...points, point],
    color: color,
    width: width,
    isEraser: isEraser,
  );

  Map<String, Object?> toJson() => {
    'c': color,
    'w': width,
    'e': isEraser,
    // Flat [x0, y0, x1, y1, ...] keeps the JSON small.
    'p': [
      for (final o in points) ...[
        double.parse(o.dx.toStringAsFixed(1)),
        double.parse(o.dy.toStringAsFixed(1)),
      ],
    ],
  };

  factory Stroke.fromJson(Map<String, Object?> json) {
    final flat = (json['p'] as List).cast<num>();
    return Stroke(
      color: json['c'] as int,
      width: (json['w'] as num).toDouble(),
      isEraser: json['e'] as bool? ?? false,
      points: [
        for (var i = 0; i + 1 < flat.length; i += 2)
          Offset(flat[i].toDouble(), flat[i + 1].toDouble()),
      ],
    );
  }
}

/// A whole drawing: the canvas size it was drawn on plus its strokes.
class Drawing {
  const Drawing({
    required this.width,
    required this.height,
    required this.strokes,
  });

  final double width;
  final double height;
  final List<Stroke> strokes;

  bool get isEmpty => strokes.isEmpty;

  Map<String, Object?> toJson() => {
    'w': width,
    'h': height,
    's': [for (final s in strokes) s.toJson()],
  };

  factory Drawing.fromJson(Map<String, Object?> json) => Drawing(
    width: (json['w'] as num).toDouble(),
    height: (json['h'] as num).toDouble(),
    strokes: [
      for (final s in (json['s'] as List))
        Stroke.fromJson((s as Map).cast<String, Object?>()),
    ],
  );
}
