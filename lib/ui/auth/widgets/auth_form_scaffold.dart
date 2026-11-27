import 'package:flutter/material.dart';

import '../../core/themes/app_colors.dart';
import '../../core/themes/app_tokens.dart';
import '../../core/widgets/brand_mark.dart';
import '../../core/widgets/inline_error_banner.dart';

/// Estructura compartida para las pantallas de acceso (Login y Registro).
class AuthFormScaffold extends StatelessWidget {
  const AuthFormScaffold({
    super.key,
    required this.formKey,
    required this.hasSubmittedOnce,
    required this.title,
    required this.subtitle,
    required this.fields,
    required this.submitLabel,
    required this.isBusy,
    required this.onSubmit,
    required this.footerPrompt,
    required this.footerActionLabel,
    required this.onFooterAction,
    this.errorMessage,
    this.onBack,
  });

  final GlobalKey<FormState> formKey;
  final bool hasSubmittedOnce;
  final String title;
  final String subtitle;
  final List<Widget> fields;
  final String submitLabel;
  final bool isBusy;
  final VoidCallback onSubmit;
  final String footerPrompt;
  final String footerActionLabel;
  final VoidCallback onFooterAction;
  final String? errorMessage;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.pageHorizontal,
                vertical: AppSpacing.lg,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight - AppSpacing.lg * 2)
                      .clamp(0, double.infinity),
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                if (onBack != null) ...[
                                  IconButton(
                                    onPressed: isBusy ? null : onBack,
                                    tooltip: 'Volver a iniciar sesión',
                                    constraints: const BoxConstraints(
                                      minWidth: AppSpacing.minTouchTarget,
                                      minHeight: AppSpacing.minTouchTarget,
                                    ),
                                    padding: EdgeInsets.zero,
                                    icon: const Icon(
                                      Icons.arrow_back,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                ],
                                const BrandMark(),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xl),
                            Text(
                              title,
                              style: textTheme.displaySmall?.copyWith(fontSize: 32),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(subtitle, style: textTheme.bodyMedium),
                            const SizedBox(height: AppSpacing.lg),
                            if (errorMessage != null) ...[
                              InlineErrorBanner(message: errorMessage!),
                              const SizedBox(height: AppSpacing.md),
                            ],
                            Form(
                              key: formKey,
                              autovalidateMode: hasSubmittedOnce
                                  ? AutovalidateMode.onUserInteraction
                                  : AutovalidateMode.disabled,
                              child: AutofillGroup(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    ...fields,
                                    const SizedBox(height: AppSpacing.lg),
                                    FilledButton(
                                      onPressed: isBusy ? null : onSubmit,
                                      child: isBusy
                                          ? const SizedBox(
                                              width: 20,
                                              height: 20,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2.2,
                                                color: AppColors.textMuted,
                                              ),
                                            )
                                          : Text(submitLabel),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.lg),
                          child: Center(
                            child: TextButton(
                              onPressed: isBusy ? null : onFooterAction,
                              style: TextButton.styleFrom(
                                minimumSize: const Size(0, AppSpacing.minTouchTarget),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                              ),
                              child: Text.rich(
                                TextSpan(
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                  children: [
                                    TextSpan(text: '$footerPrompt '),
                                    TextSpan(
                                      text: footerActionLabel,
                                      style: const TextStyle(
                                        color: AppColors.primaryText,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
