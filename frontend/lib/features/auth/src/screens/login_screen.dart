import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hex_erp/core/config/app_strings.dart';
import 'package:hex_erp/core/theme/app_theme.dart';
import 'package:hex_erp/core/widgets/custom_dialog.dart';
import 'package:hex_erp/core/widgets/theme_toggle_button.dart';
import '../auth_form.dart';
import '../auth_provider.dart';

/// Screen for user login styled with modern enterprise SaaS tokens.
class LoginScreen extends ConsumerWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final semantic = theme.extension<AppSemanticColors>();
    final authState = ref.watch(authProvider);
    final authNotifier = ref.read(authProvider.notifier);

    final border = semantic?.border ?? (isDark ? kDarkBorder : kLightBorder);
    final textMuted = semantic?.textMuted ?? (isDark ? kDarkTextMuted : kLightTextMuted);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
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
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: semantic?.badgeBlueBg ?? kBadgeBlue,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: (semantic?.badgeBlueFg ?? kBadgeBlueFg).withValues(alpha: 0.3), width: 1),
                      ),
                      child: Icon(
                        Icons.hexagon_outlined,
                        size: 40,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    AppStrings.loginTitle,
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
                    AppStrings.loginSubtitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(color: textMuted) ??
                        TextStyle(
                          fontFamily: kFontFamily,
                          fontSize: 14,
                          color: textMuted,
                        ),
                  ),
                  const SizedBox(height: 28),
                  Container(
                    decoration: BoxDecoration(
                      color: theme.cardTheme.color ?? theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(kRadius),
                      border: Border.all(
                        color: border,
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: theme.shadowColor,
                          blurRadius: 4,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(20),
                    child: AuthForm(
                      isLoading: authState.isLoading,
                      onSubmit: ({
                        required String email,
                        required String password,
                        String? name,
                        bool isPin = false,
                      }) async {
                        final success = await authNotifier.login(
                          email,
                          password,
                          isPin: isPin,
                        );
                        if (context.mounted) {
                          if (success) {
                            context.go('/dashboard');
                          } else if (ref.read(authProvider).errorMessage != null) {
                            CustomDialog.showError(
                              context: context,
                              title: 'Login Failed',
                              message: ref.read(authProvider).errorMessage!,
                            );
                          }
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: () => context.go('/register'),
                    child: Text(
                      AppStrings.noAccountPrompt,
                      style: TextStyle(
                        fontFamily: kFontFamily,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  TextButton.icon(
                    onPressed: () => context.go('/master/login'),
                    icon: const Icon(Icons.admin_panel_settings_outlined, size: 16),
                    label: Text(
                      'Hexadmin Master Portal',
                      style: TextStyle(
                        fontFamily: kFontFamily,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: textMuted,
                      ),
                    ),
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
