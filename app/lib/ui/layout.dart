import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// How the window is divided. Every widget that adapts asks [layoutOf], so
/// this file is the only place that knows about window sizes and folds.
enum WindowLayout {
  /// Phone or closed foldable: one page and a bottom bar.
  compact,

  /// Phone in landscape: one page and a slim rail.
  short,

  /// Open foldable: one pane on each side of a vertical fold.
  book,

  /// Half open foldable on a table: look above the fold, touch below it.
  tabletop,

  /// Tablet in portrait: the programme, with the assistant docked below.
  medium,

  /// Tablet in landscape: the programme and one pane.
  expanded,

  /// Laptop: the programme, a talk and the assistant.
  large,

  /// Projector: every pane at once.
  wall;

  /// Otherwise a talk opens in a sheet.
  bool get hasTalkPane => this != compact && this != medium;
}

/// Uses the window size, not the kind of device: any window can be resized.
WindowLayout layoutOf(BuildContext context) {
  final Size(:width, :height) = MediaQuery.sizeOf(context);
  if (foldOf(context) case final fold?) {
    final separates =
        fold.state == DisplayFeatureState.postureHalfOpened ||
        fold.bounds.shortestSide > 0;
    if (!fold.isVertical && separates) return WindowLayout.tabletop;
    if (fold.isVertical && width >= 600) return WindowLayout.book;
  }
  if (height < 480) return WindowLayout.short;
  if (width < 600) return WindowLayout.compact;
  if (width < 840) return WindowLayout.medium;
  if (width < 1200) return WindowLayout.expanded;
  if (width < 1600) {
    // A talk above the chat needs height. Without it they take turns.
    return height < 700 ? WindowLayout.expanded : WindowLayout.large;
  }
  return WindowLayout.wall;
}

/// In a lower [WindowLayout.medium] window the assistant is a page instead.
bool hasRoomForDock(BuildContext context) =>
    MediaQuery.sizeOf(context).height >= 840;

/// Whether a day fits in a grid of rooms. Otherwise it is a list.
bool fitsGrid(
  BuildContext context, {
  required double width,
  required int rooms,
}) {
  // From five rooms on, the grid scrolls sideways.
  final scale = labelScaleOf(context);
  final columns = gridColumn(rooms) * rooms.clamp(2, 4) * scale;
  return rooms >= 2 &&
      width >= gridGutter + columns + gridEdge &&
      scale <= 1.3 &&
      !MediaQuery.accessibleNavigationOf(context);
}

/// How much labels grow with the text size of the system. Use this for a width
/// or a height that must hold some text. `TextScaler.scale` is only for font
/// sizes: Android makes big ones grow less.
double labelScaleOf(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(14) / 14;

const gridGutter = 56.0;

/// Up to three rooms fit side by side on a phone.
double gridColumn(int rooms) => rooms <= 3 ? 96 : 160;

/// Keeps the last column clear of the scrollbar.
const gridEdge = 12.0;

/// Only Android reports folds. With several, the one nearest to the centre.
DisplayFeature? foldOf(BuildContext context) {
  final centre = MediaQuery.sizeOf(context).center(Offset.zero);
  double distance(DisplayFeature fold) =>
      (fold.bounds.center - centre).distance;
  final folds = MediaQuery.displayFeaturesOf(context).where(
    (feature) =>
        feature.type == DisplayFeatureType.fold ||
        feature.type == DisplayFeatureType.hinge,
  );
  return folds.isEmpty
      ? null
      : folds.reduce((a, b) => distance(a) <= distance(b) ? a : b);
}

extension on DisplayFeature {
  bool get isVertical => bounds.height > bounds.width;
}

/// Two panes on either side of a fold, never across it.
///
/// It must fill the window, because the fold is measured from its corner.
class FoldSplit extends StatelessWidget {
  const FoldSplit({
    super.key,
    required this.fold,
    required this.first,
    required this.second,
  });

  final DisplayFeature fold;
  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) {
    final bounds = fold.bounds;
    final vertical = fold.isVertical;
    return Flex(
      direction: vertical ? Axis.horizontal : Axis.vertical,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: vertical ? bounds.left : null,
          height: vertical ? null : bounds.top,
          child: SafeArea(right: !vertical, bottom: vertical, child: first),
        ),
        SizedBox(width: bounds.width, height: bounds.height),
        Expanded(
          child: SafeArea(left: !vertical, top: vertical, child: second),
        ),
      ],
    );
  }
}

/// Keeps a floating snack bar on the left side of a vertical fold.
EdgeInsets snackBarMargin(BuildContext context) {
  final fold = layoutOf(context) == WindowLayout.book ? foldOf(context) : null;
  final covered = fold == null
      ? 0.0
      : MediaQuery.sizeOf(context).width - fold.bounds.left;
  return EdgeInsets.fromLTRB(16, 0, 16 + covered, 16);
}

/// Without a mouse nothing can wait for a hover.
bool get isTouchPlatform => switch (defaultTargetPlatform) {
  TargetPlatform.android ||
  TargetPlatform.iOS ||
  TargetPlatform.fuchsia => true,
  _ => false,
};
