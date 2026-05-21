import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image/image.dart' as image_pkg;
import 'package:provider/provider.dart';

import '../core/app_data.dart';
import '../core/app_ui.dart';
import '../services/crop_service.dart';
import '../widgets/app_widgets.dart';
import '../widgets/zone_image_preview.dart';

class PhotoReviewScreen extends StatefulWidget {
  final String photoPath;
  final String? draftId;

  const PhotoReviewScreen({
    super.key,
    required this.photoPath,
    this.draftId,
  });

  @override
  State<PhotoReviewScreen> createState() => _PhotoReviewScreenState();
}

class _PhotoReviewScreenState extends State<PhotoReviewScreen> with TickerProviderStateMixin {
  final TransformationController _transformController = TransformationController();
  final GlobalKey _mediaKey = GlobalKey();

  DraftItem? _existingDraft;
  bool _isSaving = false;
  bool _isInSelectionMode = false;
  bool _isCapturing = false;
  Size _mediaContainerSize = Size.zero;

  String? _workingMediaPath;
  bool _isUsingCroppedMedia = false;
  Rect? _cropRectInImageCoords;

  late final AnimationController _resetAnimationController;

  @override
  void initState() {
    super.initState();
    _resetAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
    _transformController.addListener(_onTransformChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadDraft());
  }

  Future<void> _loadDraft() async {
    if (widget.draftId == null) return;
    final draft = await context.read<DraftProvider>().getDraftById(widget.draftId!);
    if (mounted) setState(() => _existingDraft = draft);
  }

  void _onTransformChanged() {
    final scale = _transformController.value.getMaxScaleOnAxis();
    final isNowInSelectionMode = scale > 1.05;
    if (_isInSelectionMode != isNowInSelectionMode) {
      setState(() => _isInSelectionMode = isNowInSelectionMode);
    }
  }

  String get _currentMediaPath => _workingMediaPath ?? widget.photoPath;

  @override
  void dispose() {
    _transformController.removeListener(_onTransformChanged);
    _transformController.dispose();
    _resetAnimationController.dispose();
    _cleanupTempCroppedFile();
    super.dispose();
  }

  Future<void> _cleanupTempCroppedFile() async {
    if (_workingMediaPath != null && _isUsingCroppedMedia) {
      try {
        final file = File(_workingMediaPath!);
        if (await file.exists()) await file.delete();
      } catch (_) {}
    }
  }

  void _openDetailsSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _DetailsSheet(
        photoPath: _currentMediaPath,
        originalPath: widget.photoPath,
        existingDraft: _existingDraft,
        cropRect: _cropRectInImageCoords,
        isUsingCropped: _isUsingCroppedMedia,
        croppedPath: _isUsingCroppedMedia ? _workingMediaPath : null,
        onSaveDraft: (draft) => _saveDraft(sheetContext, draft),
        onSaveFinal: (draft) => _saveFinal(sheetContext, draft),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: Text(_existingDraft != null ? 'Modifier la photo' : 'Aperçu photo'),
      ),
      body: Column(
        children: [
          Expanded(child: _buildMediaPreview()),
          _buildActionButtons(),
        ],
      ),
    );
  }

  Widget _buildMediaPreview() {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: LayoutBuilder(
          builder: (context, constraints) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && _mediaContainerSize != constraints.biggest) {
                setState(() => _mediaContainerSize = constraints.biggest);
              }
            });

            return Stack(
              fit: StackFit.expand,
              children: [
                GestureDetector(
                  onDoubleTap: _resetZoom,
                  child: InteractiveViewer(
                    transformationController: _transformController,
                    minScale: 1,
                    maxScale: 4,
                    panEnabled: true,
                    scaleEnabled: true,
                    boundaryMargin: const EdgeInsets.all(double.infinity),
                    child: RepaintBoundary(
                      key: _mediaKey,
                      child: Image.file(
                        File(widget.photoPath),
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Center(
                          child: Icon(Icons.broken_image_outlined, size: 48),
                        ),
                      ),
                    ),
                  ),
                ),
                if (_isInSelectionMode)
                  IgnorePointer(child: _buildSelectionOverlay()),
                if (!_isInSelectionMode && !_isSaving)
                  Positioned(
                    bottom: 12,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.pinch_rounded, color: Colors.white, size: 16),
                            SizedBox(width: 6),
                            Text(
                              'Pincez pour zoomer sur une zone',
                              style: TextStyle(color: Colors.white, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildSelectionOverlay() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        final selectionW = w * 0.7;
        final selectionH = h * 0.7;
        final left = (w - selectionW) / 2;
        final top = (h - selectionH) / 2;
        final rect = Rect.fromLTWH(left, top, selectionW, selectionH);

        return Stack(
          children: [
            CustomPaint(
              size: Size(w, h),
              painter: _SelectionOverlayPainter(selectionRect: rect),
            ),
            Positioned(
              left: left,
              top: top,
              width: selectionW,
              height: selectionH,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.primary, width: 2),
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            ..._cornerIndicators(left, top, selectionW, selectionH),
          ],
        );
      },
    );
  }

  List<Widget> _cornerIndicators(double left, double top, double width, double height) {
    Widget corner(double l, double t) => Positioned(
          left: l,
          top: t,
          child: Container(width: 20, height: 3, color: AppColors.primary),
        );
    Widget cornerV(double l, double t) => Positioned(
          left: l,
          top: t,
          child: Container(width: 3, height: 20, color: AppColors.primary),
        );

    return [
      corner(left - 2, top - 2),
      cornerV(left - 2, top - 2),
      corner(left + width - 18, top - 2),
      cornerV(left + width - 1, top - 2),
      corner(left - 2, top + height - 1),
      cornerV(left - 2, top + height - 18),
      corner(left + width - 18, top + height - 1),
      cornerV(left + width - 1, top + height - 18),
    ];
  }

  Widget _buildActionButtons() {
    if (_isInSelectionMode) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Ajustez la zone puis confirmez',
                style: TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isCapturing ? null : _resetZoom,
                      child: const Text('Annuler'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GradientButton(
                      text: _isCapturing ? 'Capture...' : 'Confirmer',
                      icon: Icons.check_rounded,
                      isLoading: _isCapturing,
                      onPressed: _isCapturing ? null : _confirmSelection,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GradientButton(
              text: _existingDraft != null ? 'Modifier les détails' : 'Créer les détails',
              icon: Icons.edit_note_rounded,
              onPressed: _isSaving ? null : _openDetailsSheet,
            ),
            if (_isUsingCroppedMedia) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: _isSaving
                    ? null
                    : () {
                        setState(() {
                          _workingMediaPath = null;
                          _isUsingCroppedMedia = false;
                          _cropRectInImageCoords = null;
                        });
                        _resetZoom();
                      },
                child: const Text('Recréer le détail'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _resetZoom() {
    final startMatrix = _transformController.value;
    final endMatrix = Matrix4.identity();
    _resetAnimationController.stop();
    _resetAnimationController.reset();
    final animation = CurvedAnimation(parent: _resetAnimationController, curve: Curves.easeOut);

    void updateTransform() {
      final t = animation.value;
      final interpolated = Matrix4.zero();
      for (var i = 0; i < 16; i++) {
        interpolated.storage[i] = startMatrix.storage[i] * (1 - t) + endMatrix.storage[i] * t;
      }
      _transformController.value = interpolated;
    }

    animation.addListener(updateTransform);
    _resetAnimationController.forward(from: 0).then((_) {
      animation.removeListener(updateTransform);
      _transformController.value = Matrix4.identity();
    });
  }

  Future<void> _confirmSelection() async {
    if (_isCapturing) return;
    setState(() => _isCapturing = true);
    try {
      final cropRect = _calculateCropRectForImage();
      if (cropRect == null) throw Exception('Zone invalide');

      final croppedPath = await CropService().cropImageManual(widget.photoPath, cropRect);
      if (croppedPath == null) throw Exception('Impossible de capturer la zone');

      setState(() {
        _cropRectInImageCoords = cropRect;
        _workingMediaPath = croppedPath;
        _isUsingCroppedMedia = true;
        _isCapturing = false;
      });
      _resetZoom();
      _openDetailsSheet();
    } catch (e) {
      if (mounted) {
        setState(() => _isCapturing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e')),
        );
      }
    }
  }

  Rect? _calculateCropRectForImage() {
    try {
      final file = File(widget.photoPath);
      if (!file.existsSync()) return null;

      final containerWidth = _mediaContainerSize.width;
      final containerHeight = _mediaContainerSize.height;
      if (containerWidth == 0 || containerHeight == 0) return null;

      final selectionWidth = containerWidth * 0.7;
      final selectionHeight = containerHeight * 0.7;
      final selectionLeft = (containerWidth - selectionWidth) / 2;
      final selectionTop = (containerHeight - selectionHeight) / 2;

      final decodedImage = image_pkg.decodeImage(file.readAsBytesSync());
      if (decodedImage == null) return null;

      final imageWidth = decodedImage.width.toDouble();
      final imageHeight = decodedImage.height.toDouble();
      final imageAspect = imageWidth / imageHeight;
      final containerAspect = containerWidth / containerHeight;

      double displayWidth;
      double displayHeight;
      double offsetX = 0;
      double offsetY = 0;

      if (imageAspect > containerAspect) {
        displayWidth = containerWidth;
        displayHeight = containerWidth / imageAspect;
        offsetY = (containerHeight - displayHeight) / 2;
      } else {
        displayHeight = containerHeight;
        displayWidth = containerHeight * imageAspect;
        offsetX = (containerWidth - displayWidth) / 2;
      }

      final imageScaleX = imageWidth / displayWidth;
      final imageScaleY = imageHeight / displayHeight;
      final sceneTopLeft = _transformController.toScene(Offset(selectionLeft, selectionTop));
      final sceneBottomRight = _transformController.toScene(
        Offset(selectionLeft + selectionWidth, selectionTop + selectionHeight),
      );

      final cropLeft = (sceneTopLeft.dx - offsetX) * imageScaleX;
      final cropTop = (sceneTopLeft.dy - offsetY) * imageScaleY;
      final cropWidth = (sceneBottomRight.dx - sceneTopLeft.dx) * imageScaleX;
      final cropHeight = (sceneBottomRight.dy - sceneTopLeft.dy) * imageScaleY;

      final clampedLeft = cropLeft.clamp(0.0, imageWidth - 1);
      final clampedTop = cropTop.clamp(0.0, imageHeight - 1);
      final clampedWidth = cropWidth.clamp(1.0, imageWidth - clampedLeft);
      final clampedHeight = cropHeight.clamp(1.0, imageHeight - clampedTop);

      return Rect.fromLTWH(clampedLeft, clampedTop, clampedWidth, clampedHeight);
    } catch (_) {
      return null;
    }
  }

  Future<_PersistedMedia> _persistMedia(_DraftFormData data, {required String folder, required String prefix}) async {
    if (data.hasZone &&
        data.cropRect != null &&
        data.originalPath != null &&
        data.croppedPath != null) {
      final compositeTemp = await CropService().generateCompositeImage(
        originalPath: data.originalPath!,
        croppedPath: data.croppedPath!,
        cropRect: data.cropRect!,
        qualityStatus: data.qualityStatus,
        description: data.description,
        referenceName: data.componentName,
        createdAt: DateTime.now(),
      );
      if (compositeTemp == null) {
        throw Exception('Impossible de générer l\'image avec la zone et la flèche');
      }

      final displayPath = await ManagedFileStorage.copyImage(
        compositeTemp,
        folder: folder,
        prefix: '${prefix}_composite',
      );
      final originalPath = await ManagedFileStorage.copyImage(
        data.originalPath!,
        folder: folder,
        prefix: '${prefix}_original',
      );
      final detailPath = await ManagedFileStorage.copyImage(
        data.croppedPath!,
        folder: folder,
        prefix: '${prefix}_detail',
      );

      return _PersistedMedia(
        displayPath: displayPath,
        hasZonePreview: true,
        originalFilePath: originalPath,
        detailFilePath: detailPath,
        cropRect: data.cropRect!,
      );
    }

    final displayPath = await ManagedFileStorage.copyImage(
      _currentMediaPath,
      folder: folder,
      prefix: prefix,
    );
    return _PersistedMedia(displayPath: displayPath);
  }

  Future<void> _removeReplacedDraftFiles(_PersistedMedia media) async {
    final draft = _existingDraft;
    if (draft == null) return;
    if (draft.filePath != media.displayPath) {
      await ManagedFileStorage.deleteIfExists(draft.filePath);
    }
    if (draft.originalFilePath != null && draft.originalFilePath != media.originalFilePath) {
      await ManagedFileStorage.deleteIfExists(draft.originalFilePath!);
    }
    if (draft.detailFilePath != null && draft.detailFilePath != media.detailFilePath) {
      await ManagedFileStorage.deleteIfExists(draft.detailFilePath!);
    }
  }

  Future<void> _saveDraft(BuildContext sheetContext, _DraftFormData data) async {
    Navigator.pop(sheetContext);
    setState(() => _isSaving = true);
    try {
      final now = DateTime.now();
      final media = await _persistMedia(data, folder: 'drafts', prefix: 'draft');
      await _removeReplacedDraftFiles(media);

      final draft = DraftItem(
        id: _existingDraft?.id ?? now.microsecondsSinceEpoch.toString(),
        filePath: media.displayPath,
        componentId: data.componentId,
        componentName: data.componentName,
        description: data.description,
        qualityStatus: data.qualityStatus,
        createdAt: _existingDraft?.createdAt ?? now,
        updatedAt: now,
        hasZonePreview: media.hasZonePreview,
        originalFilePath: media.originalFilePath,
        detailFilePath: media.detailFilePath,
        cropLeft: media.cropRect?.left,
        cropTop: media.cropRect?.top,
        cropWidth: media.cropRect?.width,
        cropHeight: media.cropRect?.height,
      );
      await context.read<DraftProvider>().saveDraft(draft);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Brouillon sauvegardé')),
      );
      _returnToHomeSection(AppRoutes.brouillon);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _saveFinal(BuildContext sheetContext, _DraftFormData data) async {
    if (data.componentId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez sélectionner un composant')),
      );
      return;
    }

    Navigator.pop(sheetContext);
    setState(() => _isSaving = true);
    try {
      final component = context.read<ComponentProvider>().byId(data.componentId!);
      if (component == null) throw Exception('Composant introuvable');

      final media = await _persistMedia(data, folder: 'photos', prefix: 'photo');

      final user = context.read<AuthProvider>().currentUser;
      final photo = PhotoRecord(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        filePath: media.displayPath,
        componentId: component.id,
        componentName: component.name,
        description: data.description ?? '',
        qualityStatus: data.qualityStatus,
        createdAt: DateTime.now(),
        createdBy: user?.email ?? '',
        createdById: user?.id ?? '',
        hasZonePreview: media.hasZonePreview,
        originalFilePath: media.originalFilePath,
        detailFilePath: media.detailFilePath,
        cropLeft: media.cropRect?.left,
        cropTop: media.cropRect?.top,
        cropWidth: media.cropRect?.width,
        cropHeight: media.cropRect?.height,
      );

      await context.read<PhotoProvider>().addPhoto(photo);
      if (_existingDraft != null) {
        await context.read<DraftProvider>().deleteDraft(_existingDraft!);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Photo finalisée avec succès')),
      );
      _returnToHomeSection(AppRoutes.takenPhotos);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _returnToHomeSection(String route) {
    Navigator.of(context).pushNamedAndRemoveUntil(
      route,
      (existingRoute) => existingRoute.settings.name == AppRoutes.home,
    );
  }
}

class _DraftFormData {
  final String? componentId;
  final String? componentName;
  final String? description;
  final int qualityStatus;
  final bool hasZone;
  final Rect? cropRect;
  final String? originalPath;
  final String? croppedPath;

  const _DraftFormData({
    this.componentId,
    this.componentName,
    this.description,
    required this.qualityStatus,
    this.hasZone = false,
    this.cropRect,
    this.originalPath,
    this.croppedPath,
  });
}

class _PersistedMedia {
  final String displayPath;
  final bool hasZonePreview;
  final String? originalFilePath;
  final String? detailFilePath;
  final Rect? cropRect;

  const _PersistedMedia({
    required this.displayPath,
    this.hasZonePreview = false,
    this.originalFilePath,
    this.detailFilePath,
    this.cropRect,
  });
}

class _DetailsSheet extends StatefulWidget {
  final String photoPath;
  final String originalPath;
  final DraftItem? existingDraft;
  final Rect? cropRect;
  final bool isUsingCropped;
  final String? croppedPath;
  final Future<void> Function(_DraftFormData) onSaveDraft;
  final Future<void> Function(_DraftFormData) onSaveFinal;

  const _DetailsSheet({
    required this.photoPath,
    required this.originalPath,
    this.existingDraft,
    this.cropRect,
    required this.isUsingCropped,
    this.croppedPath,
    required this.onSaveDraft,
    required this.onSaveFinal,
  });

  @override
  State<_DetailsSheet> createState() => _DetailsSheetState();
}

class _DetailsSheetState extends State<_DetailsSheet> {
  final _descriptionController = TextEditingController();
  String? _selectedComponentId;
  int _qualityStatus = 4;

  @override
  void initState() {
    super.initState();
    _selectedComponentId = widget.existingDraft?.componentId;
    final savedQuality = widget.existingDraft?.qualityStatus;
    _qualityStatus = savedQuality == 5 ? 5 : 4;
    _descriptionController.text = widget.existingDraft?.description ?? '';
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ComponentProvider>().loadComponents();
    });
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  _DraftFormData _formData() {
    final components = context.read<ComponentProvider>();
    final selected = _selectedComponentId == null ? null : components.byId(_selectedComponentId!);
    final description = _descriptionController.text.trim();
    return _DraftFormData(
      componentId: selected?.id,
      componentName: selected?.name,
      description: description.isEmpty ? null : description,
      qualityStatus: _qualityStatus,
      hasZone: widget.isUsingCropped && widget.cropRect != null,
      cropRect: widget.cropRect,
      originalPath: widget.originalPath,
      croppedPath: widget.croppedPath,
    );
  }

  @override
  Widget build(BuildContext context) {
    final components = context.watch<ComponentProvider>().components;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: DraggableScrollableSheet(
        initialChildSize: 0.88,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (context, scrollController) {
          return Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: ListView(
              controller: scrollController,
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Détails de la photo',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 16),
                if (widget.isUsingCropped &&
                    widget.cropRect != null &&
                    widget.croppedPath != null)
                  ZoneImagePreview(
                    originalImagePath: widget.originalPath,
                    croppedImagePath: widget.croppedPath!,
                    cropRect: widget.cropRect!,
                    qualityStatus: _qualityStatus,
                  )
                else
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.file(
                      File(widget.photoPath),
                      height: 180,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                const SizedBox(height: 20),
                const Text('Composant', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  key: ValueKey(_selectedComponentId ?? 'none'),
                  initialValue: components.any((c) => c.id == _selectedComponentId)
                      ? _selectedComponentId
                      : null,
                  hint: const Text('Sélectionner un composant'),
                  items: components
                      .map((c) => DropdownMenuItem(value: c.id, child: Text(c.name)))
                      .toList(),
                  onChanged: (value) => setState(() => _selectedComponentId = value),
                ),
                const SizedBox(height: 16),
                AppTextField(
                  label: 'Description',
                  hint: 'Ajouter une description...',
                  controller: _descriptionController,
                  maxLines: 3,
                  prefixIcon: Icons.notes_rounded,
                ),
                const SizedBox(height: 16),
                const Text('Qualité', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [
                    _QualityChip(
                      label: 'Bonne',
                      value: 4,
                      groupValue: _qualityStatus,
                      color: AppColors.success,
                      onTap: () => setState(() => _qualityStatus = 4),
                    ),
                    _QualityChip(
                      label: 'Mauvaise',
                      value: 5,
                      groupValue: _qualityStatus,
                      color: AppColors.error,
                      onTap: () => setState(() => _qualityStatus = 5),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => widget.onSaveDraft(_formData()),
                        child: const Text('Brouillon'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: GradientButton(
                        text: 'Finaliser',
                        icon: Icons.check_circle_outline_rounded,
                        onPressed: () => widget.onSaveFinal(_formData()),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _QualityChip extends StatelessWidget {
  final String label;
  final int value;
  final int groupValue;
  final Color color;
  final VoidCallback onTap;

  const _QualityChip({
    required this.label,
    required this.value,
    required this.groupValue,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final selected = value == groupValue;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: color,
      labelStyle: TextStyle(color: selected ? Colors.white : color),
      backgroundColor: color.withValues(alpha: 0.12),
    );
  }
}

class _SelectionOverlayPainter extends CustomPainter {
  final Rect selectionRect;

  _SelectionOverlayPainter({required this.selectionRect});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.black.withValues(alpha: 0.5)
      ..style = PaintingStyle.fill;
    final path = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addRRect(RRect.fromRectAndRadius(selectionRect, const Radius.circular(8)))
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_SelectionOverlayPainter oldDelegate) =>
      selectionRect != oldDelegate.selectionRect;
}
