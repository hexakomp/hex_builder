import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hex_erp/core/network/api_exception.dart';
import 'package:hex_erp/core/theme/app_theme.dart';
import 'package:hex_erp/core/widgets/app_button.dart';
import 'package:hex_erp/core/widgets/app_text_field.dart';
import 'package:hex_erp/core/widgets/searchable_dropdown.dart';
import 'package:hex_erp/features/ai_chat/ai_chat.dart';
import 'package:hex_erp/features/metadata/metadata.dart';
import 'package:intl/intl.dart';
import '../dynamic_entity_provider.dart';
import '../models/dynamic_record.dart';

/// Metadata-driven form screen for /app/:entity/new and /app/:entity/:id.
/// Syncs live in-memory formData with [activeFormContextProvider] so the
/// right-hand AI Chat side panel can read and patch fields without overwriting
/// untouched manual edits.
class DynamicFormScreen extends ConsumerStatefulWidget {
  final String entityCode;
  final int? recordId;
  final Map<String, dynamic>? initialPrefill;
  final String? initialMessage;
  final DynamicRecord? initialRecord;

  const DynamicFormScreen({
    super.key,
    required this.entityCode,
    this.recordId,
    this.initialPrefill,
    this.initialMessage,
    this.initialRecord,
  });

  @override
  ConsumerState<DynamicFormScreen> createState() => _DynamicFormScreenState();
}

class _DynamicFormScreenState extends ConsumerState<DynamicFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> _controllers = {};
  final Map<String, dynamic> _formData = {};
  late final ActiveFormContextNotifier _formContextNotifier;
  bool _initialized = false;
  bool _isSaving = false;
  String? _aiBannerMessage;

  @override
  void initState() {
    super.initState();
    _formContextNotifier = ref.read(activeFormContextProvider.notifier);
    _aiBannerMessage = widget.initialMessage;
    if (widget.initialRecord != null) {
      _formData.addAll(widget.initialRecord!.data);
    }
    if (widget.initialPrefill != null) {
      _formData.addAll(widget.initialPrefill!);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _formContextNotifier.setActiveForm(
          widget.entityCode,
          Map<String, dynamic>.from(_formData),
        );
      }
    });
  }

  @override
  void didUpdateWidget(covariant DynamicFormScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.entityCode != widget.entityCode ||
        oldWidget.recordId != widget.recordId) {
      for (final c in _controllers.values) {
        c.dispose();
      }
      _controllers.clear();
      _formData.clear();
      _initialized = false;
      if (widget.initialRecord != null) {
        _formData.addAll(widget.initialRecord!.data);
      }
      if (widget.initialPrefill != null) {
        _formData.addAll(widget.initialPrefill!);
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _formContextNotifier.setActiveForm(
            widget.entityCode,
            Map<String, dynamic>.from(_formData),
          );
        }
      });
    } else if (widget.initialPrefill != null &&
        widget.initialPrefill != oldWidget.initialPrefill) {
      _applyPatchToFields(widget.initialPrefill!);
    }
  }

  @override
  void dispose() {
    Future.microtask(_formContextNotifier.clear);
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _ensureInitialized(List<FieldSchema> fields) {
    if (_initialized) return;

    if (widget.recordId != null && widget.initialRecord == null) {
      final records =
          ref.read(dynamicRecordsProvider(widget.entityCode)).valueOrNull;
      final match = records?.where((r) => r.id == widget.recordId).firstOrNull;
      if (match != null) {
        _formData.addAll(match.data);
      }
    }

    for (final field in fields) {
      if (field.fieldType != 'dropdown') {
        final initialVal = _formData[field.key]?.toString() ?? '';
        _controllers[field.key] = TextEditingController(text: initialVal);
      }
    }
    _initialized = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _formContextNotifier.setActiveForm(
          widget.entityCode,
          Map<String, dynamic>.from(_formData),
        );
      }
    });
  }

  void _syncFieldToContext(String key, dynamic value) {
    _formData[key] = value;
    _formContextNotifier.updateCurrentData(
      Map<String, dynamic>.from(_formData),
    );
  }

  void _applyPatchToFields(Map<String, dynamic> patch) {
    if (patch.isEmpty) return;
    setState(() {
      patch.forEach((key, value) {
        _formData[key] = value;
        final controller = _controllers[key];
        if (controller != null) {
          controller.text = value?.toString() ?? '';
        }
      });
    });
  }

  Map<String, dynamic> _buildSubmitPayload(List<FieldSchema> fields) {
    final payload = <String, dynamic>{};
    for (final field in fields) {
      dynamic rawVal;
      if (field.fieldType == 'dropdown') {
        rawVal = _formData[field.key];
      } else {
        rawVal = _controllers[field.key]?.text.trim();
      }

      if (rawVal == null || (rawVal is String && rawVal.isEmpty)) {
        if (field.required) {
          payload[field.key] = '';
        }
        continue;
      }

      if (field.fieldType == 'number' || field.fieldType == 'currency') {
        final parsed = num.tryParse(rawVal.toString());
        payload[field.key] = parsed ?? rawVal;
      } else {
        payload[field.key] = rawVal;
      }
    }
    return payload;
  }

  Future<void> _save(List<FieldSchema> fields) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isSaving = true);

    try {
      final payload = _buildSubmitPayload(fields);
      final notifier =
          ref.read(dynamicRecordsProvider(widget.entityCode).notifier);

      if (widget.recordId == null) {
        await notifier.createRecord(payload);
      } else {
        await notifier.patchRecord(widget.recordId!, payload);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.recordId == null
                  ? 'Record created successfully.'
                  : 'Record updated successfully.',
            ),
          ),
        );
        context.go('/app/${widget.entityCode}');
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save record: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _confirmDelete() async {
    final recordId = widget.recordId;
    if (recordId == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete ${widget.entityCode} #$recordId?'),
        content: const Text(
          'This record will be removed from active views.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isSaving = true);
    try {
      await ref
          .read(dynamicRecordsProvider(widget.entityCode).notifier)
          .deleteRecord(recordId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Record deleted.')),
        );
        context.go('/app/${widget.entityCode}');
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to delete record: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _pickDate(FieldSchema field) async {
    final currentText = _controllers[field.key]?.text ?? '';
    final initialDate = DateTime.tryParse(currentText) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      final formatted = DateFormat('yyyy-MM-dd').format(picked);
      setState(() {
        _controllers[field.key]?.text = formatted;
        _syncFieldToContext(field.key, formatted);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<ActiveFormContext>(activeFormContextProvider, (previous, next) {
      if (next.activeEntity == widget.entityCode &&
          next.patchVersion > (previous?.patchVersion ?? 0) &&
          next.pendingPatch.isNotEmpty) {
        _applyPatchToFields(next.pendingPatch);
      }
    });

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final semantic = theme.extension<AppSemanticColors>();
    final border = semantic?.border ?? (isDark ? kDarkBorder : kLightBorder);
    final textMuted =
        semantic?.textMuted ?? (isDark ? kDarkTextMuted : kLightTextMuted);

    final viewAsync = ref.watch(
      viewConfigProvider((entityCode: widget.entityCode, viewType: 'form')),
    );

    final isEdit = widget.recordId != null;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => context.go('/app/${widget.entityCode}'),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isEdit
                        ? 'Edit ${widget.entityCode} #${widget.recordId}'
                        : 'New ${widget.entityCode}',
                    style: theme.textTheme.headlineSmall ??
                        const TextStyle(
                          fontFamily: kFontFamily,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              if (_aiBannerMessage != null && _aiBannerMessage!.isNotEmpty) ...[
                Container(
                  decoration: BoxDecoration(
                    color: semantic?.badgeAmberBg ?? kBadgeAmber,
                    borderRadius: BorderRadius.circular(kRadius),
                    border: Border.all(
                      color: (semantic?.badgeAmberFg ?? kBadgeAmberFg)
                          .withValues(alpha: 0.35),
                    ),
                  ),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        size: 18,
                        color: semantic?.badgeAmberFg ?? kBadgeAmberFg,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _aiBannerMessage!,
                          style: TextStyle(
                            fontSize: 13,
                            color: semantic?.badgeAmberFg ?? kBadgeAmberFg,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 16),
                        onPressed: () =>
                            setState(() => _aiBannerMessage = null),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],

              viewAsync.when(
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: CircularProgressIndicator(),
                  ),
                ),
                error: (err, _) => Text('Failed to load form: $err'),
                data: (viewConfig) {
                  _ensureInitialized(viewConfig.fields);
                  final submitLabel =
                      viewConfig.configJson['submit_label']?.toString() ??
                          (isEdit ? 'Update' : 'Save');

                  return Container(
                    decoration: BoxDecoration(
                      color: theme.cardTheme.color ?? theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(kRadius),
                      border: Border.all(color: border),
                    ),
                    padding: const EdgeInsets.all(22),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final field in viewConfig.fields) ...[
                            _buildFieldWidget(field, textMuted),
                            const SizedBox(height: 16),
                          ],
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              if (isEdit) ...[
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: theme.colorScheme.error,
                                    side: BorderSide(
                                      color: theme.colorScheme.error,
                                    ),
                                  ),
                                  icon: const Icon(Icons.delete_outline, size: 18),
                                  label: const Text('Delete'),
                                  onPressed: _isSaving ? null : _confirmDelete,
                                ),
                                const Spacer(),
                              ],
                              OutlinedButton(
                                onPressed: _isSaving
                                    ? null
                                    : () =>
                                        context.go('/app/${widget.entityCode}'),
                                child: const Text('Cancel'),
                              ),
                              const SizedBox(width: 12),
                              AppButton(
                                label: submitLabel,
                                isLoading: _isSaving,
                                onPressed: () => _save(viewConfig.fields),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFieldWidget(FieldSchema field, Color textMuted) {
    switch (field.fieldType) {
      case 'dropdown':
        final selected = _formData[field.key]?.toString();
        final validSelected =
            selected != null && field.options.contains(selected)
                ? selected
                : null;
        return SearchableDropdown<String>(
          label: field.required ? '${field.label} *' : field.label,
          hint: 'Select ${field.label}',
          items: field.options,
          selectedItem: validSelected,
          showSearchBox: field.options.length > 5,
          validator: field.required
              ? (v) => (v == null || v.isEmpty)
                  ? '${field.label} is required'
                  : null
              : null,
          onChanged: (val) {
            setState(() {
              _syncFieldToContext(field.key, val);
            });
          },
        );

      case 'date':
        return GestureDetector(
          onTap: () => _pickDate(field),
          child: AbsorbPointer(
            child: AppTextField(
              controller: _controllers[field.key],
              label: field.label,
              placeholder: 'YYYY-MM-DD',
              isRequired: field.required,
              suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
              validator: field.required
                  ? (v) => (v == null || v.trim().isEmpty)
                      ? '${field.label} is required'
                      : null
                  : null,
            ),
          ),
        );

      case 'textarea':
        return AppTextField(
          controller: _controllers[field.key],
          label: field.label,
          isRequired: field.required,
          maxLines: 4,
          onChanged: (v) => _syncFieldToContext(field.key, v),
          validator: field.required
              ? (v) => (v == null || v.trim().isEmpty)
                  ? '${field.label} is required'
                  : null
              : null,
        );

      case 'number':
      case 'currency':
        return AppTextField(
          controller: _controllers[field.key],
          label: field.label,
          isRequired: field.required,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          prefixWidget: field.fieldType == 'currency'
              ? Padding(
                  padding: const EdgeInsets.only(left: 12, right: 6),
                  child: Text(
                    '₹',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: textMuted,
                    ),
                  ),
                )
              : null,
          onChanged: (v) => _syncFieldToContext(field.key, num.tryParse(v) ?? v),
          validator: (v) {
            if (field.required && (v == null || v.trim().isEmpty)) {
              return '${field.label} is required';
            }
            if (v != null &&
                v.trim().isNotEmpty &&
                num.tryParse(v.trim()) == null) {
              return 'Enter a valid number';
            }
            return null;
          },
        );

      default:
        return AppTextField(
          controller: _controllers[field.key],
          label: field.label,
          isRequired: field.required,
          onChanged: (v) => _syncFieldToContext(field.key, v),
          validator: field.required
              ? (v) => (v == null || v.trim().isEmpty)
                  ? '${field.label} is required'
                  : null
              : null,
        );
    }
  }
}
