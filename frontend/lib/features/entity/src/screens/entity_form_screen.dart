import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hex_erp/core/config/app_strings.dart';
import 'package:hex_erp/core/theme/app_theme.dart';
import 'package:hex_erp/core/widgets/app_button.dart';
import 'package:hex_erp/core/widgets/app_text_field.dart';
import 'package:hex_erp/core/widgets/custom_dialog.dart';
import 'package:hex_erp/core/widgets/file_picker_field.dart';
import 'package:hex_erp/core/widgets/searchable_dropdown.dart';
import '../entity_provider.dart';
import '../models/entity_model.dart';
import '../models/entity_status.dart';

/// Screen for creating and editing an Entity record.
class EntityFormScreen extends ConsumerStatefulWidget {
  final String? entityId;

  const EntityFormScreen({super.key, this.entityId});

  @override
  ConsumerState<EntityFormScreen> createState() => _EntityFormScreenState();
}

class _EntityFormScreenState extends ConsumerState<EntityFormScreen> {
  final _formKey = GlobalKey<FormState>();

  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  String? _selectedCategory = 'Architecture';
  String? _selectedStatus = 'Active';
  String? _selectedFilePath;
  bool _isLoading = false;

  static const List<String> _categoryOptions = [
    'Architecture',
    'Business',
    'Design',
    'Technology',
    'Marketing',
    'Operations',
  ];

  static const List<String> _statusOptions = [
    'Active',
    'Pending',
    'Draft',
    'Archived',
  ];

  bool get _isEditMode => widget.entityId != null && widget.entityId!.isNotEmpty;

  @override
  void initState() {
    super.initState();
    if (_isEditMode) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadExistingEntity();
      });
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _loadExistingEntity() async {
    setState(() => _isLoading = true);
    final entity = await ref.read(entityProvider.notifier).getEntityById(widget.entityId!);
    if (entity != null && mounted) {
      setState(() {
        _titleController.text = entity.title;
        _descriptionController.text = entity.description ?? '';
        _selectedCategory = entity.category ?? 'Architecture';
        _selectedStatus = entity.status;
        _selectedFilePath = entity.filePath;
        _isLoading = false;
      });
    } else if (mounted) {
      setState(() => _isLoading = false);
      CustomDialog.showError(
        context: context,
        title: 'Error',
        message: 'Could not load entity details.',
        onConfirm: () => context.pop(),
      );
    }
  }

  Future<void> _handleSave() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() => _isLoading = true);

    final status = EntityStatus.fromString(_selectedStatus ?? 'Active');

    final entity = EntityModel(
      id: _isEditMode ? widget.entityId! : '',
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      category: _selectedCategory,
      entityStatus: status,
      filePath: _selectedFilePath,
      createdAt: DateTime.now(),
    );

    final success = _isEditMode
        ? await ref.read(entityProvider.notifier).updateEntity(entity)
        : await ref.read(entityProvider.notifier).createEntity(entity);

    if (mounted) {
      setState(() => _isLoading = false);

      if (success) {
        CustomDialog.showSuccess(
          context: context,
          title: 'Success',
          message: _isEditMode ? 'Entity updated successfully.' : 'Entity created successfully.',
          onConfirm: () => context.pop(),
        );
      } else {
        final err = ref.read(entityProvider).errorMessage ?? 'Operation failed. Please try again.';
        CustomDialog.showError(
          context: context,
          title: 'Error',
          message: err,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final semantic = theme.extension<AppSemanticColors>();
    final border = semantic?.border ?? (isDark ? kDarkBorder : kLightBorder);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          _isEditMode ? AppStrings.editEntity : AppStrings.createEntity,
          style: theme.textTheme.titleMedium,
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 680),
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: theme.cardTheme.color ?? theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(kRadius),
                        border: Border.all(color: border, width: 1),
                        boxShadow: [
                          BoxShadow(
                            color: theme.shadowColor,
                            blurRadius: 4,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Title Field
                            AppTextField(
                              controller: _titleController,
                              label: AppStrings.entityTitleLabel,
                              placeholder: 'e.g. Hexagonal Architecture Implementation',
                              isRequired: true,
                              validator: (val) {
                                if (val == null || val.trim().isEmpty) {
                                  return 'Title is required';
                                }
                                if (val.trim().length < 3) {
                                  return 'Title must be at least 3 characters';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),

                            // Description Field
                            AppTextField(
                              controller: _descriptionController,
                              label: AppStrings.entityDescriptionLabel,
                              placeholder: 'Briefly describe this entity item...',
                              keyboardType: TextInputType.multiline,
                              validator: null,
                            ),
                            const SizedBox(height: 16),

                            // Category Dropdown
                            SearchableDropdown<String>(
                              label: AppStrings.entityCategoryLabel,
                              hint: 'Select Category',
                              items: _categoryOptions,
                              selectedItem: _selectedCategory,
                              onChanged: (val) => setState(() => _selectedCategory = val),
                            ),
                            const SizedBox(height: 16),

                            // Status Dropdown
                            SearchableDropdown<String>(
                              label: AppStrings.entityStatusLabel,
                              hint: 'Select Status',
                              items: _statusOptions,
                              selectedItem: _selectedStatus,
                              onChanged: (val) => setState(() => _selectedStatus = val),
                            ),
                            const SizedBox(height: 16),

                            // File / Attachment Field
                            FilePickerField(
                              label: AppStrings.entityFileLabel,
                              hint: 'Upload documents or image receipts',
                              initialFiles: _selectedFilePath != null ? [_selectedFilePath!] : null,
                              allowMultiple: false,
                              onChanged: (files) {
                                setState(() {
                                  _selectedFilePath = files.isNotEmpty ? files.first : null;
                                });
                              },
                            ),
                            const SizedBox(height: 28),

                            // Action Buttons
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                AppButton(
                                  label: AppStrings.cancel,
                                  variant: AppButtonVariant.outline,
                                  onPressed: () => context.pop(),
                                ),
                                const SizedBox(width: 12),
                                AppButton(
                                  label: _isEditMode ? AppStrings.updateEntity : AppStrings.saveEntity,
                                  isLoading: _isLoading,
                                  onPressed: _handleSave,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
