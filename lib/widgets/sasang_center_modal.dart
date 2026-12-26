import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/l10n/sasang_localizations.dart';
import '../core/theme/sasang_theme.dart';

/// Airy frosted-backdrop center modal used for blocking progress and
/// confirmation dialogs.
class SasangCenterModal extends StatelessWidget {
  const SasangCenterModal({
    required this.child,
    required this.semanticsLabel,
    super.key,
    this.cardKey,
  });

  final Widget child;
  final String semanticsLabel;
  final Key? cardKey;

  static TextStyle get titleStyle => SasangSemanticTypography.sectionTitle
      .copyWith(letterSpacing: -0.45, height: 1.3);

  static TextStyle get descriptionStyle => SasangSemanticTypography.supporting
      .copyWith(
        // sasang-design-exception: Medium 14sp weight keeps Korean modal copy crisp and balanced.
        fontSize: 14,
        fontWeight: FontWeight.w500,
        letterSpacing: -0.2,
        height: 1.48,
      );

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: ModalBarrier(
          key: const Key('sasang-center-modal-barrier'),
          dismissible: false,
          color: SasangSemanticColors.sheetScrim.withValues(alpha: .20),
        ),
      ),
      SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: SasangSemanticSpacing.pageInset,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 344),
              child: SizedBox(
                width: double.infinity,
                child: Semantics(
                  scopesRoute: true,
                  namesRoute: true,
                  explicitChildNodes: true,
                  label: semanticsLabel,
                  child: DecoratedBox(
                    key: cardKey,
                    decoration: BoxDecoration(
                      color: SasangSemanticColors.surface.withValues(alpha: .98),
                      borderRadius: SasangSemanticRadii.dialog,
                      border: Border.fromBorderSide(SasangBorders.subtle),
                      boxShadow: SasangElevation.modal,
                    ),
                    child: ClipRRect(
                      borderRadius: SasangSemanticRadii.dialog,
                      child: Material(
                        type: MaterialType.transparency,
                        child: child,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

enum SasangModalGraphicKind {
  exporting,
  backup,
  warning,
  logout,
  delete,
  emptyPlaces,
}

/// Bespoke animated vector illustration for Sasang modals and empty states
/// (no generic spinner or tinted circular icon badges).
class SasangModalGraphic extends StatefulWidget {
  const SasangModalGraphic({
    required this.kind,
    this.animate = true,
    super.key,
  });

  final SasangModalGraphicKind kind;
  final bool animate;

  @override
  State<SasangModalGraphic> createState() => _SasangModalGraphicState();
}

class _SasangModalGraphicState extends State<SasangModalGraphic>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    // sasang-design-exception: Ambient 2.4s floating loop for modal vector illustrations.
    duration: const Duration(milliseconds: 2400),
  );

  bool get _loops =>
      widget.animate &&
      (widget.kind == SasangModalGraphicKind.exporting ||
          widget.kind == SasangModalGraphicKind.backup);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant SasangModalGraphic oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.kind != widget.kind || oldWidget.animate != widget.animate) {
      _syncAnimation();
    }
  }

  void _syncAnimation() {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion || !_loops) {
      _controller.stop();
      _controller.value = 0.25;
      return;
    }
    if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = switch (widget.kind) {
      SasangModalGraphicKind.exporting => const Size(96, 72),
      SasangModalGraphicKind.backup => const Size(96, 76),
      SasangModalGraphicKind.warning => const Size(64, 58),
      SasangModalGraphicKind.logout => const Size(74, 64),
      SasangModalGraphicKind.delete => const Size(68, 64),
      SasangModalGraphicKind.emptyPlaces => const Size(124, 128),
    };
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => CustomPaint(
          size: size,
          painter: switch (widget.kind) {
            SasangModalGraphicKind.exporting => _PaperPlanePainter(
              t: _controller.value,
            ),
            SasangModalGraphicKind.backup => _BackupFolderPainter(
              t: _controller.value,
            ),
            SasangModalGraphicKind.warning => const _WarningTrianglePainter(),
            SasangModalGraphicKind.logout => const _LogoutDoorPainter(),
            SasangModalGraphicKind.delete => const _DeleteBinPainter(),
            SasangModalGraphicKind.emptyPlaces => const _EmptyPlacesMapPainter(),
          },
        ),
      ),
    );
  }
}

class _PaperPlanePainter extends CustomPainter {
  const _PaperPlanePainter({required this.t});

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final phase = t * 2 * math.pi;
    final dx = math.sin(phase) * 3.5;
    final dy = -math.cos(phase) * 3.0;
    final tilt = math.sin(phase) * 0.045;

    // Animated dashed flight trails behind the plane.
    final trailPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    final streakSpecs = [
      (start: const Offset(16, 62), len: 14.0, shift: 0.0),
      (start: const Offset(28, 66), len: 11.0, shift: 0.33),
      (start: const Offset(10, 50), len: 10.0, shift: 0.66),
    ];
    for (final s in streakSpecs) {
      final cycle = (t + s.shift) % 1.0;
      final slide = cycle * 8.0;
      final alpha = (math.sin(cycle * math.pi)).clamp(0.15, 0.55);
      // sasang-design-exception: Vector illustration wind trail tint harmonizing with Sasang blue.
      trailPaint.color = const Color(0xFF93C5FD).withValues(alpha: alpha);
      final p0 = Offset(s.start.dx - slide, s.start.dy + slide * 0.62);
      final p1 = Offset(p0.dx + s.len, p0.dy - s.len * 0.62);
      canvas.drawLine(p0, p1, trailPaint);
    }

    canvas.save();
    canvas.translate(size.width * 0.56 + dx, size.height * 0.44 + dy);
    canvas.rotate(tilt);

    // Origami paper airplane pointing upper-right.
    const nose = Offset(34, -22);
    const leftWingTip = Offset(-28, -2);
    const innerTop = Offset(-6, 6);
    const foldBottom = Offset(-4, 21);
    const rightWingTip = Offset(14, 17);

    // Top/left luminous wing
    final topWing = Path()
      ..moveTo(nose.dx, nose.dy)
      ..lineTo(leftWingTip.dx, leftWingTip.dy)
      ..lineTo(innerTop.dx, innerTop.dy)
      ..close();
    canvas.drawPath(
      topWing,
      Paint()
        // sasang-design-exception: Vector illustration sky-blue highlight wing.
        ..color = const Color(0xFF5AC2FF),
    );

    // Right main wing
    final rightWing = Path()
      ..moveTo(nose.dx, nose.dy)
      ..lineTo(innerTop.dx, innerTop.dy)
      ..lineTo(rightWingTip.dx, rightWingTip.dy)
      ..close();
    canvas.drawPath(
      rightWing,
      Paint()..color = SasangSemanticColors.accent,
    );

    // Center fold shadow
    final fold = Path()
      ..moveTo(nose.dx, nose.dy)
      ..lineTo(innerTop.dx, innerTop.dy)
      ..lineTo(foldBottom.dx, foldBottom.dy)
      ..close();
    canvas.drawPath(
      fold,
      Paint()
        // sasang-design-exception: Vector illustration inner fold shadow.
        ..color = const Color(0xFF0057C2),
    );

    // Lower fold underside
    final underside = Path()
      ..moveTo(foldBottom.dx, foldBottom.dy)
      ..lineTo(innerTop.dx + 4, innerTop.dy + 5)
      ..lineTo(rightWingTip.dx - 11, rightWingTip.dy - 3)
      ..close();
    canvas.drawPath(
      underside,
      Paint()
        // sasang-design-exception: Vector illustration lower crease tint.
        ..color = const Color(0xFF3B9EFF),
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PaperPlanePainter oldDelegate) =>
      oldDelegate.t != t;
}

class _BackupFolderPainter extends CustomPainter {
  const _BackupFolderPainter({required this.t});

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final phase = t * 2 * math.pi;
    final cardBobA = math.sin(phase) * 3.5;
    final cardBobB = math.sin(phase + 1.1) * 3.2;

    final cx = size.width / 2;

    // Subtle floating motion dots above the cards.
    final dotAlphaA = (0.3 + 0.45 * (0.5 + 0.5 * math.sin(phase))).clamp(0.0, 1.0);
    final dotAlphaB = (0.3 + 0.45 * (0.5 + 0.5 * math.cos(phase))).clamp(0.0, 1.0);
    canvas.drawCircle(
      Offset(cx - 32, 14 - cardBobA * 0.5),
      2.6,
      Paint()
        // sasang-design-exception: Vector illustration floating accent dot.
        ..color = const Color(0xFF60A5FA).withValues(alpha: dotAlphaA),
    );
    canvas.drawCircle(
      Offset(cx + 33, 18 - cardBobB * 0.5),
      2.2,
      Paint()
        // sasang-design-exception: Vector illustration floating accent dot.
        ..color = const Color(0xFF93C5FD).withValues(alpha: dotAlphaB),
    );

    // Back folder silhouette with tab.
    final backFolder = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - 33, 24, 28, 14),
          // sasang-design-exception: Vector illustration folder tab corner radius.
          const Radius.circular(6),
        ),
      )
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - 33, 29, 66, 40),
          // sasang-design-exception: Vector illustration folder body corner radius.
          const Radius.circular(11),
        ),
      );
    canvas.drawPath(
      backFolder,
      Paint()
        // sasang-design-exception: Vector illustration folder back plate.
        ..color = const Color(0xFF7EC4FF),
    );

    // Left travel photo card gently tucking into folder.
    canvas.save();
    canvas.translate(cx - 9, 27 + cardBobA);
    canvas.rotate(-0.15);
    _drawMiniPhotoCard(
      canvas,
      width: 28,
      height: 30,
      // sasang-design-exception: Vector illustration mini photo card sky tint.
      skyColor: const Color(0xFFDBEAFE),
      // sasang-design-exception: Vector illustration mini photo card hill tint.
      hillColor: const Color(0xFF60A5FA),
    );
    canvas.restore();

    // Right travel photo card gently tucking into folder.
    canvas.save();
    canvas.translate(cx + 12, 29 + cardBobB);
    canvas.rotate(0.13);
    _drawMiniPhotoCard(
      canvas,
      width: 28,
      height: 30,
      // sasang-design-exception: Vector illustration mini photo card warm tint.
      skyColor: const Color(0xFFFEF3C7),
      // sasang-design-exception: Vector illustration mini photo card ridge tint.
      hillColor: const Color(0xFF93C5FD),
    );
    canvas.restore();

    // Front folder pocket.
    final frontRect = Rect.fromLTWH(cx - 35, 36, 70, 35);
    final frontRRect = RRect.fromRectAndRadius(
      frontRect,
      // sasang-design-exception: Vector illustration front folder pocket corner radius.
      const Radius.circular(12),
    );
    canvas.drawRRect(
      frontRRect,
      Paint()..color = SasangSemanticColors.accent,
    );

    // Subtle top gloss highlight on front folder lip.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 25, 41, 50, 3),
        // sasang-design-exception: Vector illustration folder gloss highlight radius.
        const Radius.circular(2),
      ),
      Paint()..color = SasangSemanticColors.surface.withValues(alpha: .28),
    );
  }

  void _drawMiniPhotoCard(
    Canvas canvas, {
    required double width,
    required double height,
    required Color skyColor,
    required Color hillColor,
  }) {
    final outer = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: width, height: height),
      // sasang-design-exception: Vector illustration mini photo outer radius.
      const Radius.circular(5),
    );
    canvas.drawRRect(outer, Paint()..color = SasangSemanticColors.surface);
    canvas.drawRRect(
      outer,
      Paint()
        ..color = SasangSemanticColors.borderSubtle
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    final innerRect = Rect.fromCenter(
      center: const Offset(0, -1),
      width: width - 6,
      height: height - 9,
    );
    // sasang-design-exception: Vector illustration mini photo inner frame radius.
    final inner = RRect.fromRectAndRadius(innerRect, const Radius.circular(3));
    canvas.save();
    canvas.clipRRect(inner);
    canvas.drawRect(innerRect, Paint()..color = skyColor);
    final hill = Path()
      ..moveTo(innerRect.left, innerRect.bottom)
      ..lineTo(innerRect.left + innerRect.width * 0.35, innerRect.top + 8)
      ..lineTo(innerRect.left + innerRect.width * 0.7, innerRect.bottom - 3)
      ..lineTo(innerRect.right, innerRect.top + 11)
      ..lineTo(innerRect.right, innerRect.bottom)
      ..close();
    canvas.drawPath(hill, Paint()..color = hillColor);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BackupFolderPainter oldDelegate) =>
      oldDelegate.t != t;
}

class _WarningTrianglePainter extends CustomPainter {
  const _WarningTrianglePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Plush rounded equilateral triangle (inspired by clean iOS alert vectors).
    final top = Offset(w * 0.5, h * 0.08);
    final bottomRight = Offset(w * 0.92, h * 0.88);
    final bottomLeft = Offset(w * 0.08, h * 0.88);

    Offset lerp(Offset a, Offset b, double t) =>
        Offset(a.dx + (b.dx - a.dx) * t, a.dy + (b.dy - a.dy) * t);

    const corner = 0.16;
    final path = Path()
      ..moveTo(lerp(top, bottomRight, corner).dx, lerp(top, bottomRight, corner).dy)
      ..lineTo(lerp(top, bottomRight, 1 - corner).dx, lerp(top, bottomRight, 1 - corner).dy)
      ..quadraticBezierTo(
        bottomRight.dx,
        bottomRight.dy,
        lerp(bottomRight, bottomLeft, corner).dx,
        lerp(bottomRight, bottomLeft, corner).dy,
      )
      ..lineTo(lerp(bottomRight, bottomLeft, 1 - corner).dx, lerp(bottomRight, bottomLeft, 1 - corner).dy)
      ..quadraticBezierTo(
        bottomLeft.dx,
        bottomLeft.dy,
        lerp(bottomLeft, top, corner).dx,
        lerp(bottomLeft, top, corner).dy,
      )
      ..lineTo(lerp(bottomLeft, top, 1 - corner).dx, lerp(bottomLeft, top, 1 - corner).dy)
      ..quadraticBezierTo(
        top.dx,
        top.dy,
        lerp(top, bottomRight, corner).dx,
        lerp(top, bottomRight, corner).dy,
      )
      ..close();

    canvas.drawPath(
      path,
      Paint()
        // sasang-design-exception: Vector illustration friendly amber warning surface.
        ..color = const Color(0xFFFFC933),
    );

    final markPaint = Paint()
      // sasang-design-exception: Vector illustration high-contrast warm amber exclamation mark.
      ..color = const Color(0xFFB45309)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.2
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(w * 0.5, h * 0.36),
      Offset(w * 0.5, h * 0.58),
      markPaint,
    );
    canvas.drawCircle(
      Offset(w * 0.5, h * 0.72),
      2.6,
      Paint()
        // sasang-design-exception: Vector illustration high-contrast warm amber exclamation dot.
        ..color = const Color(0xFFB45309),
    );
  }

  @override
  bool shouldRepaint(covariant _WarningTrianglePainter oldDelegate) => false;
}

class _LogoutDoorPainter extends CustomPainter {
  const _LogoutDoorPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Rounded soft door frame on the left.
    final doorRect = Rect.fromLTWH(w * 0.14, h * 0.12, w * 0.48, h * 0.76);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        doorRect,
        // sasang-design-exception: Vector illustration door silhouette corner radius.
        const Radius.circular(12),
      ),
      Paint()
        // sasang-design-exception: Vector illustration soft blue door interior tint.
        ..color = const Color(0xFFDBEAFE),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.14, h * 0.12, w * 0.24, h * 0.76),
        // sasang-design-exception: Vector illustration left door panel corner radius.
        const Radius.circular(12),
      ),
      Paint()
        // sasang-design-exception: Vector illustration soft blue door accent panel.
        ..color = const Color(0xFF93C5FD),
    );

    // Subtle door handle dot.
    canvas.drawCircle(
      Offset(w * 0.29, h * 0.50),
      2.6,
      Paint()..color = SasangSemanticColors.surface,
    );

    // Crisp Sasang-blue exit arrow pointing right.
    final arrowPaint = Paint()
      ..color = SasangSemanticColors.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final midY = h * 0.50;
    canvas.drawLine(Offset(w * 0.44, midY), Offset(w * 0.84, midY), arrowPaint);
    final head = Path()
      ..moveTo(w * 0.70, h * 0.32)
      ..lineTo(w * 0.85, midY)
      ..lineTo(w * 0.70, h * 0.68);
    canvas.drawPath(head, arrowPaint);
  }

  @override
  bool shouldRepaint(covariant _LogoutDoorPainter oldDelegate) => false;
}

class _DeleteBinPainter extends CustomPainter {
  const _DeleteBinPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final h = size.height;

    // Slightly tilted rounded bin lid for lively clarity.
    canvas.save();
    canvas.translate(cx, h * 0.25);
    canvas.rotate(-0.10);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(0, -6), width: 16, height: 6),
        // sasang-design-exception: Vector illustration bin lid handle radius.
        const Radius.circular(3),
      ),
      Paint()
        // sasang-design-exception: Vector illustration soft coral lid handle tint.
        ..color = const Color(0xFFFF7A72),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: 46, height: 8),
        // sasang-design-exception: Vector illustration bin lid corner radius.
        const Radius.circular(4),
      ),
      Paint()..color = SasangSemanticColors.destructive,
    );
    canvas.restore();

    // Rounded bin body.
    final body = RRect.fromRectAndCorners(
      Rect.fromLTWH(cx - 19, h * 0.34, 38, h * 0.54),
      // sasang-design-exception: Vector illustration bin body top corner radius.
      topLeft: const Radius.circular(4),
      // sasang-design-exception: Vector illustration bin body top corner radius.
      topRight: const Radius.circular(4),
      // sasang-design-exception: Vector illustration bin body bottom corner radius.
      bottomLeft: const Radius.circular(11),
      // sasang-design-exception: Vector illustration bin body bottom corner radius.
      bottomRight: const Radius.circular(11),
    );
    canvas.drawRRect(
      body,
      Paint()
        // sasang-design-exception: Vector illustration coral-red bin body.
        ..color = const Color(0xFFFF4D43),
    );

    // Three clean vertical rib highlights inside the bin.
    final ribPaint = Paint()
      ..color = SasangSemanticColors.surface.withValues(alpha: .78)
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round;
    for (final dx in [-8.0, 0.0, 8.0]) {
      canvas.drawLine(
        Offset(cx + dx, h * 0.46),
        Offset(cx + dx, h * 0.74),
        ribPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DeleteBinPainter oldDelegate) => false;
}

class _EmptyPlacesMapPainter extends CustomPainter {
  const _EmptyPlacesMapPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final cardRect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2 - 2),
      width: 112,
      height: 116,
    );
    final cardRRect = RRect.fromRectAndRadius(
      cardRect,
      // sasang-design-exception: Vector illustration ghost card corner radius.
      const Radius.circular(16),
    );

    // Whisper-soft ambient shadow beneath the ghost card.
    canvas.drawRRect(
      cardRRect.shift(const Offset(0, 6)),
      Paint()
        // sasang-design-exception: Vector illustration soft ghost card shadow.
        ..color = const Color(0xFF18181B).withValues(alpha: .05)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );

    // Crisp white miniature card surface.
    canvas.drawRRect(cardRRect, Paint()..color = SasangSemanticColors.surface);
    canvas.drawRRect(
      cardRRect,
      Paint()
        ..color = SasangSemanticColors.borderSubtle
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );

    // Inner dashed photo slot.
    final photoRect = Rect.fromLTWH(
      cardRect.left + 8,
      cardRect.top + 8,
      cardRect.width - 16,
      70,
    );
    final photoRRect = RRect.fromRectAndRadius(
      photoRect,
      // sasang-design-exception: Vector illustration ghost photo slot corner radius.
      const Radius.circular(9),
    );
    canvas.drawRRect(
      photoRRect,
      Paint()..color = SasangSemanticColors.surfaceSubtle,
    );

    // Delicate dashed outline around the photo slot.
    final dashPath = Path()..addRRect(photoRRect);
    final dashPaint = Paint()
      // sasang-design-exception: Vector illustration subtle dashed slot border.
      ..color = const Color(0xFFD4D4D8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    for (final metric in dashPath.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = math.min(distance + 4.5, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), dashPaint);
        distance += 8.5;
      }
    }

    // Crisp single Sasang-blue location pin centered inside the photo slot.
    final pinCx = photoRect.center.dx;
    final pinCy = photoRect.center.dy - 2;
    final pinPath = Path()
      ..moveTo(pinCx, pinCy + 13)
      ..cubicTo(pinCx - 8.5, pinCy + 4.5, pinCx - 9, pinCy - 5, pinCx, pinCy - 9)
      ..cubicTo(pinCx + 9, pinCy - 5, pinCx + 8.5, pinCy + 4.5, pinCx, pinCy + 13)
      ..close();
    canvas.drawPath(pinPath, Paint()..color = SasangSemanticColors.accent);
    canvas.drawCircle(
      Offset(pinCx, pinCy - 0.8),
      3.0,
      Paint()..color = SasangSemanticColors.surface,
    );

    // Subtle skeleton caption lines below the photo slot.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cardRect.left + 11, photoRect.bottom + 9, 54, 5.5),
        // sasang-design-exception: Vector illustration skeleton bar pill radius.
        const Radius.circular(99),
      ),
      Paint()..color = SasangSemanticColors.disabledSurface,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cardRect.left + 11, photoRect.bottom + 19, 34, 4.5),
        // sasang-design-exception: Vector illustration skeleton bar pill radius.
        const Radius.circular(99),
      ),
      Paint()..color = SasangSemanticColors.surfaceSubtle,
    );
  }

  @override
  bool shouldRepaint(covariant _EmptyPlacesMapPainter oldDelegate) => false;
}

/// Sleek animated pill progress bar for blocking export and backup modals.
///
/// When [value] is null, renders a smooth gliding pill capsule inside the track.
/// When [value] is provided (0..1), draws a rounded fill with a subtle sheen
/// and crisp tabular percentage readout beside it.
class SasangProgressBar extends StatefulWidget {
  const SasangProgressBar({super.key, this.value, this.percentKey});

  final double? value;
  final Key? percentKey;

  @override
  State<SasangProgressBar> createState() => _SasangProgressBarState();
}

class _SasangProgressBarState extends State<SasangProgressBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    // sasang-design-exception: Ambient 1.6s glide and shimmer loop for progress bar.
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant SasangProgressBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncAnimation();
  }

  void _syncAnimation() {
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
      _controller.value = 0.35;
      return;
    }
    if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final progress = widget.value?.clamp(0.0, 1.0);
    final bar = RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => ClipRRect(
          borderRadius: SasangSemanticRadii.pill,
          child: SizedBox(
            height: SasangSemanticSpacing.small,
            width: double.infinity,
            child: CustomPaint(
              painter: _ProgressBarPainter(
                progress: progress,
                phase: _controller.value,
              ),
            ),
          ),
        ),
      ),
    );

    if (progress == null) return bar;

    return Row(
      children: [
        Expanded(child: bar),
        const SizedBox(width: SasangSemanticSpacing.medium),
        Text(
          '${(progress * 100).floor()}%',
          key: widget.percentKey,
          style: SasangSemanticTypography.groupLabel.copyWith(
            color: SasangSemanticColors.textPrimary,
            letterSpacing: -0.2,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _ProgressBarPainter extends CustomPainter {
  const _ProgressBarPainter({required this.progress, required this.phase});

  final double? progress;
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final fullRect = Offset.zero & size;
    final radius = Radius.circular(size.height / 2);

    canvas.drawRRect(
      RRect.fromRectAndRadius(fullRect, radius),
      Paint()..color = SasangSemanticColors.surfaceSubtle,
    );

    if (progress == null) {
      final capsuleWidth = size.width * 0.36;
      final travel = size.width - capsuleWidth;
      final eased = Curves.easeInOutCubic.transform(
        phase < 0.5 ? phase * 2 : (1 - phase) * 2,
      );
      final left = travel * eased;
      final rect = Rect.fromLTWH(left, 0, capsuleWidth, size.height);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, radius),
        Paint()
          ..shader = const LinearGradient(
            colors: [
              SasangSemanticColors.accent,
              // sasang-design-exception: Luminous sky-blue sheen on animated progress pill.
              Color(0xFF4EB3FF),
            ],
          ).createShader(rect),
      );
      return;
    }

    final fillWidth = (size.width * progress!).clamp(size.height, size.width);
    if (progress! <= 0) return;
    final fillRect = Rect.fromLTWH(0, 0, fillWidth, size.height);
    canvas.drawRRect(
      RRect.fromRectAndRadius(fillRect, radius),
      Paint()
        ..shader = const LinearGradient(
          colors: [
            SasangSemanticColors.accent,
            // sasang-design-exception: Luminous sky-blue tip on determinate progress fill.
            Color(0xFF38A1FF),
          ],
        ).createShader(fillRect),
    );

    // Subtle moving gloss highlight across filled portion.
    final sheenX = -fillWidth * 0.3 + (fillWidth * 1.6) * phase;
    final sheenRect = Rect.fromLTWH(sheenX, 0, fillWidth * 0.35, size.height);
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(fillRect, radius));
    canvas.drawRect(
      sheenRect,
      Paint()
        ..shader = LinearGradient(
          colors: [
            SasangSemanticColors.surface.withValues(alpha: 0),
            SasangSemanticColors.surface.withValues(alpha: .32),
            SasangSemanticColors.surface.withValues(alpha: 0),
          ],
        ).createShader(sheenRect),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ProgressBarPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.phase != phase;
}

/// Balanced pill button row (secondary neutral pill + primary solid pill) that
/// automatically stacks vertically at large accessibility text scales.
class SasangModalButtonRow extends StatelessWidget {
  const SasangModalButtonRow({
    required this.secondary,
    required this.primary,
    super.key,
    this.primaryFlex = 1,
    this.secondaryFlex = 1,
  });

  final Widget secondary;
  final Widget primary;
  final int secondaryFlex;
  final int primaryFlex;

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    if (textScale > 1.35) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(width: double.infinity, child: primary),
          const SizedBox(height: SasangSemanticSpacing.small),
          SizedBox(width: double.infinity, child: secondary),
        ],
      );
    }
    return Row(
      children: [
        Expanded(flex: secondaryFlex, child: secondary),
        const SizedBox(width: SasangSemanticSpacing.medium),
        Expanded(flex: primaryFlex, child: primary),
      ],
    );
  }
}

Future<bool> showSasangCenterConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
  bool destructive = false,
  SasangModalGraphicKind? graphic,
}) async =>
    await showGeneralDialog<bool>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.transparent,
      transitionDuration: MediaQuery.disableAnimationsOf(context)
          ? SasangMotion.reduced
          : SasangMotion.modalEnter,
      pageBuilder: (context, animation, secondaryAnimation) =>
          SasangCenterModal(
            key: const Key('sasang-center-confirm-dialog'),
            cardKey: const Key('sasang-center-confirm-card'),
            semanticsLabel: title,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                SasangSemanticSpacing.xLarge,
                SasangSemanticSpacing.xxLarge,
                SasangSemanticSpacing.xLarge,
                SasangSemanticSpacing.xLarge,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (graphic != null) ...[
                    SasangModalGraphic(kind: graphic, animate: false),
                    const SizedBox(height: SasangSemanticSpacing.sheet),
                  ],
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: SasangCenterModal.titleStyle,
                  ),
                  const SizedBox(height: SasangSemanticSpacing.small),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 268),
                    child: Text(
                      message,
                      textAlign: TextAlign.center,
                      style: SasangCenterModal.descriptionStyle,
                    ),
                  ),
                  const SizedBox(height: SasangSemanticSpacing.xLarge),
                  SasangModalButtonRow(
                    secondaryFlex: action.length > 5 ? 2 : 1,
                    primaryFlex: action.length > 5 ? 3 : 1,
                    secondary: SasangModalActionButton(
                      key: const Key('sasang-center-confirm-cancel'),
                      label: tr('취소'),
                      onPressed: () => Navigator.pop(context, false),
                    ),
                    primary: SasangModalActionButton(
                      key: const Key('sasang-center-confirm-action'),
                      label: action,
                      emphasized: true,
                      destructive: destructive,
                      onPressed: () => Navigator.pop(context, true),
                    ),
                  ),
                ],
              ),
            ),
          ),
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final reduceMotion = MediaQuery.disableAnimationsOf(context);
        final curved = CurvedAnimation(
          parent: animation,
          curve: SasangMotion.standardCurve,
          reverseCurve: SasangMotion.exitCurve,
        );
        if (reduceMotion) {
          return FadeTransition(opacity: curved, child: child);
        }
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: .96, end: 1).animate(curved),
            child: child,
          ),
        );
      },
    ) ??
    false;

class SasangModalActionButton extends StatelessWidget {
  const SasangModalActionButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.emphasized = false,
    this.destructive = false,
  });

  final String label;
  final VoidCallback onPressed;
  final bool emphasized;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final backgroundColor = destructive
        ? SasangSemanticColors.destructive
        : emphasized
        ? SasangSemanticColors.accent
        : SasangSemanticColors.surfaceSubtle;
    final foregroundColor = emphasized || destructive
        ? SasangSemanticColors.surface
        : SasangSemanticColors.textPrimary;
    // sasang-design-exception: Modal pill CTA keeps a balanced 48dp height.
    return SizedBox(
      height: 48,
      child: CupertinoButton(
        padding: const EdgeInsets.symmetric(
          horizontal: SasangSemanticSpacing.large,
        ),
        color: backgroundColor,
        borderRadius: SasangSemanticRadii.pill,
        onPressed: onPressed,
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: SasangSemanticTypography.button.copyWith(
            color: foregroundColor,
            letterSpacing: -0.2,
          ),
        ),
      ),
    );
  }
}

class SasangModalQuietButton extends StatelessWidget {
  const SasangModalQuietButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.emphasized = false,
  });

  final String label;
  final VoidCallback onPressed;
  final bool emphasized;

  @override
  Widget build(BuildContext context) =>
      // sasang-design-exception: 46dp soft pill button keeps modal cancel clean and airy.
      SizedBox(
        height: 46,
        child: CupertinoButton(
          padding: const EdgeInsets.symmetric(
            horizontal: SasangSemanticSpacing.large,
          ),
          color: SasangSemanticColors.surfaceSubtle,
          borderRadius: SasangSemanticRadii.pill,
          onPressed: onPressed,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: SasangSemanticTypography.button.copyWith(
              fontWeight: FontWeight.w600,
              letterSpacing: -0.2,
              color: emphasized
                  ? SasangSemanticColors.accentText
                  : SasangSemanticColors.textSecondary,
            ),
          ),
        ),
      );
}
