import 'package:flutter/material.dart';
import 'package:hex_erp/core/config/app_strings.dart';
import 'package:hex_erp/core/services/storage_service.dart';
import 'package:hex_erp/core/theme/app_theme.dart';
import 'package:hex_erp/core/widgets/app_button.dart';
import 'package:hex_erp/core/widgets/app_text_field.dart';

/// Reusable authentication form supporting login (Password or PIN) and registration modes.
class AuthForm extends StatefulWidget {
  final bool isRegister;
  final bool isLoading;
  final Future<void> Function({
    required String email,
    required String password,
    String? name,
    bool isPin,
  }) onSubmit;

  const AuthForm({
    super.key,
    this.isRegister = false,
    this.isLoading = false,
    required this.onSubmit,
  });

  @override
  State<AuthForm> createState() => _AuthFormState();
}

class _AuthFormState extends State<AuthForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _companyIdController = TextEditingController();
  final _userIdController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _usePin = false;

  @override
  void initState() {
    super.initState();
    try {
      _companyIdController.text = StorageService.instance.getCompanyId();
    } catch (_) {
      _companyIdController.text = 'demo-company';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _companyIdController.dispose();
    _userIdController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (_formKey.currentState?.validate() ?? false) {
      final companyId = _companyIdController.text.trim();
      if (companyId.isNotEmpty) {
        try {
          await StorageService.instance.setCompanyId(companyId);
        } catch (_) {}
      }
      await widget.onSubmit(
        email: _userIdController.text.trim(),
        password: _passwordController.text,
        name: widget.isRegister ? _nameController.text.trim() : null,
        isPin: !widget.isRegister && _usePin,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = theme.extension<AppSemanticColors>();
    final border = semantic?.border ?? colorScheme.outline;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!widget.isRegister) ...[
            Container(
              decoration: BoxDecoration(
                color: theme.scaffoldBackgroundColor,
                borderRadius: BorderRadius.circular(kRadius),
                border: Border.all(color: border),
              ),
              padding: const EdgeInsets.all(3),
              child: Row(
                children: [
                  Expanded(
                    child: _ModeTab(
                      label: 'Password',
                      selected: !_usePin,
                      onTap: () {
                        setState(() {
                          _usePin = false;
                          _passwordController.clear();
                        });
                      },
                    ),
                  ),
                  Expanded(
                    child: _ModeTab(
                      label: 'PIN',
                      selected: _usePin,
                      onTap: () {
                        setState(() {
                          _usePin = true;
                          _passwordController.clear();
                        });
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          if (widget.isRegister) ...[
            AppTextField(
              controller: _nameController,
              label: AppStrings.nameLabel,
              placeholder: 'Demo Admin',
              prefixIcon: Icons.person_outline,
              isRequired: true,
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return 'Name is required';
                }
                if (val.trim().length < 2) {
                  return 'Name must be at least 2 characters';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
          ],
          AppTextField(
            controller: _companyIdController,
            label: AppStrings.companyIdLabel,
            placeholder: 'demo-company',
            keyboardType: TextInputType.text,
            prefixIcon: Icons.business_outlined,
            isRequired: true,
            validator: (val) {
              if (val == null || val.trim().isEmpty) {
                return 'Company ID is required';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          AppTextField(
            controller: _userIdController,
            label: AppStrings.userIdLabel,
            placeholder: 'admin',
            keyboardType: TextInputType.text,
            prefixIcon: Icons.badge_outlined,
            isRequired: true,
            validator: (val) {
              if (val == null || val.trim().isEmpty) {
                return 'User ID is required';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          AppTextField(
            controller: _passwordController,
            label: (!widget.isRegister && _usePin)
                ? AppStrings.pinLabel
                : AppStrings.passwordLabel,
            placeholder: (!widget.isRegister && _usePin) ? '••••' : '••••••••',
            keyboardType: (!widget.isRegister && _usePin)
                ? TextInputType.number
                : TextInputType.text,
            isPassword: true,
            prefixIcon: (!widget.isRegister && _usePin)
                ? Icons.pin_outlined
                : Icons.lock_outline,
            isRequired: true,
            onFieldSubmitted: (_) => _handleSubmit(),
            validator: (val) {
              if (val == null || val.isEmpty) {
                return _usePin ? 'PIN is required' : 'Password is required';
              }
              if (!widget.isRegister && _usePin) {
                if (val.length < 4) {
                  return 'PIN must be at least 4 digits';
                }
              } else if (val.length < 6) {
                return 'Password must be at least 6 characters';
              }
              return null;
            },
          ),
          const SizedBox(height: 24),
          AppButton(
            label: widget.isRegister
                ? AppStrings.registerButton
                : AppStrings.loginButton,
            isLoading: widget.isLoading,
            onPressed: _handleSubmit,
          ),
        ],
      ),
    );
  }
}

class _ModeTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ModeTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: selected ? colorScheme.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(kRadius - 2),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontFamily: kFontFamily,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : colorScheme.onSurface.withValues(alpha: 0.7),
          ),
        ),
      ),
    );
  }
}
