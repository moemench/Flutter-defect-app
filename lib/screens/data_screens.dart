import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/app_data.dart';
import '../core/app_ui.dart';
import '../widgets/app_widgets.dart';

class BrouillonScreen extends StatefulWidget {
  const BrouillonScreen({super.key});

  @override
  State<BrouillonScreen> createState() => _BrouillonScreenState();
}

class _BrouillonScreenState extends State<BrouillonScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DraftProvider>().loadDrafts();
    });
  }

  Future<void> _deleteDraft(DraftItem draft) async {
    await context.read<DraftProvider>().deleteDraft(draft);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Brouillon supprimé')),
    );
  }

  void _openDraft(DraftItem draft) {
    final draftProvider = context.read<DraftProvider>();
    Navigator.pushNamed(
      context,
      AppRoutes.review,
      arguments: {
        'photoPath': draft.originalFilePath ?? draft.filePath,
        'draftId': draft.id,
      },
    ).then((_) => draftProvider.loadDrafts());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text('Brouillon'),
        actions: [
          IconButton(
            onPressed: () => context.read<DraftProvider>().loadDrafts(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Consumer<DraftProvider>(
        builder: (context, draftProvider, _) {
          if (draftProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (draftProvider.drafts.isEmpty) {
            return _EmptyState(
              icon: Icons.drafts_rounded,
              title: 'Aucun brouillon',
              subtitle: 'Les photos sauvegardées en brouillon apparaîtront ici.',
            );
          }

          return RefreshIndicator(
            onRefresh: draftProvider.loadDrafts,
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: draftProvider.drafts.length,
              itemBuilder: (context, index) {
                final draft = draftProvider.drafts[index];
                return _PhotoCard(
                  imagePath: draft.filePath,
                  title: draft.componentName ?? 'Sans composant',
                  subtitle: draft.description?.isEmpty == false
                      ? draft.description!
                      : 'Aucune description',
                  qualityLabel: draft.qualityLabel,
                  qualityColor: _qualityColor(draft.qualityStatus),
                  dateLabel: DateFormat('dd/MM/yyyy HH:mm').format(draft.updatedAt),
                  primaryActionLabel: 'Finaliser',
                  onPrimaryAction: () => _openDraft(draft),
                  secondaryActionLabel: 'Supprimer',
                  onSecondaryAction: () => _deleteDraft(draft),
                  onTap: () => _openDraft(draft),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class CreateComponentScreen extends StatefulWidget {
  const CreateComponentScreen({super.key});

  @override
  State<CreateComponentScreen> createState() => _CreateComponentScreenState();
}

class _CreateComponentScreenState extends State<CreateComponentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _codeController = TextEditingController();
  final _categoryController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _codeController.dispose();
    _categoryController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final success = await context.read<ComponentProvider>().createComponent(
          name: _nameController.text.trim(),
          description: _descriptionController.text.trim(),
          code: _codeController.text.trim(),
          category: _categoryController.text.trim(),
          createdBy: auth.currentUser?.email ?? '',
          createdById: auth.currentUser?.id ?? '',
        );
    if (!mounted) return;
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Composant créé avec succès')),
      );
      Navigator.pop(context);
    } else {
      final error = context.read<ComponentProvider>().error ?? 'Impossible de créer le composant';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ComponentProvider>(
      builder: (context, provider, _) {
        return LoadingOverlay(
          isLoading: provider.isLoading,
          message: 'Création du composant...',
          child: Scaffold(
            backgroundColor: AppColors.background,
            appBar: AppBar(
              backgroundColor: Colors.white,
              title: const Text('Créer un composant'),
            ),
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Column(
                        children: [
                          AppTextField(
                            label: 'Component name',
                            hint: 'Nom du composant',
                            controller: _nameController,
                            validator: (value) => Validators.required(value, 'Le nom'),
                            prefixIcon: Icons.widgets_outlined,
                          ),
                          const SizedBox(height: 16),
                          AppTextField(
                            label: 'Description',
                            hint: 'Description du composant',
                            controller: _descriptionController,
                            validator: (value) => Validators.required(value, 'La description'),
                            maxLines: 3,
                            prefixIcon: Icons.notes_rounded,
                          ),
                          const SizedBox(height: 16),
                          AppTextField(
                            label: 'Code interne',
                            hint: 'Ex. CMP-001',
                            controller: _codeController,
                            prefixIcon: Icons.qr_code_rounded,
                          ),
                          const SizedBox(height: 16),
                          AppTextField(
                            label: 'Catégorie',
                            hint: 'Facultatif',
                            controller: _categoryController,
                            prefixIcon: Icons.category_outlined,
                          ),
                          const SizedBox(height: 24),
                          GradientButton(
                            text: 'Créer le composant',
                            icon: Icons.add_circle_outline_rounded,
                            onPressed: _submit,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class TakenPhotosScreen extends StatefulWidget {
  const TakenPhotosScreen({super.key});

  @override
  State<TakenPhotosScreen> createState() => _TakenPhotosScreenState();
}

class _TakenPhotosScreenState extends State<TakenPhotosScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PhotoProvider>().loadPhotos();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text('Liste photos'),
        actions: [
          IconButton(
            onPressed: () => context.read<PhotoProvider>().loadPhotos(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Consumer<PhotoProvider>(
        builder: (context, photoProvider, _) {
          if (photoProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (photoProvider.photos.isEmpty) {
            return _EmptyState(
              icon: Icons.photo_library_rounded,
              title: 'Aucune photo finalisée',
              subtitle: 'Les photos enregistrées apparaîtront ici.',
            );
          }
          return RefreshIndicator(
            onRefresh: photoProvider.loadPhotos,
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: photoProvider.photos.length,
              itemBuilder: (context, index) {
                final photo = photoProvider.photos[index];
                return _PhotoCard(
                  imagePath: photo.filePath,
                  title: photo.componentName,
                  subtitle: photo.description.isEmpty ? 'Aucune description' : photo.description,
                  qualityLabel: photo.qualityLabel,
                  qualityColor: _qualityColor(photo.qualityStatus),
                  dateLabel: DateFormat('dd/MM/yyyy HH:mm').format(photo.createdAt),
                  onTap: () => showPhotoPreview(context, photo.filePath),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _PhotoCard extends StatelessWidget {
  final String imagePath;
  final String title;
  final String subtitle;
  final String qualityLabel;
  final Color qualityColor;
  final String dateLabel;
  final String? primaryActionLabel;
  final VoidCallback? onPrimaryAction;
  final String? secondaryActionLabel;
  final VoidCallback? onSecondaryAction;
  final VoidCallback? onTap;

  const _PhotoCard({
    required this.imagePath,
    required this.title,
    required this.subtitle,
    required this.qualityLabel,
    required this.qualityColor,
    required this.dateLabel,
    this.primaryActionLabel,
    this.onPrimaryAction,
    this.secondaryActionLabel,
    this.onSecondaryAction,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: InkWell(
        onTap: onTap ?? () => showPhotoPreview(context, imagePath),
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: () => showPhotoPreview(context, imagePath),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.file(
                    File(imagePath),
                    width: 92,
                    height: 92,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        width: 92,
                        height: 92,
                        color: AppColors.surfaceVariant,
                        child: const Icon(Icons.broken_image_outlined),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _Badge(label: qualityLabel, color: qualityColor),
                        _Badge(label: dateLabel, color: AppColors.primary),
                      ],
                    ),
                    if (primaryActionLabel != null || secondaryActionLabel != null) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          if (primaryActionLabel != null)
                            TextButton(
                              onPressed: onPrimaryAction,
                              child: Text(primaryActionLabel!),
                            ),
                          if (secondaryActionLabel != null)
                            TextButton(
                              onPressed: onSecondaryAction,
                              child: Text(
                                secondaryActionLabel!,
                                style: const TextStyle(color: AppColors.error),
                              ),
                            ),
                        ],
                      ),
                    ],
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

class _Badge extends StatelessWidget {
  final String label;
  final Color color;

  const _Badge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(icon, size: 46, color: AppColors.textLight),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

Color _qualityColor(int qualityStatus) {
  switch (qualityStatus) {
    case 5:
      return AppColors.error;
    case 4:
    default:
      return AppColors.success;
  }
}
