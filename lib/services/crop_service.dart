import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

/// Layout for composite image (original + detail + connector).
class CompositeLayoutInfo {
  final int originalX;
  final int originalY;
  final int scaledOriginalWidth;
  final int scaledOriginalHeight;
  final double originalScale;
  final int croppedAreaX;
  final int croppedAreaY;
  final int scaledCroppedWidth;
  final int scaledCroppedHeight;
  final int borderWidth;
  final int totalWidth;
  final int totalHeight;
  final int headerHeight;
  final int footerHeight;
  final int padding;
  final int spacing;

  const CompositeLayoutInfo({
    required this.originalX,
    required this.originalY,
    required this.scaledOriginalWidth,
    required this.scaledOriginalHeight,
    required this.originalScale,
    required this.croppedAreaX,
    required this.croppedAreaY,
    required this.scaledCroppedWidth,
    required this.scaledCroppedHeight,
    required this.borderWidth,
    required this.totalWidth,
    required this.totalHeight,
    required this.headerHeight,
    required this.footerHeight,
    required this.padding,
    required this.spacing,
  });

  static CompositeLayoutInfo compute({
    required int origW,
    required int origH,
    required int cropW,
    required int cropH,
  }) {
    const padding = 20;
    const borderWidth = 8;
    const headerHeight = 50;
    const footerHeight = 40;
    const spacing = 16;
    const originalRatio = 0.4;
    const croppedRatio = 0.6;
    const contentHeight = 400;

    final availableOriginalWidth =
        ((contentHeight * 2 - spacing) * originalRatio).toInt() - padding;
    final availableCroppedWidth =
        ((contentHeight * 2 - spacing) * croppedRatio).toInt() - padding - borderWidth * 2;

    double calcScale(int iw, int ih, int mw, int mh) {
      final sx = mw / iw;
      final sy = mh / ih;
      return sx < sy ? sx : sy;
    }

    final origScale =
        calcScale(origW, origH, availableOriginalWidth, contentHeight - padding * 2);
    final scaledOrigW = (origW * origScale).toInt();
    final scaledOrigH = (origH * origScale).toInt();

    final cropScale =
        calcScale(cropW, cropH, availableCroppedWidth, contentHeight - padding * 2);
    final scaledCropW = (cropW * cropScale).toInt();
    final scaledCropH = (cropH * cropScale).toInt();

    final totalWidth =
        padding + scaledOrigW + spacing + borderWidth * 2 + scaledCropW + padding;
    final totalHeight = headerHeight +
        padding +
        (scaledOrigH > scaledCropH + borderWidth * 2
            ? scaledOrigH
            : scaledCropH + borderWidth * 2) +
        padding +
        footerHeight;

    final originalX = padding;
    final originalY = headerHeight +
        padding +
        ((totalHeight - headerHeight - footerHeight - padding * 2 - scaledOrigH) ~/ 2);

    final croppedAreaX = padding + scaledOrigW + spacing;
    final croppedAreaY = headerHeight +
        padding +
        ((totalHeight -
                headerHeight -
                footerHeight -
                padding * 2 -
                scaledCropH -
                borderWidth * 2) ~/
            2);

    return CompositeLayoutInfo(
      originalX: originalX,
      originalY: originalY,
      scaledOriginalWidth: scaledOrigW,
      scaledOriginalHeight: scaledOrigH,
      originalScale: origScale,
      croppedAreaX: croppedAreaX,
      croppedAreaY: croppedAreaY,
      scaledCroppedWidth: scaledCropW,
      scaledCroppedHeight: scaledCropH,
      borderWidth: borderWidth,
      totalWidth: totalWidth,
      totalHeight: totalHeight,
      headerHeight: headerHeight,
      footerHeight: footerHeight,
      padding: padding,
      spacing: spacing,
    );
  }
}

class CropService {
  static final CropService _instance = CropService._internal();
  factory CropService() => _instance;
  CropService._internal();

  Future<String?> cropImageManual(String sourcePath, Rect cropRect) async {
    try {
      final file = File(sourcePath);
      if (!await file.exists()) return null;

      final bytes = await file.readAsBytes();
      final image = img.decodeImage(bytes);
      if (image == null) return null;

      final x = cropRect.left.toInt().clamp(0, image.width - 1);
      final y = cropRect.top.toInt().clamp(0, image.height - 1);
      final width = cropRect.width.toInt().clamp(1, image.width - x);
      final height = cropRect.height.toInt().clamp(1, image.height - y);

      final cropped = img.copyCrop(image, x: x, y: y, width: width, height: height);
      final tempDir = await getTemporaryDirectory();
      final outputPath =
          '${tempDir.path}${Platform.pathSeparator}crop_${DateTime.now().millisecondsSinceEpoch}.png';
      await File(outputPath).writeAsBytes(img.encodePng(cropped));
      return outputPath;
    } catch (_) {
      return null;
    }
  }

  /// Builds a persisted composite: original + zone rectangle + arrow + detail + metadata.
  Future<String?> generateCompositeImage({
    required String originalPath,
    required String croppedPath,
    required Rect cropRect,
    required int qualityStatus,
    String? description,
    String? referenceName,
    DateTime? createdAt,
  }) async {
    try {
      final originalFile = File(originalPath);
      final croppedFile = File(croppedPath);
      if (!await originalFile.exists() || !await croppedFile.exists()) return null;

      final originalImage = img.decodeImage(await originalFile.readAsBytes());
      final croppedImage = img.decodeImage(await croppedFile.readAsBytes());
      if (originalImage == null || croppedImage == null) return null;

      final layout = CompositeLayoutInfo.compute(
        origW: originalImage.width,
        origH: originalImage.height,
        cropW: croppedImage.width,
        cropH: croppedImage.height,
      );

      final composite = img.Image(width: layout.totalWidth, height: layout.totalHeight);
      img.fill(composite, color: img.ColorRgb8(255, 255, 255));

      final borderColor = _qualityColor(qualityStatus);

      img.fillRect(
        composite,
        x1: 0,
        y1: 0,
        x2: layout.totalWidth,
        y2: layout.headerHeight,
        color: img.ColorRgb8(245, 245, 245),
      );
      img.fillRect(
        composite,
        x1: 0,
        y1: layout.totalHeight - layout.footerHeight,
        x2: layout.totalWidth,
        y2: layout.totalHeight,
        color: img.ColorRgb8(245, 245, 245),
      );

      final descText = description?.trim() ?? '';
      if (descText.isNotEmpty) {
        await _drawText(
          composite,
          descText,
          layout.totalWidth ~/ 2,
          layout.headerHeight ~/ 2 - 8,
          img.ColorRgb8(50, 50, 50),
          align: TextAlign.center,
          totalWidth: layout.totalWidth,
        );
      }

      final refText = 'Réf: ${referenceName ?? 'N/A'}';
      await _drawText(
        composite,
        refText,
        layout.padding,
        layout.totalHeight - layout.footerHeight + 12,
        img.ColorRgb8(80, 80, 80),
      );

      final date = createdAt ?? DateTime.now();
      final dateText = 'Créée: ${_formatDate(date)}';
      await _drawText(
        composite,
        dateText,
        layout.totalWidth - layout.padding,
        layout.totalHeight - layout.footerHeight + 12,
        img.ColorRgb8(80, 80, 80),
        align: TextAlign.right,
        totalWidth: layout.totalWidth,
      );

      img.fillRect(
        composite,
        x1: layout.croppedAreaX,
        y1: layout.croppedAreaY,
        x2: layout.croppedAreaX + layout.scaledCroppedWidth + layout.borderWidth * 2,
        y2: layout.croppedAreaY + layout.scaledCroppedHeight + layout.borderWidth * 2,
        color: borderColor,
      );

      final scaledOriginal = img.copyResize(
        originalImage,
        width: layout.scaledOriginalWidth,
        height: layout.scaledOriginalHeight,
        interpolation: img.Interpolation.linear,
      );
      img.compositeImage(composite, scaledOriginal, dstX: layout.originalX, dstY: layout.originalY);

      final scaledCropped = img.copyResize(
        croppedImage,
        width: layout.scaledCroppedWidth,
        height: layout.scaledCroppedHeight,
        interpolation: img.Interpolation.linear,
      );
      img.compositeImage(
        composite,
        scaledCropped,
        dstX: layout.croppedAreaX + layout.borderWidth,
        dstY: layout.croppedAreaY + layout.borderWidth,
      );

      _drawRectOutline(
        composite,
        layout.originalX,
        layout.originalY,
        layout.originalX + layout.scaledOriginalWidth,
        layout.originalY + layout.scaledOriginalHeight,
        img.ColorRgb8(200, 200, 200),
        2,
      );

      _drawConnector(composite, layout, cropRect, borderColor);

      final tempDir = await getTemporaryDirectory();
      final outputPath =
          '${tempDir.path}${Platform.pathSeparator}composite_${DateTime.now().millisecondsSinceEpoch}.png';
      await File(outputPath).writeAsBytes(img.encodePng(composite));
      return outputPath;
    } catch (_) {
      return null;
    }
  }

  void _drawConnector(
    img.Image canvas,
    CompositeLayoutInfo layout,
    Rect cropRect,
    img.ColorRgb8 color,
  ) {
    final scale = layout.originalScale;
    final rectLeft = layout.originalX + cropRect.left * scale;
    final rectTop = layout.originalY + cropRect.top * scale;
    final rectRight = layout.originalX + cropRect.right * scale;
    final rectBottom = layout.originalY + cropRect.bottom * scale;

    final cropCenterX = layout.originalX + (cropRect.left + cropRect.width / 2) * scale;
    final cropCenterY = layout.originalY + (cropRect.top + cropRect.height / 2) * scale;

    final borderLeft = layout.croppedAreaX.toDouble();
    final borderTop = layout.croppedAreaY.toDouble();
    final borderBottom = (layout.croppedAreaY + layout.scaledCroppedHeight + layout.borderWidth * 2)
        .toDouble();

    double arrowEndX = borderLeft;
    double arrowEndY;
    final aDx = borderLeft - cropCenterX;
    if (aDx.abs() > 0.001) {
      final slope = (layout.croppedAreaY + layout.borderWidth + layout.scaledCroppedHeight / 2 - cropCenterY) /
          aDx;
      arrowEndY = cropCenterY + slope * (borderLeft - cropCenterX);
      arrowEndY = arrowEndY.clamp(borderTop, borderBottom);
    } else {
      arrowEndY = cropCenterY.clamp(borderTop, borderBottom);
    }

    _drawRectOutline(
      canvas,
      rectLeft.round(),
      rectTop.round(),
      rectRight.round(),
      rectBottom.round(),
      color,
      2,
    );

    _drawLine(
      canvas,
      rectRight.round(),
      cropCenterY.round(),
      arrowEndX.round(),
      arrowEndY.round(),
      color,
      2,
    );

    _drawArrowHead(canvas, rectRight.round(), cropCenterY.round(), arrowEndX.round(), arrowEndY.round(), color);
  }

  void _drawArrowHead(
    img.Image canvas,
    int startX,
    int startY,
    int endX,
    int endY,
    img.ColorRgb8 color,
  ) {
    const arrowLen = 12.0;
    const arrowAngle = 0.45;
    final dx = endX - startX;
    final dy = endY - startY;
    final angle = (dx == 0 && dy == 0) ? 0.0 : math.atan2(dy.toDouble(), dx.toDouble());

    final x1 = endX - arrowLen * math.cos(angle - arrowAngle);
    final y1 = endY - arrowLen * math.sin(angle - arrowAngle);
    final x2 = endX - arrowLen * math.cos(angle + arrowAngle);
    final y2 = endY - arrowLen * math.sin(angle + arrowAngle);

    img.fillPolygon(
      canvas,
      vertices: [
        img.Point(endX, endY),
        img.Point(x1.round(), y1.round()),
        img.Point(x2.round(), y2.round()),
      ],
      color: color,
    );
  }

  void _drawLine(
    img.Image image,
    int x1,
    int y1,
    int x2,
    int y2,
    img.ColorRgb8 color,
    int thickness,
  ) {
    for (var t = 0; t < thickness; t++) {
      img.drawLine(image, x1: x1, y1: y1 + t, x2: x2, y2: y2 + t, color: color, thickness: 1);
    }
  }

  void _drawRectOutline(
    img.Image image,
    int x1,
    int y1,
    int x2,
    int y2,
    img.ColorRgb8 color,
    int thickness,
  ) {
    for (var t = 0; t < thickness; t++) {
      img.drawLine(image, x1: x1 + t, y1: y1 + t, x2: x2 - t, y2: y1 + t, color: color);
      img.drawLine(image, x1: x1 + t, y1: y2 - t, x2: x2 - t, y2: y2 - t, color: color);
      img.drawLine(image, x1: x1 + t, y1: y1 + t, x2: x1 + t, y2: y2 - t, color: color);
      img.drawLine(image, x1: x2 - t, y1: y1 + t, x2: x2 - t, y2: y2 - t, color: color);
    }
  }

  img.ColorRgb8 _qualityColor(int qualityStatus) {
    switch (qualityStatus) {
      case 5:
        return img.ColorRgb8(0xDC, 0x26, 0x26);
      case 4:
      default:
        return img.ColorRgb8(0x16, 0xA3, 0x4A);
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  Future<void> _drawText(
    img.Image composite,
    String text,
    int x,
    int y,
    img.ColorRgb8 color, {
    TextAlign align = TextAlign.left,
    int? totalWidth,
  }) async {
    try {
      const fontSize = 18.0;
      final builder = ui.ParagraphBuilder(
        ui.ParagraphStyle(
          fontSize: fontSize,
          textAlign: align,
        ),
      );
      builder.pushStyle(ui.TextStyle(color: ui.Color.fromARGB(255, color.r.toInt(), color.g.toInt(), color.b.toInt())));
      builder.addText(text);
      final paragraph = builder.build();
      final layoutWidth = (totalWidth ?? 800).toDouble();
      paragraph.layout(ui.ParagraphConstraints(width: layoutWidth));

      final textHeight = paragraph.height.ceil().clamp(1, 200);
      final textWidth = paragraph.maxIntrinsicWidth.ceil().clamp(1, 2000);
      final captureWidth = layoutWidth.ceil().clamp(1, composite.width);
      final captureHeight = textHeight;

      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      canvas.drawRect(
        ui.Rect.fromLTWH(0, 0, captureWidth.toDouble(), captureHeight.toDouble()),
        ui.Paint()..color = const ui.Color(0xFFF5F5F5),
      );
      canvas.drawParagraph(paragraph, ui.Offset.zero);
      final picture = recorder.endRecording();
      final textImage = await picture.toImage(captureWidth, captureHeight);
      final byteData = await textImage.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;

      var textImg = img.decodeImage(byteData.buffer.asUint8List());
      if (textImg == null) return;

      var dstX = x;
      if (align == TextAlign.center) {
        dstX = x - captureWidth ~/ 2;
      } else if (align == TextAlign.right) {
        final cropX = (captureWidth - textWidth).clamp(0, captureWidth - 1);
        textImg = img.copyCrop(textImg, x: cropX, y: 0, width: textWidth, height: captureHeight);
        dstX = x - textWidth;
      } else {
        textImg = img.copyCrop(textImg, x: 0, y: 0, width: textWidth.clamp(1, captureWidth), height: captureHeight);
      }

      dstX = dstX.clamp(0, composite.width - 1);
      final dstY = y.clamp(0, composite.height - 1);
      img.compositeImage(composite, textImg, dstX: dstX, dstY: dstY);
    } catch (_) {}
  }
}
