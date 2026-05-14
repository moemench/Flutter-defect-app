import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../core/app_data.dart';
import '../core/app_ui.dart';
import '../widgets/app_widgets.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..forward();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ComponentProvider>().loadComponents();
      context.read<DraftProvider>().loadDrafts();
      context.read<PhotoProvider>().loadPhotos();
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _logout() async {
    await context.read<AuthProvider>().signOut();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;
    final menuItems = [
      _MenuItem(
        icon: Icons.camera_alt_rounded,
        title: 'Take Photo',
        subtitle: 'Capturer une image',
        color: AppColors.primary,
        onTap: () => Navigator.pushNamed(context, AppRoutes.capture),
      ),
      _MenuItem(
        icon: Icons.drafts_rounded,
        title: 'Brouillon',
        subtitle: 'Photos en attente',
        color: AppColors.neutral,
        onTap: () => Navigator.pushNamed(context, AppRoutes.brouillon),
      ),
      _MenuItem(
        icon: Icons.add_box_outlined,
        title: 'Create Component',
        subtitle: 'Créer un composant',
        color: AppColors.warning,
        onTap: () => Navigator.pushNamed(context, AppRoutes.createComponent),
      ),
      _MenuItem(
        icon: Icons.photo_library_rounded,
        title: 'Taken Photos',
        subtitle: 'Photos finalisées',
        color: AppColors.success,
        onTap: () => Navigator.pushNamed(context, AppRoutes.takenPhotos),
      ),
    ];

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.verified_outlined,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                (user?.name ?? 'Utilisateur').toUpperCase(),
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                user?.email ?? '',
                                style: const TextStyle(color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: _logout,
                          icon: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.error.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.logout_rounded, color: AppColors.error),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const FirebasePendingBanner(),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
                  child: GridView.builder(
                    itemCount: menuItems.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      childAspectRatio: 0.95,
                    ),
                    itemBuilder: (context, index) {
                      final item = menuItems[index];
                      return AnimatedBuilder(
                        animation: _animationController,
                        builder: (context, _) {
                          final delay = index * 0.1;
                          final animationValue = Curves.easeOut.transform(
                            ((_animationController.value - delay) / (1 - delay)).clamp(0.0, 1.0),
                          );
                          return Transform.translate(
                            offset: Offset(0, 32 * (1 - animationValue)),
                            child: Opacity(
                              opacity: animationValue,
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: item.onTap,
                                  borderRadius: BorderRadius.circular(24),
                                  child: Container(
                                    padding: const EdgeInsets.all(22),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(24),
                                      boxShadow: [
                                        BoxShadow(
                                          color: item.color.withValues(alpha: 0.12),
                                          blurRadius: 24,
                                          offset: const Offset(0, 10),
                                        ),
                                      ],
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Container(
                                          width: 62,
                                          height: 62,
                                          decoration: BoxDecoration(
                                            color: item.color.withValues(alpha: 0.12),
                                            borderRadius: BorderRadius.circular(18),
                                          ),
                                          child: Icon(item.icon, color: item.color, size: 32),
                                        ),
                                        const Spacer(),
                                        Text(
                                          item.title,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          item.subtitle,
                                          style: TextStyle(
                                            color: AppColors.textSecondary.withValues(alpha: 0.78),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CaptureScreen extends StatefulWidget {
  const CaptureScreen({super.key});

  @override
  State<CaptureScreen> createState() => _CaptureScreenState();
}

class _CaptureScreenState extends State<CaptureScreen> {
  final ImagePicker _picker = ImagePicker();
  String? _photoPath;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _openCamera());
  }

  Future<void> _openCamera() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      final photo = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );
      if (!mounted) return;
      if (photo == null) {
        Navigator.pop(context);
        return;
      }
      setState(() => _photoPath = photo.path);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Impossible d’ouvrir la caméra: $e')),
      );
      Navigator.pop(context);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Take Photo'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.white))
          : _photoPath == null
              ? const SizedBox.shrink()
              : SafeArea(
                  child: Column(
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(24),
                            child: Image.file(
                              File(_photoPath!),
                              width: double.infinity,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        child: Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: _openCamera,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  side: const BorderSide(color: Colors.white),
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                ),
                                child: const Text('Reprendre'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: GradientButton(
                                text: 'Continuer',
                                icon: Icons.arrow_forward_rounded,
                                onPressed: () {
                                  Navigator.pushReplacementNamed(
                                    context,
                                    AppRoutes.review,
                                    arguments: {'photoPath': _photoPath!},
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }
}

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

class _PhotoReviewScreenState extends State<PhotoReviewScreen> {
  final _descriptionController = TextEditingController();
  String? _selectedComponentId;
  int _qualityStatus = 6;
  bool _isSaving = false;
  DraftItem? _existingDraft;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final componentProvider = context.read<ComponentProvider>();
      final draftProvider = context.read<DraftProvider>();
      await componentProvider.loadComponents();
      if (widget.draftId != null) {
        final draft = await draftProvider.getDraftById(widget.draftId!);
        if (!mounted || draft == null) return;
        setState(() {
          _existingDraft = draft;
          _selectedComponentId = draft.componentId;
          _qualityStatus = draft.qualityStatus;
          _descriptionController.text = draft.description ?? '';
        });
      }
    });
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _saveDraft() async {
    setState(() => _isSaving = true);
    final components = context.read<ComponentProvider>();
    final draftProvider = context.read<DraftProvider>();
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    try {
      final selected = _selectedComponentId == null ? null : components.byId(_selectedComponentId!);
      final filePath = _existingDraft != null
          ? _existingDraft!.filePath
          : await ManagedFileStorage.copyImage(
              widget.photoPath,
              folder: 'drafts',
              prefix: 'draft',
            );
      final now = DateTime.now();
      final draft = DraftItem(
        id: _existingDraft?.id ?? now.microsecondsSinceEpoch.toString(),
        filePath: filePath,
        componentId: selected?.id,
        componentName: selected?.name,
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        qualityStatus: _qualityStatus,
        createdAt: _existingDraft?.createdAt ?? now,
        updatedAt: now,
      );
      await draftProvider.saveDraft(draft);
      if (!mounted) return;
      scaffoldMessenger.showSnackBar(
        const SnackBar(content: Text('Brouillon sauvegardé')),
      );
      _returnToHomeSection(AppRoutes.brouillon);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur de sauvegarde: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _saveFinal() async {
    if (_selectedComponentId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez sélectionner un composant')),
      );
      return;
    }

    setState(() => _isSaving = true);
    final authProvider = context.read<AuthProvider>();
    final componentProvider = context.read<ComponentProvider>();
    final photoProvider = context.read<PhotoProvider>();
    final draftProvider = context.read<DraftProvider>();
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    try {
      final component = componentProvider.byId(_selectedComponentId!);
      if (component == null) {
        throw Exception('Composant introuvable');
      }

      final finalPath = await ManagedFileStorage.copyImage(
        _existingDraft?.filePath ?? widget.photoPath,
        folder: 'photos',
        prefix: 'photo',
      );

      final user = authProvider.currentUser;
      final photo = PhotoRecord(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        filePath: finalPath,
        componentId: component.id,
        componentName: component.name,
        description: _descriptionController.text.trim(),
        qualityStatus: _qualityStatus,
        createdAt: DateTime.now(),
        createdBy: user?.email ?? '',
        createdById: user?.id ?? '',
      );

      await photoProvider.addPhoto(photo);
      if (_existingDraft != null) {
        await draftProvider.deleteDraft(_existingDraft!);
      }

      if (!mounted) return;
      scaffoldMessenger.showSnackBar(
        const SnackBar(content: Text('Photo finalisée avec succès')),
      );
      _returnToHomeSection(AppRoutes.takenPhotos);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur de finalisation: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  void _returnToHomeSection(String route) {
    Navigator.of(context).pushNamedAndRemoveUntil(
      route,
      (existingRoute) => existingRoute.settings.name == AppRoutes.home,
    );
  }

  @override
  Widget build(BuildContext context) {
    final components = context.watch<ComponentProvider>().components;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text('Review'),
      ),
      body: LoadingOverlay(
        isLoading: _isSaving,
        message: 'Enregistrement...',
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Image.file(
                  File(_existingDraft?.filePath ?? widget.photoPath),
                  height: 320,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Composant',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      key: ValueKey(_selectedComponentId ?? 'component-none'),
                      initialValue: components.any((item) => item.id == _selectedComponentId)
                          ? _selectedComponentId
                          : null,
                      hint: const Text('Sélectionner un composant'),
                      items: components
                          .map(
                            (item) => DropdownMenuItem(
                              value: item.id,
                              child: Text(item.name),
                            ),
                          )
                          .toList(),
                      onChanged: (value) => setState(() => _selectedComponentId = value),
                    ),
                    if (components.isEmpty) ...[
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () => Navigator.pushNamed(context, AppRoutes.createComponent),
                        child: const Text('Créer d’abord un composant'),
                      ),
                    ],
                    const SizedBox(height: 18),
                    AppTextField(
                      label: 'Description',
                      hint: 'Ajouter une description...',
                      controller: _descriptionController,
                      maxLines: 3,
                      prefixIcon: Icons.notes_rounded,
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Qualité',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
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
                        _QualityChip(
                          label: 'Neutre',
                          value: 6,
                          groupValue: _qualityStatus,
                          color: AppColors.neutral,
                          onTap: () => setState(() => _qualityStatus = 6),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _isSaving ? null : _saveDraft,
                            child: const Text('Sauv. Brouillon'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: GradientButton(
                            text: 'Sauvegarder',
                            icon: Icons.check_circle_outline_rounded,
                            onPressed: _isSaving ? null : _saveFinal,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuItem {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _MenuItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });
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
      side: BorderSide(color: color.withValues(alpha: selected ? 0 : 0.25)),
    );
  }
}
