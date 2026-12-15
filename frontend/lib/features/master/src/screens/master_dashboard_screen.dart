import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hex_erp/core/network/api_exception.dart';
import 'package:hex_erp/core/theme/app_theme.dart';
import 'package:hex_erp/core/widgets/app_badge.dart';
import 'package:hex_erp/core/widgets/app_button.dart';
import 'package:hex_erp/core/widgets/app_text_field.dart';
import 'package:hex_erp/core/widgets/theme_toggle_button.dart';
import '../master_models.dart';
import '../master_provider.dart';

/// Hexadmin Master Control Plane Dashboard (/master).
class MasterDashboardScreen extends ConsumerStatefulWidget {
  const MasterDashboardScreen({super.key});

  @override
  ConsumerState<MasterDashboardScreen> createState() =>
      _MasterDashboardScreenState();
}

class _MasterDashboardScreenState extends ConsumerState<MasterDashboardScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final TextEditingController _masterAiController = TextEditingController();
  bool _masterAiLoaded = false;
  bool _savingAi = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _masterAiController.dispose();
    super.dispose();
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _setModuleStatus(
    String companyId,
    String moduleCode,
    bool isActive,
  ) async {
    try {
      final active = await ref
          .read(masterRepositoryProvider)
          .setModuleStatus(companyId, moduleCode, isActive: isActive);
      ref.invalidate(masterCompaniesProvider);
      _showSnack(
        'Module "$moduleCode" for $companyId is now ${active ? "Active" : "Locked"}.',
      );
    } on ApiException catch (e) {
      _showSnack(e.message);
    } catch (e) {
      _showSnack('Failed to update module status: $e');
    }
  }

  Future<void> _editCompanyContextDialog(MasterCompany company) async {
    final ctrl = TextEditingController(text: company.companyContext ?? '');
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Business Context — ${company.name}'),
        content: SizedBox(
          width: 480,
          child: TextField(
            controller: ctrl,
            maxLines: 6,
            decoration: const InputDecoration(
              hintText:
                  'Describe company products, pricing, GST rules, and workflows for the AI...',
              border: OutlineInputBorder(),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save Context'),
          ),
        ],
      ),
    );
    if (saved == true) {
      try {
        await ref
            .read(masterRepositoryProvider)
            .updateCompanyContext(company.id, ctrl.text);
        ref.invalidate(masterCompaniesProvider);
        _showSnack('Updated business context for ${company.name}.');
      } catch (e) {
        _showSnack('Failed to update context: $e');
      }
    }
    ctrl.dispose();
  }

  Future<void> _createCompanyDialog() async {
    final idCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final subCtrl = TextEditingController();
    final ctxCtrl = TextEditingController();
    final adminUserCtrl = TextEditingController(text: 'admin');
    final adminPassCtrl = TextEditingController(text: 'admin123');

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Onboard New Company'),
        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppTextField(
                  controller: idCtrl,
                  label: 'Company ID',
                  placeholder: 'acme-corp',
                ),
                const SizedBox(height: 12),
                AppTextField(
                  controller: nameCtrl,
                  label: 'Company Name',
                  placeholder: 'Acme Corporation',
                ),
                const SizedBox(height: 12),
                AppTextField(
                  controller: subCtrl,
                  label: 'Subdomain',
                  placeholder: 'acme',
                ),
                const SizedBox(height: 12),
                AppTextField(
                  controller: ctxCtrl,
                  label: 'Business Context (Optional)',
                  maxLines: 3,
                ),
                const SizedBox(height: 12),
                AppTextField(
                  controller: adminUserCtrl,
                  label: 'Initial Admin User ID',
                ),
                const SizedBox(height: 12),
                AppTextField(
                  controller: adminPassCtrl,
                  label: 'Initial Admin Password',
                  isPassword: true,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Create Company'),
          ),
        ],
      ),
    );

    if (created == true) {
      try {
        await ref.read(masterRepositoryProvider).createCompany(
              id: idCtrl.text,
              name: nameCtrl.text,
              subdomain: subCtrl.text,
              companyContext: ctxCtrl.text,
              adminUserId: adminUserCtrl.text,
              adminPassword: adminPassCtrl.text,
            );
        ref.invalidate(masterCompaniesProvider);
        _showSnack('Company "${nameCtrl.text}" onboarded.');
      } catch (e) {
        _showSnack('Failed to onboard company: $e');
      }
    }
    idCtrl.dispose();
    nameCtrl.dispose();
    subCtrl.dispose();
    ctxCtrl.dispose();
    adminUserCtrl.dispose();
    adminPassCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final semantic = theme.extension<AppSemanticColors>();
    final border = semantic?.border ?? (isDark ? kDarkBorder : kLightBorder);
    final textMuted =
        semantic?.textMuted ?? (isDark ? kDarkTextMuted : kLightTextMuted);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Hexadmin Master Control Plane'),
        actions: [
          const Center(child: ThemeToggleButton(compact: true)),
          const SizedBox(width: 8),
          TextButton.icon(
            onPressed: () => context.go('/login'),
            icon: const Icon(Icons.business_outlined, size: 18),
            label: const Text('Company Login'),
          ),
          IconButton(
            tooltip: 'Sign Out',
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await ref.read(masterAuthProvider.notifier).logout();
              if (context.mounted) context.go('/master/login');
            },
          ),
          const SizedBox(width: 8),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.business), text: 'Companies & Modules'),
            Tab(icon: Icon(Icons.psychology_outlined), text: 'Master AI Prompt'),
            Tab(icon: Icon(Icons.table_chart_outlined), text: 'Schema Builder'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildCompaniesTab(theme, border, textMuted),
          _buildAiInstructionTab(theme, border, textMuted),
          _SchemaBuilderTab(onNotify: _showSnack),
        ],
      ),
    );
  }

  Widget _buildCompaniesTab(ThemeData theme, Color border, Color textMuted) {
    final companiesAsync = ref.watch(masterCompaniesProvider);

    return companiesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Error: $err')),
      data: (companies) => ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Registered Companies (${companies.length})',
                style: theme.textTheme.titleLarge,
              ),
              AppButton(
                label: 'Onboard Company',
                icon: Icons.add,
                onPressed: _createCompanyDialog,
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (companies.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: theme.cardTheme.color ?? theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(kRadius),
                border: Border.all(color: border),
              ),
              child: Text(
                'No companies registered yet. Click "Onboard Company" to create one.',
                style: TextStyle(fontSize: 13.5, color: textMuted),
              ),
            ),
          for (final company in companies)
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: theme.cardTheme.color ?? theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(kRadius),
                border: Border.all(color: border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              company.name,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'ID: ${company.id}  •  Subdomain: ${company.subdomain}',
                              style: TextStyle(fontSize: 12.5, color: textMuted),
                            ),
                          ],
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => _editCompanyContextDialog(company),
                        icon: const Icon(Icons.edit_note, size: 18),
                        label: const Text('AI Context'),
                      ),
                    ],
                  ),
                  if (company.companyContext != null &&
                      company.companyContext!.trim().isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      company.companyContext!,
                      style: TextStyle(fontSize: 13, color: textMuted),
                    ),
                  ],
                  const SizedBox(height: 12),
                  if (company.modules.isEmpty)
                    Text(
                      'No module templates available yet.',
                      style: TextStyle(fontSize: 12.5, color: textMuted),
                    )
                  else
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      children: company.modules.map((m) {
                        return FilterChip(
                          label: Text(m.moduleCode),
                          selected: m.isActive,
                          onSelected: (selected) => _setModuleStatus(
                            company.id,
                            m.moduleCode,
                            selected,
                          ),
                        );
                      }).toList(),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAiInstructionTab(ThemeData theme, Color border, Color textMuted) {
    final aiAsync = ref.watch(masterAiInstructionProvider);

    return aiAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Error: $err')),
      data: (instruction) {
        if (!_masterAiLoaded) {
          _masterAiController.text = instruction;
          _masterAiLoaded = true;
        }
        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: theme.cardTheme.color ?? theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(kRadius),
                  border: Border.all(color: border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Row(
                      children: [
                        Text(
                          'Global Master AI Instruction',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(width: 10),
                        AppBadge(
                          text: 'master_ai_instruction',
                          variant: AppBadgeVariant.info,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Prepended to every /api/v1/ai/assist prompt across all companies.',
                      style: TextStyle(fontSize: 13, color: textMuted),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _masterAiController,
                      maxLines: 8,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        hintText: 'Enter global system instructions for the AI coworker...',
                      ),
                    ),
                    const SizedBox(height: 16),
                    Align(
                      alignment: Alignment.centerRight,
                      child: AppButton(
                        label: 'Save Master AI Instruction',
                        isLoading: _savingAi,
                        onPressed: () async {
                          setState(() => _savingAi = true);
                          try {
                            await ref
                                .read(masterRepositoryProvider)
                                .updateAiInstruction(_masterAiController.text);
                            ref.invalidate(masterAiInstructionProvider);
                            _showSnack('Master AI Instruction saved.');
                          } catch (e) {
                            _showSnack('Failed to save: $e');
                          } finally {
                            if (mounted) setState(() => _savingAi = false);
                          }
                        },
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

class _SchemaBuilderTab extends ConsumerStatefulWidget {
  final void Function(String message) onNotify;

  const _SchemaBuilderTab({required this.onNotify});

  @override
  ConsumerState<_SchemaBuilderTab> createState() => _SchemaBuilderTabState();
}

class _SchemaBuilderTabState extends ConsumerState<_SchemaBuilderTab> {
  String _selectedCompanyId = '';
  final _moduleCodeCtrl = TextEditingController();
  final _entityCodeCtrl = TextEditingController();
  final _entityLabelCtrl = TextEditingController();
  final _fieldKeyCtrl = TextEditingController();
  final _fieldLabelCtrl = TextEditingController();
  String _fieldType = 'text';
  bool _fieldRequired = false;
  bool _submitting = false;

  @override
  void dispose() {
    _moduleCodeCtrl.dispose();
    _entityCodeCtrl.dispose();
    _entityLabelCtrl.dispose();
    _fieldKeyCtrl.dispose();
    _fieldLabelCtrl.dispose();
    super.dispose();
  }

  Future<void> _createEntity() async {
    setState(() => _submitting = true);
    try {
      await ref.read(masterRepositoryProvider).createEntity(
            companyId: _selectedCompanyId,
            moduleCode: _moduleCodeCtrl.text,
            code: _entityCodeCtrl.text,
            label: _entityLabelCtrl.text,
            fields: [
              MasterFieldInput(
                key: _fieldKeyCtrl.text.trim(),
                label: _fieldLabelCtrl.text.trim(),
                fieldType: _fieldType,
                required: _fieldRequired,
                sortOrder: 1,
              ),
            ],
          );
      widget.onNotify(
        'Created entity "${_entityCodeCtrl.text}" physical SQL table for $_selectedCompanyId.',
      );
    } catch (e) {
      widget.onNotify('Failed to create entity: $e');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _addField() async {
    setState(() => _submitting = true);
    try {
      await ref.read(masterRepositoryProvider).addEntityField(
            companyId: _selectedCompanyId,
            entityCode: _entityCodeCtrl.text.trim(),
            field: MasterFieldInput(
              key: _fieldKeyCtrl.text.trim(),
              label: _fieldLabelCtrl.text.trim(),
              fieldType: _fieldType,
              required: _fieldRequired,
            ),
          );
      widget.onNotify(
        'Added column "${_fieldKeyCtrl.text}" to "${_entityCodeCtrl.text}" table.',
      );
    } catch (e) {
      widget.onNotify('Failed to add field: $e');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final companies = ref.watch(masterCompaniesProvider).valueOrNull ?? const [];
    final companyIds = companies.map((c) => c.id).toList();
    if (companyIds.isNotEmpty && !companyIds.contains(_selectedCompanyId)) {
      _selectedCompanyId = companyIds.first;
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Dynamic Physical SQL Schema Builder',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 14),
                  if (companyIds.isNotEmpty)
                    DropdownButtonFormField<String>(
                      initialValue: _selectedCompanyId,
                      decoration: const InputDecoration(
                        labelText: 'Target Company',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        for (final id in companyIds)
                          DropdownMenuItem(value: id, child: Text(id)),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _selectedCompanyId = v);
                      },
                    )
                  else
                    const Text(
                      'No companies registered yet. Onboard a company first.',
                      style: TextStyle(fontSize: 13),
                    ),
                  const SizedBox(height: 12),
                  AppTextField(
                    controller: _moduleCodeCtrl,
                    label: 'Module Code',
                    placeholder: 'module_code',
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    controller: _entityCodeCtrl,
                    label: 'Entity Code (SQL Table Name)',
                    placeholder: 'products',
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    controller: _entityLabelCtrl,
                    label: 'Entity Label (for new entity)',
                    placeholder: 'Products',
                  ),
                  const Divider(height: 28),
                  AppTextField(
                    controller: _fieldKeyCtrl,
                    label: 'Field Key (SQL Column Name)',
                    placeholder: 'sku',
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    controller: _fieldLabelCtrl,
                    label: 'Field Label',
                    placeholder: 'SKU',
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _fieldType,
                    decoration: const InputDecoration(
                      labelText: 'Field Type',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'text', child: Text('text')),
                      DropdownMenuItem(value: 'textarea', child: Text('textarea')),
                      DropdownMenuItem(value: 'number', child: Text('number')),
                      DropdownMenuItem(value: 'currency', child: Text('currency')),
                      DropdownMenuItem(value: 'date', child: Text('date')),
                      DropdownMenuItem(value: 'boolean', child: Text('boolean')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _fieldType = v);
                    },
                  ),
                  const SizedBox(height: 8),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Required field'),
                    value: _fieldRequired,
                    onChanged: (v) => setState(() => _fieldRequired = v ?? false),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: AppButton(
                          label: 'Create Entity + Table',
                          isLoading: _submitting,
                          onPressed: _createEntity,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _submitting ? null : _addField,
                          child: const Text('Add Field to Existing Entity'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
