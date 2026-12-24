import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:lanyard/ui/design/colors.dart';

/// The source of the app icon. Change the drawing here, then write all sizes
/// from `app/` with `fvm flutter test tool/app_icon.dart`.
void main() {
  testWidgets('writes the app icons', (tester) async {
    await tester.runAsync(() async {
      const ios = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
      const mac = 'macos/Runner/Assets.xcassets/AppIcon.appiconset';
      const android = 'android/app/src/main/res';

      await _write('$ios/icon.png', 1024, _opaque);
      await _write('$ios/icon_dark.png', 1024, _mark);
      await _write('$ios/icon_tinted.png', 1024, _tinted);
      for (final size in [16, 32, 64, 128, 256, 512, 1024]) {
        await _write(
          '$mac/app_icon_$size.png',
          size,
          size <= 32 ? _smallTile : _macTile,
        );
      }
      for (final (density, scale) in [
        ('mdpi', 1.0),
        ('hdpi', 1.5),
        ('xhdpi', 2.0),
        ('xxhdpi', 3.0),
        ('xxxhdpi', 4.0),
      ]) {
        final folder = '$android/mipmap-$density';
        final layer = (108 * scale).round();
        await _write('$folder/ic_launcher.png', (48 * scale).round(), _tile);
        await _write('$folder/ic_launcher_foreground.png', layer, _safeMark);
        await _write('$folder/ic_launcher_monochrome.png', layer, _silhouette);
      }
      for (final size in [192, 512]) {
        await _write('web/icons/Icon-$size.png', size, _tile);
        await _write('web/icons/Icon-maskable-$size.png', size, _maskable);
      }
      await _write('web/favicon.png', 32, _smallTile);
    });
  });
}

const _navy = Color(0xFF111724);
const _outline = Color(0xFFEDEBE6);
const _shadow = Color(0xFF585D67);

/// Everything is drawn on a square of this size.
const _canvas = 1024.0;
const _all = Rect.fromLTWH(0, 0, _canvas, _canvas);

typedef _Drawing = void Function(Canvas canvas);

void _opaque(Canvas canvas) {
  canvas.drawRect(_all, _fill(_navy));
  _mark(canvas);
}

void _tile(Canvas canvas) => _onTile(canvas, _all, _mark);

/// macOS wants free space around the tile.
void _macTile(Canvas canvas) => _onTile(canvas, _all.deflate(100), _mark);

/// For 16 and 32 pixels: only what still reads there.
void _smallTile(Canvas canvas) => _onTile(canvas, _all, (canvas) {
  canvas
    ..drawPath(_strap, _stroke(Pastel.salmon, 130))
    ..drawRRect(_round(192, 320, 832, 920, 130), _fill(Pastel.amber))
    ..drawPath(_sparkle(const Offset(512, 620), 260), _fill(ink));
});

void _maskable(Canvas canvas) {
  canvas.drawRect(_all, _fill(_navy));
  _scaled(canvas, 0.85, _mark);
}

/// Android may cut everything outside a circle of 66 of the 108 units.
void _safeMark(Canvas canvas) => _scaled(canvas, 0.68, _mark);

/// iOS colours this one itself.
void _tinted(Canvas canvas) {
  const gray = <double>[0.21, 0.72, 0.07, 0, 0];
  canvas
    ..drawRect(_all, _fill(const Color(0xFF000000)))
    ..saveLayer(
      _all,
      Paint()
        ..colorFilter = const ColorFilter.matrix([
          ...gray, ...gray, ...gray, //
          0, 0, 0, 1, 0,
        ]),
    );
  _mark(canvas);
  canvas.restore();
}

/// One colour, for themed icons on Android.
void _silhouette(Canvas canvas) => _scaled(canvas, 0.68, (canvas) {
  const white = Color(0xFFFFFFFF);
  final cut = Paint()..blendMode = BlendMode.clear;
  canvas
    ..saveLayer(null, Paint())
    ..drawPath(_strap, _stroke(white, 100))
    ..drawRRect(_badge.inflate(46), cut)
    ..drawRRect(_badge.inflate(18), _fill(white))
    ..drawRRect(_clip.inflate(42), cut)
    ..drawRRect(_clip.inflate(8), _fill(white))
    ..drawRRect(_slot, cut)
    ..drawPath(_sparkles, cut)
    ..restore();
});

/// The two halves of the lanyard. They leave the icon at the top.
final _strap = Path()
  ..moveTo(-28, -400)
  ..lineTo(502, 330)
  ..lineTo(1032, -400);
final _badge = _round(256, 372, 748, 904, 104);
final _clip = _round(400, 252, 604, 440, 60);
final _slot = _round(450, 322, 554, 366, 22);
final _sparkles = Path()
  ..addPath(_sparkle(const Offset(474, 676), 164), Offset.zero)
  ..addPath(_sparkle(const Offset(646, 516), 60), Offset.zero);

/// A conference badge on its clip, with the sparkle of the assistant.
void _mark(Canvas canvas) {
  final line = _stroke(_outline, 36);
  canvas
    ..drawPath(_strap, _stroke(_outline, 130))
    ..drawPath(_strap, _stroke(Pastel.salmon, 62))
    ..drawRRect(_badge.inflate(18).shift(const Offset(44, 44)), _fill(_shadow))
    ..drawRRect(_badge, _fill(Pastel.amber))
    ..drawRRect(_badge, line)
    ..drawRRect(_clip, _fill(Pastel.sky))
    ..drawRRect(_clip, line)
    ..drawRRect(_slot, _fill(ink))
    ..drawPath(_sparkles, _fill(ink));
}

void _onTile(Canvas canvas, Rect tile, _Drawing draw) {
  final shape = RRect.fromRectAndRadius(
    tile,
    Radius.circular(tile.width * 0.22),
  );
  canvas
    ..save()
    ..clipRRect(shape)
    ..drawRRect(shape, _fill(_navy));
  _scaled(canvas, tile.width / _canvas, draw);
  canvas.restore();
}

void _scaled(Canvas canvas, double scale, _Drawing draw) {
  canvas
    ..save()
    ..translate(_canvas / 2, _canvas / 2)
    ..scale(scale)
    ..translate(-_canvas / 2, -_canvas / 2);
  draw(canvas);
  canvas.restore();
}

Paint _fill(Color color) => Paint()..color = color;

Paint _stroke(Color color, double width) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width;

RRect _round(double l, double t, double r, double b, double radius) =>
    RRect.fromLTRBR(l, t, r, b, Radius.circular(radius));

Path _sparkle(Offset center, double radius) {
  final waist = radius * 0.2;
  Offset at(double x, double y) => center + Offset(x, y);
  final path = Path()..moveTo(center.dx, center.dy - radius);
  for (final (bend, tip) in [
    (at(waist, -waist), at(radius, 0)),
    (at(waist, waist), at(0, radius)),
    (at(-waist, waist), at(-radius, 0)),
    (at(-waist, -waist), at(0, -radius)),
  ]) {
    path.quadraticBezierTo(bend.dx, bend.dy, tip.dx, tip.dy);
  }
  return path;
}

Future<void> _write(String path, int size, _Drawing draw) async {
  final recorder = PictureRecorder();
  draw(Canvas(recorder)..scale(size / _canvas));
  final image = await recorder.endRecording().toImage(size, size);
  final Uint8List png;
  if (draw == _opaque) {
    png = await _withoutAlpha(image);
  } else {
    final data = await image.toByteData(format: ImageByteFormat.png);
    png = data!.buffer.asUint8List();
  }
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(png);
}

/// The App Store refuses an icon with an alpha channel, and Flutter always
/// writes one.
Future<Uint8List> _withoutAlpha(Image image) async {
  final pixels = (await image.toByteData())!.buffer.asUint8List();
  final Image(:width, :height) = image;
  final rows = BytesBuilder();
  for (var i = 0; i < pixels.length; i += 4) {
    if (i % (width * 4) == 0) rows.addByte(0);
    rows.add([pixels[i], pixels[i + 1], pixels[i + 2]]);
  }
  Uint8List number(int value) =>
      Uint8List(4)..buffer.asByteData().setUint32(0, value);
  final png = BytesBuilder()..add([137, 80, 78, 71, 13, 10, 26, 10]);
  for (final (name, data) in [
    ('IHDR', [...number(width), ...number(height), 8, 2, 0, 0, 0]),
    ('IDAT', zlib.encode(rows.takeBytes())),
    ('IEND', const <int>[]),
  ]) {
    final body = [...name.codeUnits, ...data];
    png
      ..add(number(data.length))
      ..add(body)
      ..add(number(_crc(body)));
  }
  return png.takeBytes();
}

int _crc(List<int> bytes) {
  var crc = 0xFFFFFFFF;
  for (final byte in bytes) {
    crc ^= byte;
    for (var bit = 0; bit < 8; bit++) {
      crc = crc.isOdd ? (crc >> 1) ^ 0xEDB88320 : crc >> 1;
    }
  }
  return crc ^ 0xFFFFFFFF;
}
