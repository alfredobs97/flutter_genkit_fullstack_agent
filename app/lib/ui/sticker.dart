import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// A surface with a thick outline and a solid shadow, like a sticker.
///
/// With [onTap] it is a button that moves into its shadow. With a pastel
/// [color] it is a light area, so everything inside uses the light theme.
class Sticker extends StatefulWidget {
  const Sticker({
    super.key,
    required this.child,
    this.color,
    this.radius = 20,
    this.depth = 4,
    this.selected = false,
    this.onTap,
  });

  final Widget child;
  final Color? color;
  final double radius;

  /// The length of the shadow.
  final double depth;
  final bool selected;
  final VoidCallback? onTap;

  @override
  State<Sticker> createState() => _StickerState();
}

class _StickerState extends State<Sticker> {
  bool _pressed = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final offset = Offset(widget.depth, widget.depth);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(widget.radius),
      side: BorderSide(
        color: colors.outline,
        width: widget.selected || _focused ? 4 : 2,
      ),
    );
    final surface = Material(
      color: widget.color ?? colors.surfaceContainer,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: widget.onTap == null
          ? widget.child
          : InkWell(
              onTap: widget.onTap,
              onHighlightChanged: (it) => setState(() => _pressed = it),
              onFocusChange: (it) => setState(() => _focused = it),
              child: widget.child,
            ),
    );
    return Transform.translate(
      offset: _pressed ? offset : Offset.zero,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          shape: shape,
          shadows: [
            if (!_pressed) BoxShadow(color: colors.shadow, offset: offset),
          ],
        ),
        child: widget.color == null
            ? surface
            : Theme(data: lightTheme, child: surface),
      ),
    );
  }
}

/// The outline of a button. Its lower edge is thicker, and a pressed button
/// sinks into it.
class ButtonEdge extends OutlinedBorder {
  const ButtonEdge({super.side, this.sunk = false, this.maxRadius = 24});

  static const depth = 3.0;
  final bool sunk;

  /// Rounder corners would cut a text of several lines.
  final double maxRadius;

  RRect _round(Rect box, double maxRadius) => RRect.fromRectAndRadius(
    box,
    Radius.circular(min(box.shortestSide / 2, maxRadius)),
  );

  RRect _outer(Rect rect) {
    final top = sunk ? rect.top + depth : rect.top;
    final box = Rect.fromLTRB(rect.left, top, rect.right, rect.bottom);
    return _round(box, maxRadius);
  }

  RRect _inner(Rect rect) {
    final RRect(:left, :top, :right, :bottom) = _outer(rect);
    final lowerEdge = side.width + (sunk ? 0 : depth);
    final box = Rect.fromLTRB(
      left + side.width,
      top + side.width,
      right - side.width,
      bottom - lowerEdge,
    );
    return _round(box, maxRadius - side.width);
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRRect(_outer(rect));

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRRect(_inner(rect));

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none) return;
    canvas.drawDRRect(_outer(rect), _inner(rect), Paint()..color = side.color);
  }

  @override
  ButtonEdge copyWith({BorderSide? side}) =>
      ButtonEdge(side: side ?? this.side, sunk: sunk, maxRadius: maxRadius);

  @override
  ButtonEdge scale(double t) =>
      ButtonEdge(side: side.scale(t), sunk: sunk, maxRadius: maxRadius * t);
}

/// The style that all buttons with an outline share.
ButtonStyle stickerButton(ColorScheme colors) => ButtonStyle(
  animationDuration: Duration.zero,
  minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
  elevation: const WidgetStatePropertyAll(0),
  side: WidgetStateProperty.resolveWith(
    (states) => BorderSide(
      color: states.contains(WidgetState.disabled)
          ? colors.shadow
          : colors.outline,
      width: states.contains(WidgetState.focused) ? 4 : 2,
    ),
  ),
  shape: WidgetStateProperty.resolveWith(
    (states) => ButtonEdge(sunk: states.contains(WidgetState.pressed)),
  ),
  foregroundBuilder: (_, states, child) => Transform.translate(
    offset: Offset(
      0,
      states.contains(WidgetState.pressed)
          ? ButtonEdge.depth / 2
          : -ButtonEdge.depth / 2,
    ),
    child: child,
  ),
);

/// An icon in a circle.
class RoundButton extends StatelessWidget {
  const RoundButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.color,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return IconButton(
      tooltip: tooltip,
      icon: Icon(icon),
      onPressed: onPressed,
      style: stickerButton(colors).copyWith(
        backgroundColor: WidgetStatePropertyAll(
          color ?? colors.surfaceContainer,
        ),
        foregroundColor: WidgetStatePropertyAll(
          color == null ? colors.onSurface : ink,
        ),
      ),
    );
  }
}

/// A small label with an icon, for facts about a talk.
class Tag extends StatelessWidget {
  const Tag(
    this.icon,
    this.text, {
    super.key,
    this.color = Colors.white,
    this.iconOnly = false,
  });

  final IconData icon;
  final String text;
  final Color color;

  /// Leaves [text] to the tooltip and to screen readers.
  final bool iconOnly;

  @override
  Widget build(BuildContext context) =>
      iconOnly ? Tooltip(message: text, child: _box()) : _box();

  Widget _box() => Container(
    padding: EdgeInsets.fromLTRB(5, 3, iconOnly ? 5 : 7, 3),
    decoration: BoxDecoration(
      color: color,
      border: Border.all(color: ink, width: 1.5),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        Icon(icon, size: 13, color: ink),
        if (!iconOnly)
          Flexible(
            child: Text(
              text,
              style: lightTheme.textTheme.labelMedium?.copyWith(
                fontSize: 11,
                height: 1.15,
              ),
            ),
          ),
      ],
    ),
  );
}

/// Hangs [child] from a clip, like the badge of a conference.
class Badged extends StatelessWidget {
  const Badged({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.topCenter,
    children: [
      Padding(padding: const EdgeInsets.only(top: 14), child: child),
      Sticker(
        radius: 8,
        depth: 0,
        child: SizedBox(
          width: 48,
          height: 28,
          child: Center(
            child: Container(
              width: 22,
              height: 8,
              decoration: ShapeDecoration(
                color: Theme.of(context).colorScheme.outline,
                shape: const StadiumBorder(),
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

/// Diagonal stripes, for breaks.
class Stripes extends CustomPainter {
  const Stripes();

  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..color = Colors.white54
      ..strokeWidth = 12;
    canvas.clipRect(Offset.zero & size);
    for (var x = 0.0; x < size.width + size.height; x += 34) {
      canvas.drawLine(Offset(x, 0), Offset(x - size.height, size.height), pen);
    }
  }

  @override
  bool shouldRepaint(Stripes old) => false;
}

/// A dashed line along the top, where something starts.
class DashedTop extends CustomPainter {
  const DashedTop(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..color = color
      ..strokeWidth = 2;
    for (var x = 0.0; x < size.width; x += 10) {
      canvas.drawLine(Offset(x, 0), Offset(x + 6, 0), pen);
    }
  }

  @override
  bool shouldRepaint(DashedTop old) => old.color != color;
}
