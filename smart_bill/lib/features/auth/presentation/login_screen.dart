import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/utils/app_validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_message_banner.dart';
import '../../../core/widgets/app_text_field.dart';
import 'auth_controller.dart';
import 'widgets/auth_layout.dart';

/// Login screen with email, password, validation, and Firebase-ready auth hook.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final success = await ref.read(authControllerProvider.notifier).signIn(
          email: _emailController.text,
          password: _passwordController.text,
        );

    if (success && mounted) {
      context.go(AppRoutes.dashboard);
    }
  }

  void _navigateTo(String route) {
    ref.read(authControllerProvider.notifier).clearMessages();
    context.go(route);
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);

    return AuthLayout(
      title: 'Sign in',
      subtitle: 'Access your SmartBill workspace.',
      footer: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Text("Don't have an account?"),
          TextButton(
            onPressed: authState.isLoading
                ? null
                : () => _navigateTo(AppRoutes.register),
            child: const Text('Create account'),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (authState.errorMessage != null) ...[
              AppMessageBanner.error(
                message: authState.errorMessage!,
                onDismiss: () =>
                    ref.read(authControllerProvider.notifier).clearMessages(),
              ),
              const SizedBox(height: AppConstants.spacingMd),
            ],
            if (authState.successMessage != null) ...[
              AppMessageBanner.success(
                message: authState.successMessage!,
                onDismiss: () =>
                    ref.read(authControllerProvider.notifier).clearMessages(),
              ),
              const SizedBox(height: AppConstants.spacingMd),
            ],
            AppTextField(
              label: 'Email',
              hintText: 'you@company.com',
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              enabled: !authState.isLoading,
              prefixIcon: const Icon(Icons.email_outlined),
              validator: AppValidators.email,
            ),
            const SizedBox(height: AppConstants.spacingMd),
            AppTextField(
              label: 'Password',
              controller: _passwordController,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              enabled: !authState.isLoading,
              onFieldSubmitted: (_) => _submit(),
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                onPressed: () {
                  setState(() => _obscurePassword = !_obscurePassword);
                },
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
              validator: AppValidators.password,
            ),
            const SizedBox(height: AppConstants.spacingXs),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: authState.isLoading
                    ? null
                    : () => _navigateTo(AppRoutes.forgotPassword),
                child: const Text('Forgot password?'),
              ),
            ),
            const SizedBox(height: AppConstants.spacingSm),
            AppButton(
              label: 'Sign In',
              isLoading: authState.isLoading,
              isExpanded: true,
              onPressed: _submit,
            ),
            const SizedBox(height: AppConstants.spacingSm),
            AppButton(
              label: 'Back to Dashboard',
              isOutlined: true,
              isExpanded: true,
              onPressed: authState.isLoading
                  ? null
                  : () => _navigateTo(AppRoutes.dashboard),
            ),
          ],
        ),
      ),
    );
  }
}
