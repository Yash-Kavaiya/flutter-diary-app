import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'widgets/drawing_controller.dart';
import 'widgets/strokes_painter.dart';

/// Full-screen canvas. Pops with a `Drawing`, or null when cancelled.
class DrawingScreen extends StatefulWidget {
  const DrawingScreen({super.key});

  @override
  State<DrawingScreen> createState() => _DrawingScreenState();
}

class _DrawingScreenState extends State<DrawingScreen> {
  final _controller = DrawingController();
  Size _canvasSize = Size.zero;

  static const _palette = [
    0xFF1F1F1F,
    0xFFE53935,
    0xFFFB8C00,
    0xFFFDD835,
    0xFF43A047,
    0xFF1E88E5,
    0xFF8E24AA,
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Draw'),
        actions: [
          ListenableBuilder(
            listenable: _controller,
            builder: (context, _) => Row(
              children: [
                IconButton(
                  tooltip: 'Undo',
                  icon: const Icon(Icons.undo),
                  onPressed: _controller.canUndo ? _controller.undo : null,
                ),
                IconButton(
                  tooltip: 'Redo',
                  icon: const Icon(Icons.redo),
                  onPressed: _controller.canRedo ? _controller.redo : null,
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => context.pop(
              _controller.strokes.isEmpty
                  ? null
                  : _controller.toDrawing(_canvasSize),
            ),
            child: const Text('Done'),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                _canvasSize = constraints.biggest;
                return GestureDetector(
                  key: const Key('drawing-canvas'),
                  onPanStart: (d) => _controller.start(d.localPosition),
                  onPanUpdate: (d) => _controller.extend(d.localPosition),
                  onPanEnd: (_) => _controller.end(),
                  child: ColoredBox(
                    color: Colors.white,
                    child: ListenableBuilder(
                      listenable: _controller,
                      builder: (context, _) => CustomPaint(
                        size: Size.infinite,
                        painter: StrokesPainter(_controller.strokes),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: ListenableBuilder(
              listenable: _controller,
              builder: (context, _) =>
                  _Toolbar(controller: _controller, palette: _palette),
            ),
          ),
        ],
      ),
    );
  }
}

class _Toolbar extends StatelessWidget {
  const _Toolbar({required this.controller, required this.palette});

  final DrawingController controller;
  final List<int> palette;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final c in palette)
                  GestureDetector(
                    onTap: () => controller.setColor(c),
                    child: Container(
                      margin: const EdgeInsets.all(4),
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: Color(c),
                        shape: BoxShape.circle,
                        border: Border.all(
                          width: 3,
                          color: !controller.eraser && controller.color == c
                              ? Theme.of(context).colorScheme.primary
                              : Colors.transparent,
                        ),
                      ),
                    ),
                  ),
                IconButton.filledTonal(
                  tooltip: 'Eraser',
                  isSelected: controller.eraser,
                  icon: const Icon(Icons.auto_fix_normal),
                  onPressed: controller.toggleEraser,
                ),
                IconButton(
                  tooltip: 'Clear',
                  icon: const Icon(Icons.delete_sweep_outlined),
                  onPressed: controller.canUndo ? controller.clear : null,
                ),
              ],
            ),
          ),
          Row(
            children: [
              const Icon(Icons.line_weight, size: 18),
              Expanded(
                child: Slider(
                  min: 1,
                  max: 24,
                  value: controller.width,
                  onChanged: controller.setWidth,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
