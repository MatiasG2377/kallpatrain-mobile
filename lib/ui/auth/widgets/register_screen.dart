import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../data/repositories/auth_repository.dart';
import '../../../routing/routes.dart';
import '../../core/themes/app_tokens.dart';
import '../../core/widgets/labeled_text_field.dart';
import '../view_models/auth_view_model.dart';
import 'auth_form_scaffold.dart';

/// Pantalla de creación de cuenta (`/register`).
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, this.viewModel});

  final AuthViewModel? viewModel;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  late final AuthViewModel _viewModel;
  late final bool _ownsViewModel;
  bool _hasSubmittedOnce = false;

  @override
  void initState() {
    super.initState();
    _ownsViewModel = widget.viewModel == null;
    _viewModel = widget.viewModel ??
        AuthViewModel(authRepository: context.read<AuthRepository>());
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    if (_ownsViewModel) {
      _viewModel.dispose();
    }
    super.dispose();
  }

  String? _validateConfirmPassword(String? value) {
    if ((value ?? '').isEmpty) {
      return 'Confirma tu contraseña.';
    }
    if (value != _passwordController.text) {
      return 'Las contraseñas no coinciden.';
    }
    return null;
  }

  void _goToLogin() {
    _viewModel.clearError();
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.login);
    }
  }

  Future<void> _submit() async {
    if (!_hasSubmittedOnce) {
      setState(() => _hasSubmittedOnce = true);
    }
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    await _viewModel.register.execute((
      email: _emailController.text,
      password: _passwordController.text,
      fullName: _nameController.text,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_viewModel, _viewModel.register]),
      builder: (context, _) {
        return AuthFormScaffold(
          formKey: _formKey,
          hasSubmittedOnce: _hasSubmittedOnce,
          title: 'Crear cuenta',
          subtitle: 'Empieza tu plan híbrido de fuerza y running.',
          errorMessage: _viewModel.errorMessage,
          submitLabel: 'Crear cuenta',
          isBusy: _viewModel.register.running,
          onSubmit: _submit,
          onBack: _goToLogin,
          footerPrompt: '¿Ya tienes una cuenta?',
          footerActionLabel: 'Inicia sesión',
          onFooterAction: _goToLogin,
          fields: [
            LabeledTextField(
              label: 'Nombre',
              controller: _nameController,
              hintText: 'Ej. Ana Torres',
              keyboardType: TextInputType.name,
              textInputAction: TextInputAction.next,
              textCapitalization: TextCapitalization.words,
              autofillHints: const [AutofillHints.name],
            ),
            const SizedBox(height: AppSpacing.md),
            LabeledTextField(
              label: 'Correo electrónico',
              controller: _emailController,
              hintText: 'tu@correo.com',
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              validator: AuthViewModel.validateEmail,
            ),
            const SizedBox(height: AppSpacing.md),
            PasswordTextField(
              label: 'Contraseña',
              controller: _passwordController,
              hintText: 'Mínimo 8 caracteres',
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.newPassword],
              validator: (value) =>
                  AuthViewModel.validatePassword(value, requireMinLength: true),
            ),
            const SizedBox(height: AppSpacing.md),
            PasswordTextField(
              label: 'Confirmar contraseña',
              controller: _confirmPasswordController,
              hintText: 'Repite tu contraseña',
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.newPassword],
              validator: _validateConfirmPassword,
              onFieldSubmitted: (_) => _submit(),
              toggleTooltipSubject: 'confirmación',
            ),
          ],
        );
      },
    );
  }
}
