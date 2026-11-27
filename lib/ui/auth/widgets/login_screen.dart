import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../data/repositories/auth_repository.dart';
import '../../../routing/routes.dart';
import '../../core/themes/app_tokens.dart';
import '../../core/widgets/labeled_text_field.dart';
import '../view_models/auth_view_model.dart';
import 'auth_form_scaffold.dart';

/// Pantalla de inicio de sesión (`/login`).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.viewModel});

  final AuthViewModel? viewModel;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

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
    _emailController.dispose();
    _passwordController.dispose();
    if (_ownsViewModel) {
      _viewModel.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_hasSubmittedOnce) {
      setState(() => _hasSubmittedOnce = true);
    }
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    await _viewModel.login.execute((
      email: _emailController.text,
      password: _passwordController.text,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_viewModel, _viewModel.login]),
      builder: (context, _) {
        return AuthFormScaffold(
          formKey: _formKey,
          hasSubmittedOnce: _hasSubmittedOnce,
          title: 'Iniciar sesión',
          subtitle: 'Ingresa con tu cuenta para continuar tu entrenamiento.',
          errorMessage: _viewModel.errorMessage,
          submitLabel: 'Entrar',
          isBusy: _viewModel.login.running,
          onSubmit: _submit,
          footerPrompt: '¿Aún no tienes una cuenta?',
          footerActionLabel: 'Regístrate',
          onFooterAction: () {
            _viewModel.clearError();
            context.push(Routes.register);
          },
          fields: [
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
              hintText: 'Ingresa tu contraseña',
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              validator: (value) => AuthViewModel.validatePassword(value),
              onFieldSubmitted: (_) => _submit(),
            ),
          ],
        );
      },
    );
  }
}
