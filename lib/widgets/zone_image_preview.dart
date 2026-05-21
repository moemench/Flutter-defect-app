import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../core/app_ui.dart';

class ZoneImagePreview extends StatefulWidget {
  final String originalImagePath;
  final String croppedImagePath;
  final Rect cropRect;
  final int qualityStatus;

  const ZoneImagePreview({
    super.key,
    required this.originalImagePath,
    required this.croppedImagePath,
    required this.cropRect,
    this.qualityStatus = 4,
  });

  @override
  State<ZoneImagePreview> createState() => _ZoneImagePreviewState();
}

class _ZoneImagePreviewState extends State<ZoneImagePreview> {
  ui.Image? _originalImage;
  ui.Image? _croppedImage;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadImages();
  }

  Future<void> _loadImages() async {
    try {
      final originalFile = File(widget.originalImagePath);
      final croppedFile = File(widget.croppedImagePath);
      if (!await originalFile.exists() || !await croppedFile.exists()) {
        if (mounted) setState(() => _isLoading = false);
        return;
      }

      final originalCodec = await ui.instantiateImageCodec(await originalFile.readAsBytes());
      final croppedCodec = await ui.instantiateImageCodec(await croppedFile.readAsBytes());
      final originalFrame = await originalCodec.getNextFrame();
      final croppedFrame = await croppedCodec.getNextFrame();

      if (mounted) {
        setState(() {
          _originalImage = originalFrame.image;
          _croppedImage = croppedFrame.image;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _originalImage?.dispose();
    _croppedImage?.dispose();
    super.dispose();
  }

  Color _qualityColor() {
    switch (widget.qualityStatus) {
      case 5:
        return AppColors.error;
      case 4:
      default:
        return AppColors.success;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const SizedBox(
        height: 140,
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    if (_originalImage == null || _croppedImage == null) {
      return const SizedBox.shrink();
    }

    return SizedBox(
      height: 140,
      child: LayoutBuilder(
        builder: (context, constraints) {
          const spacing = 16.0;
          const borderWidth = 4.0;
          const originalRatio = 0.22;
          const croppedRatio = 0.78;

          final availableWidth = constraints.maxWidth;
          final availableHeight = constraints.maxHeight;
          final originalWidth = (availableWidth * originalRatio - spacing / 2).clamp(50.0, 100.0);
          final croppedWidth =
              (availableWidth * croppedRatio - spacing / 2 - borderWidth * 2).clamp(120.0, 400.0);

          final originalScale = _scale(
            _originalImage!.width.toDouble(),
            _originalImage!.height.toDouble(),
            originalWidth,
            availableHeight,
          );
          final croppedScale = _scale(
            _croppedImage!.width.toDouble(),
            _croppedImage!.height.toDouble(),
            croppedWidth,
            availableHeight - borderWidth * 2,
          );

          final scaledOriginalW = _originalImage!.width * originalScale;
          final scaledOriginalH = _originalImage!.height * originalScale;
          final scaledCroppedW = _croppedImage!.width * croppedScale;
          final scaledCroppedH = _croppedImage!.height * croppedScale;
          final originalTop = (availableHeight - scaledOriginalH) / 2;
          final croppedTop = (availableHeight - scaledCroppedH - borderWidth * 2) / 2 + borderWidth;
          final totalWidth = scaledOriginalW + spacing + scaledCroppedW + borderWidth * 2;
          final leftOffset = (availableWidth - totalWidth) / 2;
          final color = _qualityColor();

          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: leftOffset,
                top: originalTop,
                width: scaledOriginalW,
                height: scaledOriginalH,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: RawImage(image: _originalImage, fit: BoxFit.cover),
                ),
              ),
              Positioned(
                left: leftOffset + scaledOriginalW + spacing,
                top: croppedTop,
                width: scaledCroppedW + borderWidth * 2,
                height: scaledCroppedH + borderWidth * 2,
                child: Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: color, width: borderWidth),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: RawImage(
                      image: _croppedImage,
                      fit: BoxFit.cover,
                      width: scaledCroppedW,
                      height: scaledCroppedH,
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: CustomPaint(
                  painter: _PreviewArrowPainter(
                    cropRect: widget.cropRect,
                    originalScale: originalScale,
                    originalTop: originalTop,
                    scaledOriginalW: scaledOriginalW,
                    scaledCroppedW: scaledCroppedW,
                    scaledCroppedH: scaledCroppedH,
                    spacing: spacing,
                    borderWidth: borderWidth,
                    croppedTop: croppedTop,
                    leftOffset: leftOffset,
                    arrowColor: color,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  double _scale(double imgW, double imgH, double maxW, double maxH) {
    final scaleX = maxW / imgW;
    final scaleY = maxH / imgH;
    return scaleX < scaleY ? scaleX : scaleY;
  }
}

class _PreviewArrowPainter extends CustomPainter {
  final Rect cropRect;
  final double originalScale;
  final double originalTop;
  final double scaledOriginalW;
  final double scaledCroppedW;
  final double scaledCroppedH;
  final double spacing;
  final double borderWidth;
  final double croppedTop;
  final double leftOffset;
  final Color arrowColor;

  _PreviewArrowPainter({
    required this.cropRect,
    required this.originalScale,
    required this.originalTop,
    required this.scaledOriginalW,
    required this.scaledCroppedW,
    required this.scaledCroppedH,
    required this.spacing,
    required this.borderWidth,
    required this.croppedTop,
    required this.leftOffset,
    required this.arrowColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rectLeft = leftOffset + cropRect.left * originalScale;
    final rectTop = originalTop + cropRect.top * originalScale;
    final rectRight = leftOffset + cropRect.right * originalScale;
    final rectBottom = originalTop + cropRect.bottom * originalScale;
    final borderLeft = leftOffset + scaledOriginalW + spacing;
    final borderTop = croppedTop;
    final borderBottom = croppedTop + scaledCroppedH + borderWidth * 2;

    final paint = Paint()
      ..color = arrowColor
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    canvas.drawRect(Rect.fromLTRB(rectLeft, rectTop, rectRight, rectBottom), paint);

    final startX = rectRight;
    final startY = rectTop + (rectBottom - rectTop) / 2;
    final endX = borderLeft;
    final endY = borderTop + (borderBottom - borderTop) / 2;
    canvas.drawLine(Offset(startX, startY), Offset(endX, endY), paint);

    const arrowLength = 12.0;
    const arrowAngle = 0.5;
    final arrowDx = endX - startX;
    final arrowDy = endY - startY;
    final angle = (arrowDx == 0 && arrowDy == 0)
        ? 0.0
        : arrowDx == 0
            ? (arrowDy > 0 ? math.pi / 2 : -math.pi / 2)
            : math.atan2(arrowDy, arrowDx);

    final arrowPath = Path()
      ..moveTo(endX, endY)
      ..lineTo(
        endX - arrowLength * math.cos(angle - arrowAngle),
        endY - arrowLength * math.sin(angle - arrowAngle),
      )
      ..lineTo(
        endX - arrowLength * math.cos(angle + arrowAngle),
        endY - arrowLength * math.sin(angle + arrowAngle),
      )
      ..close();
    canvas.drawPath(arrowPath, Paint()..color = arrowColor..style = PaintingStyle.fill);
  }

  @override
  bool shouldRepaint(_PreviewArrowPainter oldDelegate) =>
      oldDelegate.cropRect != cropRect || oldDelegate.arrowColor != arrowColor;
}
