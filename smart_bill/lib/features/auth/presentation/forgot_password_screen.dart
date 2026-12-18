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

/// Forgot password screen for requesting a password reset email.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    await ref
        .read(authControllerProvider.notifier)
        .sendPasswordReset(email: _emailController.text);
  }

  void _navigateToLogin() {
    ref.read(authControllerProvider.notifier).clearMessages();
    context.go(AppRoutes.auth);
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);

    return AuthLayout(
      title: 'Reset password',
      subtitle: 'Enter your email to receive password reset instructions.',
      footer: TextButton(
        onPressed: authState.isLoading ? null : _navigateToLogin,
        child: const Text('Back to Sign in'),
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
              textInputAction: TextInputAction.done,
              enabled: !authState.isLoading,
              onFieldSubmitted: (_) => _submit(),
              prefixIcon: const Icon(Icons.email_outlined),
              validator: AppValidators.email,
            ),
            const SizedBox(height: AppConstants.spacingLg),
            AppButton(
              label: 'Send Reset Link',
              isLoading: authState.isLoading,
              isExpanded: true,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
