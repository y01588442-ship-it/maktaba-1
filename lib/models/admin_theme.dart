import 'package:flutter/material.dart';

/// هوية الأخضر الغابي العميق والذهب الرملي (Deep Forest Green & Sand Gold) — مكتبة الطلبة
class AdminColors {
  static const Color bg = Color(0xFF0D1914); // أخضر غابي صنوبري داكن
  static const Color bgDeep = Color(0xFF09130F); // ظل غابي عميق للشريط العلوي
  static const Color glass = Color(0xFF15261F); // بطاقات زيتونية مخملية
  static const Color glassLight = Color(0xFF1C3229); // سطح مرتفع / قوائم منسدلة
  static const Color border = Color(0xFF2B4639); // حدود صنوبرية ناعمة
  static const Color gold = Color(0xFFE2C799); // ذهب رملي دافئ
  static const Color champagne = Color(0xFFF3E5C8); // شامبانيا رملية للعناوين
  static const Color emerald = Color(0xFF3FA37C); // أخضر نباتي هادئ
  static const Color emeraldGlow = Color(0xFF6EE7B7); // نعناعي مضيء للمؤشرات الموجبة
  static const Color ink = Color(0xFFF2F4F1); // أبيض دافئ للنصوص
  static const Color muted = Color(0xFF9CB0A6); // رمادي عشبي للنصوص الثانوية
  static const Color danger = Color(0xFFE87C64); // مرجاني هادئ للتنبيهات والبلاغات
  static const Color warning = Color(0xFFE5B567); // كهرماني رملي
}

class AdminConst {
  static const String appName = 'مكتبة الطلبة';
  static const String subtitle = 'لوحة التحكم التنفيذية';
  static const String appVersion = '1.1.0';
  static const String adminPin = '11223366';
  static const String telegramUrl = 'https://t.me/librarynurs';
  static const String telegramHandle = '@librarynurs';
  static const String footerCredit = 'تصميم وتطوير التطبيق من قبل فريق مختص';

  // Firebase Project: nurs-study
  static const String firebaseApiKey = 'AIzaSyBIixgiK8cTSI1ltI6VrrM5nLcJIdno-nM';
  static const String firebaseAuthDomain = 'nurs-study.firebaseapp.com';
  static const String firebaseProjectId = 'nurs-study';
  static const String firebaseStorageBucket = 'nurs-study.firebasestorage.app';
  static const String firebaseSenderId = '644479134108';
  static const String firebaseAppId = '1:644479134108:web:af1359e12126b617fd8059';
}

/// بطاقة زيتونية مخملية أنيقة بحدود ذهب رملي دقيقة
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final BorderRadiusGeometry borderRadius;
  final Color? borderColor;
  final Color? color;
  final VoidCallback? onTap;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.borderRadius = const BorderRadius.all(Radius.circular(20)),
    this.borderColor,
    this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final content = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? AdminColors.glass.withOpacity(0.95),
        borderRadius: borderRadius,
        border: Border.all(color: borderColor ?? AdminColors.gold.withOpacity(0.32), width: 1.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.32),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      borderRadius: borderRadius,
      child: InkWell(borderRadius: borderRadius as BorderRadius, onTap: onTap, child: content),
    );
  }
}

/// رسم خط بياني مصغّر مضيء داخل بطاقات الإحصاءات
class MiniSparkline extends StatelessWidget {
  final List<double> points;
  final Color color;
  final double height;

  const MiniSparkline({super.key, required this.points, required this.color, this.height = 28});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(painter: _SparkPainter(points: points, color: color)),
    );
  }
}

class _SparkPainter extends CustomPainter {
  final List<double> points;
  final Color color;
  _SparkPainter({required this.points, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final minV = points.reduce((a, b) => a < b ? a : b);
    final maxV = points.reduce((a, b) => a > b ? a : b);
    final span = (maxV - minV) == 0 ? 1.0 : (maxV - minV);

    final path = Path();
    for (int i = 0; i < points.length; i++) {
      final x = (i / (points.length - 1)) * size.width;
      final y = size.height - ((points[i] - minV) / span) * (size.height - 6) - 3;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        final px = ((i - 1) / (points.length - 1)) * size.width;
        final py = size.height - ((points[i - 1] - minV) / span) * (size.height - 6) - 3;
        path.cubicTo((px + x) / 2, py, (px + x) / 2, y, x, y);
      }
    }
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, paint);

    // نقطة مضيئة عند آخر قيمة
    final lastX = size.width;
    final lastY = size.height - ((points.last - minV) / span) * (size.height - 6) - 3;
    canvas.drawCircle(Offset(lastX, lastY), 3.4, Paint()..color = color);
    canvas.drawCircle(Offset(lastX, lastY), 6.5, Paint()..color = color.withOpacity(0.28));
  }

  @override
  bool shouldRepaint(covariant _SparkPainter oldDelegate) =>
      oldDelegate.points != points || oldDelegate.color != color;
}
