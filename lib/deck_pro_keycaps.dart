import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';

class DeckBrandPreset {
  final String id;
  final String label;
  final Color bgColor;
  final Color? bgColor2;

  const DeckBrandPreset({
    required this.id,
    required this.label,
    required this.bgColor,
    this.bgColor2,
  });
}

class DeckProKeycaps {
  static const List<DeckBrandPreset> presets = <DeckBrandPreset>[
    DeckBrandPreset(id: 'obs', label: 'OBS Studio', bgColor: Color(0xFF1E293B), bgColor2: Color(0xFF0F172A)),
    DeckBrandPreset(id: 'twitch', label: 'Twitch', bgColor: Color(0xFF9146FF), bgColor2: Color(0xFF6441A5)),
    DeckBrandPreset(id: 'youtube', label: 'YouTube', bgColor: Color(0xFFFF0000), bgColor2: Color(0xFFB91C1C)),
    DeckBrandPreset(id: 'tiktok', label: 'TikTok', bgColor: Color(0xFF111827), bgColor2: Color(0xFF090D16)),
    DeckBrandPreset(id: 'spotify', label: 'Spotify', bgColor: Color(0xFF1DB954), bgColor2: Color(0xFF15803D)),
    DeckBrandPreset(id: 'discord', label: 'Discord', bgColor: Color(0xFF5865F2), bgColor2: Color(0xFF4338CA)),
    DeckBrandPreset(id: 'insta', label: 'Instagram', bgColor: Color(0xFFE1306C), bgColor2: Color(0xFFF77737)),
    DeckBrandPreset(id: 'whatsapp', label: 'WhatsApp', bgColor: Color(0xFF25D366), bgColor2: Color(0xFF15803D)),
    DeckBrandPreset(id: 'steam', label: 'Steam', bgColor: Color(0xFF1B2838), bgColor2: Color(0xFF2A475E)),
    DeckBrandPreset(id: 'kick', label: 'Kick', bgColor: Color(0xFF16A34A), bgColor2: Color(0xFF052E16)),
    DeckBrandPreset(id: 'ps', label: 'Photoshop Ps', bgColor: Color(0xFF001E36), bgColor2: Color(0xFF0284C7)),
    DeckBrandPreset(id: 'pr', label: 'Premiere Pr', bgColor: Color(0xFF2A0634), bgColor2: Color(0xFF9333EA)),
    DeckBrandPreset(id: 'ae', label: 'After Effects Ae', bgColor: Color(0xFF00005B), bgColor2: Color(0xFF4F46E5)),
    DeckBrandPreset(id: 'mic', label: 'Mic Estúdio', bgColor: Color(0xFFDC2626), bgColor2: Color(0xFF7F1D1D)),
    DeckBrandPreset(id: 'scene', label: 'Câmara 4K', bgColor: Color(0xFF0284C7), bgColor2: Color(0xFF1E3A8A)),
    DeckBrandPreset(id: 'pause', label: 'Pausa BRB', bgColor: Color(0xFFD97706), bgColor2: Color(0xFF78350F)),
    DeckBrandPreset(id: 'clip', label: 'Clipe 9:16', bgColor: Color(0xFFE11D48), bgColor2: Color(0xFF881337)),
    DeckBrandPreset(id: 'clap', label: 'Aplausos', bgColor: Color(0xFF0D9488), bgColor2: Color(0xFF115E59)),
    DeckBrandPreset(id: 'horn', label: 'Buzina MLG', bgColor: Color(0xFFEA580C), bgColor2: Color(0xFF9A3412)),
    DeckBrandPreset(id: 'wheel', label: 'Roleta 3D', bgColor: Color(0xFF7C3AED), bgColor2: Color(0xFF4C1D95)),
    DeckBrandPreset(id: 'trophy', label: 'Contador', bgColor: Color(0xFF2563EB), bgColor2: Color(0xFF1E3A8A)),
    DeckBrandPreset(id: 'vip', label: 'Coroa VIP', bgColor: Color(0xFFCA8A04), bgColor2: Color(0xFF713F12)),
  ];

  static DeckBrandPreset getPreset(String id) {
    return presets.firstWhere(
      (p) => p.id == id,
      orElse: () => const DeckBrandPreset(id: 'obs', label: 'Stream Deck', bgColor: Color(0xFF1E78FF), bgColor2: Color(0xFF0F172A)),
    );
  }

  static Widget buildBrandVectorGraphic(String id, double size, {IconData? fallbackIcon}) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _BrandVectorPainter(id: id, fallbackIcon: fallbackIcon),
      ),
    );
  }
}

class _BrandVectorPainter extends CustomPainter {
  final String id;
  final IconData? fallbackIcon;

  _BrandVectorPainter({required this.id, this.fallbackIcon});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;
    final whiteFill = Paint()..color = Colors.white..style = PaintingStyle.fill;
    final whiteStroke = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w * 0.09).clamp(2.0, 5.0)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (id) {
      case 'youtube':
        final rrect = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(cx, cy), width: w * 0.86, height: h * 0.62), Radius.circular(w * 0.16));
        canvas.drawRRect(rrect, whiteFill);
        final tri = Path()
          ..moveTo(cx - w * 0.11, cy - h * 0.14)
          ..lineTo(cx + w * 0.18, cy)
          ..lineTo(cx - w * 0.11, cy + h * 0.14)
          ..close();
        canvas.drawPath(tri, Paint()..color = const Color(0xFFFF0000)..style = PaintingStyle.fill);
        break;

      case 'twitch':
        final box = Path()
          ..moveTo(w * 0.22, h * 0.16)
          ..lineTo(w * 0.82, h * 0.16)
          ..lineTo(w * 0.82, h * 0.62)
          ..lineTo(w * 0.64, h * 0.80)
          ..lineTo(w * 0.48, h * 0.80)
          ..lineTo(w * 0.34, h * 0.92)
          ..lineTo(w * 0.34, h * 0.80)
          ..lineTo(w * 0.22, h * 0.80)
          ..close();
        canvas.drawPath(box, whiteFill);
        final eyePaint = Paint()..color = const Color(0xFF9146FF)..strokeWidth = (w * 0.08).clamp(2.0, 4.5)..strokeCap = StrokeCap.round;
        canvas.drawLine(Offset(w * 0.46, h * 0.34), Offset(w * 0.46, h * 0.52), eyePaint);
        canvas.drawLine(Offset(w * 0.64, h * 0.34), Offset(w * 0.64, h * 0.52), eyePaint);
        break;

      case 'spotify':
        canvas.drawCircle(Offset(cx, cy), w * 0.42, whiteFill);
        final arcPaint = Paint()
          ..color = const Color(0xFF1DB954)
          ..style = PaintingStyle.stroke
          ..strokeWidth = (w * 0.075).clamp(2.0, 4.2)
          ..strokeCap = StrokeCap.round;
        for (int i = 0; i < 3; i++) {
          final dy = -h * 0.11 + (i * h * 0.12);
          final span = w * (0.46 - i * 0.07);
          final p = Path()
            ..moveTo(cx - span / 2, cy + dy)
            ..quadraticBezierTo(cx, cy + dy - h * 0.08, cx + span / 2, cy + dy + h * 0.02);
          canvas.drawPath(p, arcPaint);
        }
        break;

      case 'discord':
        final head = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(cx, cy), width: w * 0.80, height: h * 0.58), Radius.circular(w * 0.22));
        canvas.drawRRect(head, whiteFill);
        final eye = Paint()..color = const Color(0xFF5865F2);
        canvas.drawCircle(Offset(cx - w * 0.16, cy + h * 0.02), w * 0.08, eye);
        canvas.drawCircle(Offset(cx + w * 0.16, cy + h * 0.02), w * 0.08, eye);
        break;

      case 'insta':
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(cx, cy), width: w * 0.76, height: h * 0.76), Radius.circular(w * 0.22)), whiteStroke);
        canvas.drawCircle(Offset(cx, cy), w * 0.18, whiteStroke);
        canvas.drawCircle(Offset(cx + w * 0.22, cy - h * 0.22), w * 0.045, whiteFill);
        break;

      case 'obs':
        canvas.drawCircle(Offset(cx, cy), w * 0.40, whiteStroke);
        for (int i = 0; i < 3; i++) {
          final a = (i * 120 - 90) * pi / 180;
          canvas.drawCircle(Offset(cx + cos(a) * w * 0.17, cy + sin(a) * h * 0.17), w * 0.14, whiteFill);
        }
        break;

      case 'tiktok':
        final note = Path()
          ..moveTo(cx + w * 0.06, h * 0.20)
          ..lineTo(cx + w * 0.06, h * 0.66)
          ..arcToPoint(Offset(cx - w * 0.20, h * 0.66), radius: Radius.circular(w * 0.14))
          ..arcToPoint(Offset(cx - w * 0.04, h * 0.52), radius: Radius.circular(w * 0.14));
        canvas.drawPath(note, whiteStroke);
        final hook = Path()
          ..moveTo(cx + w * 0.06, h * 0.22)
          ..quadraticBezierTo(cx + w * 0.14, h * 0.36, cx + w * 0.28, h * 0.36);
        canvas.drawPath(hook, whiteStroke);
        break;

      case 'ps':
      case 'pr':
      case 'ae':
        final txt = id == 'ps' ? 'Ps' : (id == 'pr' ? 'Pr' : 'Ae');
        final col = id == 'ps' ? const Color(0xFF38BDF8) : (id == 'pr' ? const Color(0xFFE879F9) : const Color(0xFFA5B4FC));
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(cx, cy), width: w * 0.84, height: h * 0.84), Radius.circular(w * 0.16)),
          Paint()..color = col..style = PaintingStyle.stroke..strokeWidth = (w * 0.07).clamp(2.0, 4.0),
        );
        final tp = TextPainter(
          text: TextSpan(text: txt, style: TextStyle(color: col, fontWeight: FontWeight.w900, fontSize: w * 0.44)),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(cx - tp.width / 2, cy - tp.height / 2));
        break;
      case 'steam':
        canvas.drawCircle(Offset(cx, cy), w * 0.42, whiteFill);
        final navy = Paint()..color = const Color(0xFF1B2838)..style = PaintingStyle.fill;
        final navyStroke = Paint()..color = const Color(0xFF1B2838)..strokeWidth = (w * 0.08).clamp(2.0, 4.5)..strokeCap = StrokeCap.round;
        canvas.drawCircle(Offset(cx + w * 0.14, cy - h * 0.12), w * 0.13, navy);
        canvas.drawCircle(Offset(cx + w * 0.14, cy - h * 0.12), w * 0.06, whiteFill);
        canvas.drawLine(Offset(cx - w * 0.26, cy + h * 0.06), Offset(cx - w * 0.02, cy + h * 0.16), navyStroke);
        canvas.drawLine(Offset(cx - w * 0.02, cy + h * 0.16), Offset(cx + w * 0.14, cy - h * 0.12), navyStroke);
        canvas.drawCircle(Offset(cx - w * 0.02, cy + h * 0.16), w * 0.09, navy);
        break;

      case 'whatsapp':
        canvas.drawCircle(Offset(cx, cy - h * 0.02), w * 0.38, whiteStroke);
        final tail = Path()
          ..moveTo(cx - w * 0.24, cy + h * 0.24)
          ..lineTo(cx - w * 0.34, cy + h * 0.36)
          ..lineTo(cx - w * 0.10, cy + h * 0.30);
        canvas.drawPath(tail, whiteStroke);
        break;

      case 'kick':
        final kPath = Path()
          ..moveTo(cx - w * 0.22, cy - h * 0.28)
          ..lineTo(cx - w * 0.22, cy + h * 0.28)
          ..moveTo(cx + w * 0.22, cy - h * 0.28)
          ..lineTo(cx - w * 0.18, cy)
          ..lineTo(cx + w * 0.22, cy + h * 0.28);
        canvas.drawPath(kPath, whiteStroke);
        break;

      default:
        final icon = fallbackIcon ?? Icons.bolt_rounded;
        final tp = TextPainter(
          text: TextSpan(
            text: String.fromCharCode(icon.codePoint),
            style: TextStyle(fontFamily: icon.fontFamily, package: icon.fontPackage, fontSize: w * 0.82, color: Colors.white),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(cx - tp.width / 2, cy - tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant _BrandVectorPainter oldDelegate) => oldDelegate.id != id;
}
