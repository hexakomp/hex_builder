import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hex_erp/core/theme/app_theme.dart';
import 'package:hex_erp/core/widgets/app_button.dart';
import 'package:hex_erp/core/widgets/app_text_field.dart';
import 'package:hex_erp/core/widgets/custom_dialog.dart';
import 'package:hex_erp/core/widgets/theme_toggle_button.dart';
import '../master_provider.dart';

/// Hexadmin Master Control Plane login screen (/master/login).
class MasterLoginScreen extends ConsumerStatefulWidget {
  const MasterLoginScreen({super.key});

  @override
  ConsumerState<MasterLoginScreen> createState() => _MasterLoginScreenState();
}

class _MasterLoginScreenState extends ConsumerState<MasterLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _userIdController = TextEditingController(text: 'hexadmin');
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _userIdController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final success = await ref.read(masterAuthProvider.notifier).login(
          _userIdController.text.trim(),
          _passwordController.text,
        );
    if (!mounted) return;
    if (success) {
      context.go('/master');
    } else {
      final err = ref.read(masterAuthProvider).errorMessage;
      if (err != null) {
        CustomDialog.showError(
          context: context,
          title: 'Master Login Failed',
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
    final textMuted =
        semantic?.textMuted ?? (isDark ? kDarkTextMuted : kLightTextMuted);
    final authState = ref.watch(masterAuthProvider);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Back to Company Login',
          onPressed: () => context.go('/login'),
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: Center(child: ThemeToggleButton()),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: semantic?.badgeAmberBg ?? kBadgeAmber,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: (semantic?.badgeAmberFg ?? kBadgeAmberFg)
                              .withValues(alpha: 0.35),
                        ),
                      ),
                      child: Icon(
                        Icons.admin_panel_settings_outlined,
                        size: 40,
                        color: semantic?.badgeAmberFg ?? kBadgeAmberFg,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Hexadmin Master Portal',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall ??
                        TextStyle(
                          fontFamily: kFontFamily,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.onSurface,
                        ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Manage companies, modules, AI instructions, and SQL schemas',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(color: textMuted),
                  ),
                  const SizedBox(height: 28),
                  Container(
                    decoration: BoxDecoration(
                      color: theme.cardTheme.color ?? theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(kRadius),
                      border: Border.all(color: border),
                    ),
                    padding: const EdgeInsets.all(20),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AppTextField(
                            controller: _userIdController,
                            label: 'Master User ID',
                            placeholder: 'hexadmin',
                            prefixIcon: Icons.shield_outlined,
                            isRequired: true,
                            validator: (v) =>
                                (v == null || v.trim().isEmpty)
                                    ? 'Master User ID is required'
                                    : null,
                          ),
                          const SizedBox(height: 16),
                          AppTextField(
                            controller: _passwordController,
                            label: 'Password',
                            placeholder: '••••••••',
                            isPassword: true,
                            prefixIcon: Icons.lock_outline,
                            isRequired: true,
                            onFieldSubmitted: (_) => _submit(),
                            validator: (v) => (v == null || v.isEmpty)
                                ? 'Password is required'
                                : null,
                          ),
                          const SizedBox(height: 24),
                          AppButton(
                            label: 'Sign In as Hexadmin',
                            isLoading: authState.isLoading,
                            onPressed: _submit,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: () => context.go('/login'),
                    child: const Text('Back to Company Login'),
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

