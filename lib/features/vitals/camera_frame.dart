import 'package:camera/camera.dart';

import 'ppg.dart';

/// Mean colour of the centre of a camera frame, sampled sparsely (cheap enough
/// to run on every frame of a low-end phone). Returns null for formats we do
/// not understand.
Rgb? meanFrameColor(CameraImage image) {
  final w = image.width;
  final h = image.height;
  // Centre half of the frame, every 6th pixel.
  final x0 = w ~/ 4, x1 = w * 3 ~/ 4, y0 = h ~/ 4, y1 = h * 3 ~/ 4;
  const step = 6;

  if (image.planes.length >= 3) {
    // YUV420 (Android): plane 0 = Y, planes 1 and 2 = U and V at half resolution.
    final yp = image.planes[0], up = image.planes[1], vp = image.planes[2];
    final uvPixel = up.bytesPerPixel ?? 1;
    var sy = 0.0, su = 0.0, sv = 0.0, n = 0;
    for (var y = y0; y < y1; y += step) {
      for (var x = x0; x < x1; x += step) {
        final yi = y * yp.bytesPerRow + x;
        final ui = (y >> 1) * up.bytesPerRow + (x >> 1) * uvPixel;
        final vi = (y >> 1) * vp.bytesPerRow + (x >> 1) * (vp.bytesPerPixel ?? 1);
        if (yi >= yp.bytes.length || ui >= up.bytes.length || vi >= vp.bytes.length) continue;
        sy += yp.bytes[yi];
        su += up.bytes[ui];
        sv += vp.bytes[vi];
        n++;
      }
    }
    if (n == 0) return null;
    return Ppg.yuvToRgb(sy / n, su / n, sv / n);
  }

  if (image.planes.length == 1) {
    // BGRA8888 (iOS).
    final p = image.planes[0];
    var sr = 0.0, sg = 0.0, sb = 0.0, n = 0;
    for (var y = y0; y < y1; y += step) {
      for (var x = x0; x < x1; x += step) {
        final i = y * p.bytesPerRow + x * 4;
        if (i + 2 >= p.bytes.length) continue;
        sb += p.bytes[i];
        sg += p.bytes[i + 1];
        sr += p.bytes[i + 2];
        n++;
      }
    }
    if (n == 0) return null;
    return Rgb(sr / n, sg / n, sb / n);
  }
  return null;
}
