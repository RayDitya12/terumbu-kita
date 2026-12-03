import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/utils/streak_rewards.dart';

/// Gambar bersama hewan pendamping streak — dipakai ReefPainter (berenang di
/// terumbu) dan CompanionAvatar (avatar profil). Seni prosedural 40 unit:
/// tubuh di (0,0), kepala menghadap +x, ekor di -x.
abstract final class CompanionArt {
  static void draw(
    Canvas canvas, {
    required String animalId,
    required List<String> accessoryKeys,
    required Offset center,
    required double size,
    double wiggle = 0,
    bool flip = false,
  }) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(size / 40 * (flip ? -1 : 1), size / 40);
    switch (animalId) {
      case 'udang':
        _drawShrimp(canvas, wiggle);
      case 'nemo':
        _drawClownfish(canvas, wiggle);
      case 'bluetang':
        _drawTang(canvas, wiggle);
    }
    for (final key in accessoryKeys) {
      final color = accessoryColorOf(key)?.argb;
      if (color == null) continue;
      // T-11: gambar lewat slot visual (base % 3), bukan indeks base mentah.
      // Base chest 3..7 sebelumnya tak punya kasus dan tak pernah terlihat.
      final slot = accessorySlotOf(key);
      if (slot < 0) continue;
      _drawAccessory(canvas, slot, Color(color), wiggle);
    }
    canvas.restore();
  }

  static final Paint _fill = Paint()..style = PaintingStyle.fill;
  static final Paint _stroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;

  static void _drawShrimp(Canvas canvas, double wig) {
    _stroke
      ..color = const Color(0xFFE8735A)
      ..strokeWidth = 5.5;
    final body = Path()
      ..moveTo(9, -5)
      ..quadraticBezierTo(12, 7, -4, 9)
      ..quadraticBezierTo(-13, 9, -12, 1);
    canvas.drawPath(body, _stroke);
    _fill.color = const Color(0xFFE8735A);
    final tail = Path()
      ..moveTo(-12, 3)
      ..lineTo(-19, -2 - wig * 2)
      ..lineTo(-20, 5)
      ..lineTo(-14, 8)
      ..close();
    canvas.drawPath(tail, _fill);
    _stroke
      ..color = const Color(0xB3E8735A)
      ..strokeWidth = 1.4;
    canvas.drawLine(const Offset(10, -6), const Offset(18, -12), _stroke);
    canvas.drawLine(const Offset(10, -6), const Offset(19, -7), _stroke);
    _fill.color = const Color(0xFF22333F);
    canvas.drawCircle(const Offset(7.5, -3), 1.5, _fill);
  }

  static void _drawClownfish(Canvas canvas, double wig) {
    final body = Path()
      ..addOval(Rect.fromCenter(center: Offset.zero, width: 26, height: 17));
    _fill.color = const Color(0xFFFF7043);
    canvas.drawPath(body, _fill);
    final tail = Path()
      ..moveTo(-11, 0)
      ..lineTo(-19, -7 - wig * 2)
      ..lineTo(-19, 7 - wig * 2)
      ..close();
    canvas.drawPath(tail, _fill);
    canvas.save();
    canvas.clipPath(body);
    _fill.color = Colors.white;
    for (final x in [-6.0, 1.5, 9.0]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(x, 0), width: 3.4, height: 20),
          const Radius.circular(1.7),
        ),
        _fill,
      );
    }
    canvas.restore();
    _fill.color = const Color(0xFF22333F);
    canvas.drawCircle(const Offset(8, -1.5), 1.6, _fill);
  }

  static void _drawTang(Canvas canvas, double wig) {
    final body = Path()
      ..addOval(Rect.fromCenter(center: Offset.zero, width: 26, height: 19));
    _fill.color = const Color(0xFF2E6BE6);
    canvas.drawPath(body, _fill);
    final tail = Path()
      ..moveTo(-11, 0)
      ..lineTo(-20, -8 - wig * 2)
      ..lineTo(-20, 8 - wig * 2)
      ..close();
    _fill.color = const Color(0xFFFFD54F);
    canvas.drawPath(tail, _fill);
    final palette = Path()
      ..moveTo(8, -5)
      ..quadraticBezierTo(1, -12, -8, -4)
      ..quadraticBezierTo(-2, -8, 8, -5)
      ..close();
    _fill.color = const Color(0xFF123A8C);
    canvas.drawPath(palette, _fill);
    _fill.color = const Color(0xFF22333F);
    canvas.drawCircle(const Offset(9, -1), 1.5, _fill);
  }

  /// [slot] adalah slot visual (0 kepala, 1 wajah, 2 ekor) — hasil
  /// `base % accessoryVisualSlots`: satu slot punya satu bentuk, warna
  /// mengikuti hadiah.
  static void _drawAccessory(Canvas canvas, int slot, Color color, double wig) {
    switch (slot) {
      case 0:
        // Topi kecil di kepala.
        _fill.color = color;
        final hat = Path()
          ..moveTo(3, -9)
          ..lineTo(13, -9)
          ..lineTo(8.5, -17 - wig)
          ..close();
        canvas.drawPath(hat, _fill);
        canvas.drawCircle(Offset(8.5, -17 - wig), 1.6, _fill);
      case 1:
        // Kacamata/pita di ketinggian mata.
        _stroke
          ..color = color
          ..strokeWidth = 2.4;
        canvas.drawLine(const Offset(2, -3), const Offset(13, -3), _stroke);
      case 2:
        // Pita di pangkal ekor.
        _fill.color = color;
        canvas.drawCircle(const Offset(-11, 1), 3.2, _fill);
        canvas.drawCircle(const Offset(-14, -2.5), 1.8, _fill);
    }
  }
}

/// Avatar bundar berisi hewan pendamping (dipakai layar Profil & Koleksi).
class CompanionAvatar extends StatelessWidget {
  const CompanionAvatar({
    super.key,
    required this.animalId,
    required this.accessoryKeys,
    this.diameter = 34,
  });

  final String animalId;
  final List<String> accessoryKeys;
  final double diameter;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: diameter,
      height: diameter,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Color(0xFF1E5F74),
      ),
      child: CustomPaint(
        painter: _CompanionAvatarPainter(animalId, accessoryKeys),
      ),
    );
  }
}

class _CompanionAvatarPainter extends CustomPainter {
  const _CompanionAvatarPainter(this.animalId, this.accessoryKeys);

  final String animalId;
  final List<String> accessoryKeys;

  @override
  void paint(Canvas canvas, Size size) {
    CompanionArt.draw(
      canvas,
      animalId: animalId,
      accessoryKeys: accessoryKeys,
      center: Offset(size.width / 2, size.height / 2 + 1),
      size: size.width * 0.9,
    );
  }

  @override
  bool shouldRepaint(_CompanionAvatarPainter old) =>
      old.animalId != animalId || !listEquals(old.accessoryKeys, accessoryKeys);
}
