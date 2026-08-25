import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

class AuthScaffold extends StatelessWidget {
  const AuthScaffold({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.chrome,
      child: SafeArea(child: child),
    );
  }
}

class AuthIllustrationHeader extends StatelessWidget {
  const AuthIllustrationHeader({
    this.height = 300,
    this.showBack = false,
    this.onBack,
    this.centerChild,
    super.key,
  });

  final double height;
  final bool showBack;
  final VoidCallback? onBack;
  final Widget? centerChild;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(painter: _AuthHeaderPainter()),
          if (centerChild != null) Center(child: centerChild),
        ],
      ),
    );
  }
}

class AuthPanel extends StatelessWidget {
  const AuthPanel({
    required this.child,
    this.topOffset = 0,
    this.fillHeight = false,
    super.key,
  });

  final Widget child;
  final double topOffset;
  final bool fillHeight;

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: Offset(0, topOffset),
      child: Container(
        width: double.infinity,
        height: fillHeight ? double.infinity : null,
        padding: const EdgeInsets.fromLTRB(22, 28, 22, 24),
        decoration: BoxDecoration(
          color: AppColors.chrome,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border.all(color: AppColors.line, width: 0.4),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.28),
              blurRadius: 28,
              offset: const Offset(0, 18),
            ),
          ],
        ),
        child: fillHeight ? SingleChildScrollView(child: child) : child,
      ),
    );
  }
}

class BottomAuthCard extends StatelessWidget {
  const BottomAuthCard({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 28, 22, 22),
      decoration: const BoxDecoration(
        color: AppColors.chrome,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        border: Border(
          top: BorderSide(color: AppColors.line, width: 0.4),
          left: BorderSide(color: AppColors.line, width: 0.4),
          right: BorderSide(color: AppColors.line, width: 0.4),
        ),
      ),
      child: child,
    );
  }
}

class AuthTextField extends StatelessWidget {
  const AuthTextField({
    required this.label,
    required this.hint,
    this.controller,
    this.keyboardType,
    this.obscureText = false,
    this.errorText,
    super.key,
  });

  final String label;
  final String hint;
  final TextEditingController? controller;
  final TextInputType? keyboardType;
  final bool obscureText;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        errorText: errorText,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        labelStyle: const TextStyle(
          color: AppColors.muted,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
        hintStyle: const TextStyle(color: AppColors.muted, fontSize: 13),
        filled: true,
        fillColor: AppColors.chrome,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.line, width: 0.4),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.line, width: 0.4),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primary, width: 0.8),
        ),
      ),
    );
  }
}

class AuthPrimaryButton extends StatelessWidget {
  const AuthPrimaryButton({
    required this.label,
    required this.onPressed,
    this.loading = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.bg,
        minimumSize: const Size.fromHeight(54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: loading
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                color: AppColors.bg,
                strokeWidth: 2.2,
              ),
            )
          : Text(label, style: const TextStyle(fontWeight: FontWeight.w900)),
    );
  }
}

class AuthLinkRow extends StatelessWidget {
  const AuthLinkRow({
    required this.text,
    required this.actionText,
    required this.onTap,
    super.key,
  });

  final String text;
  final String actionText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          text,
          style: const TextStyle(color: AppColors.muted, fontSize: 12),
        ),
        TextButton(
          onPressed: onTap,
          child: Text(
            actionText,
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 12,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    );
  }
}

class _AuthHeaderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final base = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.chrome, Color(0xFF10131A)],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, base);

    final gridPaint = Paint()
      ..color = AppColors.line.withValues(alpha: 0.34)
      ..strokeWidth = 0.5;
    for (var x = 0.0; x <= size.width; x += size.width / 7) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (var y = size.height * 0.12; y <= size.height; y += size.height / 6) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final glowPath = Path()
      ..moveTo(0, size.height * 0.88)
      ..cubicTo(size.width * 0.28, size.height * 0.72, size.width * 0.36,
          size.height * 0.98, size.width * 0.56, size.height * 0.66)
      ..cubicTo(size.width * 0.76, size.height * 0.34, size.width * 0.84,
          size.height * 0.52, size.width, size.height * 0.22)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      glowPath,
      Paint()..color = AppColors.primary.withValues(alpha: 0.045),
    );

    final linePath = Path()
      ..moveTo(size.width * 0.04, size.height * 0.72)
      ..lineTo(size.width * 0.18, size.height * 0.62)
      ..lineTo(size.width * 0.30, size.height * 0.68)
      ..lineTo(size.width * 0.43, size.height * 0.49)
      ..lineTo(size.width * 0.55, size.height * 0.54)
      ..lineTo(size.width * 0.68, size.height * 0.34)
      ..lineTo(size.width * 0.82, size.height * 0.39)
      ..lineTo(size.width * 0.96, size.height * 0.22);
    canvas.drawPath(
      linePath,
      Paint()
        ..color = AppColors.primary.withValues(alpha: 0.72)
        ..strokeWidth = 2.2
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    final candleData = [
      (0.14, 0.54, 0.66, true),
      (0.24, 0.44, 0.60, true),
      (0.34, 0.48, 0.72, false),
      (0.46, 0.32, 0.52, true),
      (0.58, 0.38, 0.58, false),
      (0.70, 0.24, 0.45, true),
      (0.82, 0.30, 0.50, false),
    ];
    for (final (xFactor, topFactor, bottomFactor, up) in candleData) {
      final x = size.width * xFactor;
      final top = size.height * topFactor;
      final bottom = size.height * bottomFactor;
      final wickTop = top - size.height * 0.08;
      final wickBottom = bottom + size.height * 0.07;
      final color = up
          ? AppColors.green.withValues(alpha: 0.82)
          : AppColors.red.withValues(alpha: 0.70);
      final paint = Paint()..color = color;
      canvas.drawLine(
        Offset(x, wickTop),
        Offset(x, wickBottom),
        paint..strokeWidth = 1.1,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(x, (top + bottom) / 2),
            width: 12,
            height: bottom - top,
          ),
          const Radius.circular(2),
        ),
        Paint()..color = color,
      );
    }

    canvas.drawCircle(
      Offset(size.width * 0.08, size.height * 0.10),
      48,
      Paint()..color = Colors.black.withValues(alpha: 0.38),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
