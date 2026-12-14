import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/design/diary_colors.dart';
import '../../../app/design/tokens.dart';
import 'widgets/drawing_controller.dart';
import 'widgets/strokes_painter.dart';

/// Full-screen sketchbook page. Pops with a `Drawing`, or null when
/// cancelled.
class DrawingScreen extends StatefulWidget {
  const DrawingScreen({super.key});

  @override
  State<DrawingScreen> createState() => _DrawingScreenState();
}

class _DrawingScreenState extends State<DrawingScreen> {
  final _controller = DrawingController()..color = _palette.first;
  Size _canvasSize = Size.zero;

  static const _palette = [
    0xFF2A1F17, // ink
    0xFFD9483B, // red
    0xFFF08C55, // orange
    0xFFE8BF52, // yellow
    0xFF4E9F6E, // green
    0xFF3F7FC9, // blue
    0xFF8C7BD8, // violet
  ];

  static const _widths = [2.0, 4.0, 8.0, 16.0];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final paper = DiaryColors.of(context).paper;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Cancel',
          icon: const Icon(Icons.close_rounded),
          onPressed: () => context.pop(),
        ),
        title: const Text('Sketch'),
        actions: [
          ListenableBuilder(
            listenable: _controller,
            builder: (context, _) => Row(
              children: [
                IconButton(
                  tooltip: 'Undo',
                  icon: const Icon(Icons.undo_rounded),
                  onPressed: _controller.canUndo ? _controller.undo : null,
                ),
                IconButton(
                  tooltip: 'Redo',
                  icon: const Icon(Icons.redo_rounded),
                  onPressed: _controller.canRedo ? _controller.redo : null,
                ),
              ],
            ),
          ),
          const Gap(Space.xs),
          FilledButton(
            onPressed: () => context.pop(
              _controller.strokes.isEmpty
                  ? null
                  : _controller.toDrawing(_canvasSize),
            ),
            child: const Text('Done'),
          ),
          const Gap(Space.md),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.lg,
                Space.xs,
                Space.lg,
                Space.md,
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: paper,
                  borderRadius: Radii.card,
                  border: Border.all(color: scheme.outlineVariant),
                  boxShadow: [
                    BoxShadow(
                      color: scheme.shadow.withValues(alpha: 0.06),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: Radii.card,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      _canvasSize = constraints.biggest;
                      return GestureDetector(
                        key: const Key('drawing-canvas'),
                        onPanStart: (d) => _controller.start(d.localPosition),
                        onPanUpdate: (d) => _controller.extend(d.localPosition),
                        onPanEnd: (_) => _controller.end(),
                        child: CustomPaint(
                          painter: _DotGridPainter(
                            scheme.outlineVariant.withValues(alpha: 0.5),
                          ),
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
              ),
            ),
          ),
          SafeArea(
            top: false,
            minimum: const EdgeInsets.only(bottom: Space.md),
            child: ListenableBuilder(
              listenable: _controller,
              builder: (context, _) => _Toolbar(
                controller: _controller,
                palette: _palette,
                widths: _widths,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Faint dots, like a bullet-journal page. Not part of the saved drawing.
class _DotGridPainter extends CustomPainter {
  _DotGridPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const gap = 24.0;
    final paint = Paint()..color = color;
    for (var y = gap; y < size.height; y += gap) {
      for (var x = gap; x < size.width; x += gap) {
        canvas.drawCircle(Offset(x, y), 1.1, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DotGridPainter old) => old.color != color;
}

class _Toolbar extends StatelessWidget {
  const _Toolbar({
    required this.controller,
    required this.palette,
    required this.widths,
  });

  final DrawingController controller;
  final List<int> palette;
  final List<double> widths;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final inkColor = controller.eraser
        ? scheme.onSurfaceVariant
        : Color(controller.color);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: Space.lg),
      padding: const EdgeInsets.symmetric(
        horizontal: Space.md,
        vertical: Space.sm,
      ),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(Radii.xxl),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final c in palette)
                  _Swatch(
                    color: Color(c),
                    selected: !controller.eraser && controller.color == c,
                    onTap: () => controller.setColor(c),
                  ),
              ],
            ),
          ),
          const Gap(Space.xs),
          Row(
            children: [
              for (final w in widths)
                _WidthOption(
                  width: w,
                  color: inkColor,
                  selected: (controller.width - w).abs() < 0.5,
                  onTap: () => controller.setWidth(w),
                ),
              const Spacer(),
              IconButton(
                tooltip: 'Eraser',
                isSelected: controller.eraser,
                style: IconButton.styleFrom(
                  backgroundColor: controller.eraser
                      ? scheme.secondaryContainer
                      : null,
                ),
                icon: const Icon(Icons.auto_fix_normal_outlined),
                selectedIcon: const Icon(Icons.auto_fix_normal_rounded),
                onPressed: controller.toggleEraser,
              ),
              IconButton(
                tooltip: 'Clear',
                icon: const Icon(Icons.delete_sweep_outlined),
                onPressed: controller.canUndo ? controller.clear : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final onColor = color.computeLuminance() > 0.45
        ? Colors.black87
        : Colors.white;
    return Padding(
      padding: const EdgeInsets.all(Space.xs),
      child: InkResponse(
        onTap: onTap,
        radius: 22,
        child: AnimatedContainer(
          duration: Motion.short,
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(
              width: 3,
              color: selected ? scheme.surfaceContainerHigh : color,
            ),
            boxShadow: selected
                ? [BoxShadow(color: color, spreadRadius: 2)]
                : null,
          ),
          child: selected
              ? Icon(Icons.check_rounded, size: 16, color: onColor)
              : null,
        ),
      ),
    );
  }
}

class _WidthOption extends StatelessWidget {
  const _WidthOption({
    required this.width,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final double width;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: 'Brush ${width.round()}',
      child: InkResponse(
        onTap: onTap,
        radius: 22,
        child: AnimatedContainer(
          duration: Motion.short,
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: selected ? scheme.secondaryContainer : Colors.transparent,
          ),
          child: Container(
            width: width + 2,
            height: width + 2,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
        ),
      ),
    );
  }
}
