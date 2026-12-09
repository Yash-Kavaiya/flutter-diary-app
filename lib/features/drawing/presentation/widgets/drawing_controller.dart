import 'package:material_ui/material_ui.dart';

import '../../domain/stroke.dart';

/// Holds the strokes being drawn, with undo and redo.
class DrawingController extends ChangeNotifier {
  DrawingController({List<Stroke>? initial}) : _strokes = [...?initial];

  final List<Stroke> _strokes;
  final List<Stroke> _redo = [];
  Stroke? _current;

  int color = 0xFF1F1F1F;
  double width = 4;
  bool eraser = false;

  List<Stroke> get strokes => [..._strokes, ?_current];
  bool get canUndo => _strokes.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;

  void start(Offset point) {
    _current = Stroke(
      points: [point],
      color: color,
      width: eraser ? width * 4 : width,
      isEraser: eraser,
    );
    notifyListeners();
  }

  void extend(Offset point) {
    final current = _current;
    if (current == null) return;
    _current = current.copyWithPoint(point);
    notifyListeners();
  }

  void end() {
    final current = _current;
    if (current == null) return;
    _strokes.add(current);
    _redo.clear();
    _current = null;
    notifyListeners();
  }

  void undo() {
    if (!canUndo) return;
    _redo.add(_strokes.removeLast());
    notifyListeners();
  }

  void redo() {
    if (!canRedo) return;
    _strokes.add(_redo.removeLast());
    notifyListeners();
  }

  void clear() {
    _redo
      ..clear()
      ..addAll(_strokes.reversed);
    _strokes.clear();
    notifyListeners();
  }

  void setColor(int value) {
    color = value;
    eraser = false;
    notifyListeners();
  }

  void setWidth(double value) {
    width = value;
    notifyListeners();
  }

  void toggleEraser() {
    eraser = !eraser;
    notifyListeners();
  }

  Drawing toDrawing(Size size) =>
      Drawing(width: size.width, height: size.height, strokes: [..._strokes]);
}
