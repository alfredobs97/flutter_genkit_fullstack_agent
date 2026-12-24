import 'dart:math';

import 'package:material_ui/material_ui.dart';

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
