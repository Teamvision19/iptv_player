import 'dart:io' show Platform;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_android_tv_text_field/native_textfield_tv.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/di/injection.dart';
import '../../core/remote/remote_panel_service.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/focusable_button.dart';
import '../../data/credential_store.dart';
import '../../data/repositories/repositories.dart';
import '../../l10n/generated/app_localizations.dart';
import 'cubit/import_cubit.dart';

class ImportScreen extends StatefulWidget {
  const ImportScreen({super.key, required this.onImported});

  final VoidCallback onImported;

  @override
  State<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends State<ImportScreen> {
  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ImportCubit(
        sl<PlaylistRepository>(),
        sl<ContentRepository>(),
        credentialStore: sl<CredentialStore>(),
      ),
      child: BlocListener<ImportCubit, ImportState>(
        listener: (context, state) {
          if (state.done) {
            widget.onImported();
          }
        },
        child: _ImportView(),
      ),
    );
  }
}

class _ImportView extends StatefulWidget {
  @override
  State<_ImportView> createState() => _ImportViewState();
}

class _ImportViewState extends State<_ImportView> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = NativeTextFieldController();
  final _passwordController = NativeTextFieldController();
  final _usernameFocus = FocusNode();
  final _passwordFocus = FocusNode();
  bool _passwordVisible = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _usernameFocus.requestFocus();
    });
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _usernameFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: p.bg,
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: Row(
          children: [
            // Lado Esquerdo: Marca e Logótipo Douro Digital TV
            Expanded(
              flex: 4,
              child: Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [p.surface2, p.bg],
                  ),
                  border: const Border(
                    right: BorderSide(color: Colors.white10),
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: p.accent.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                        border: Border.all(color: p.accent, width: 2),
                      ),
                      child: Icon(
                        Icons.live_tv_rounded,
                        size: 54,
                        color: p.accent,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'DOURO DIGITAL TV',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: p.fg,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Introduz os teus dados de acesso',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: p.dim, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ),

            // Lado Direito: Formulário horizontal de Utilizador e Palavra-passe
            Expanded(
              flex: 6,
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 16),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Iniciar Sessão',
                          style: textTheme.titleLarge?.copyWith(
                            color: p.fg,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 18),
                        _field(
                          key: const ValueKey('import-username'),
                          controller: _usernameController,
                          focusNode: _usernameFocus,
                          label: l10n.username,
                          p: p,
                          textTheme: textTheme,
                        ),
                        const SizedBox(height: 14),
                        _field(
                          key: const ValueKey('import-password'),
                          controller: _passwordController,
                          focusNode: _passwordFocus,
                          label: l10n.password,
                          p: p,
                          textTheme: textTheme,
                          obscure: true,
                          isLast: true,
                          suffix: Semantics(
                            label: _passwordVisible
                                ? l10n.hidePassword
                                : l10n.showPassword,
                            child: IconButton(
                              tooltip: _passwordVisible
                                  ? l10n.hidePassword
                                  : l10n.showPassword,
                              icon: Icon(
                                _passwordVisible
                                    ? Icons.visibility_off
                                    : Icons.visibility,
                                color: p.dim,
                              ),
                              onPressed: () => setState(
                                  () => _passwordVisible = !_passwordVisible),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        BlocBuilder<ImportCubit, ImportState>(
                          buildWhen: (a, b) =>
                              a.submitting != b.submitting ||
                              a.error != b.error ||
                              a.failure != b.failure,
                          builder: (context, state) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (state.error != null) ...[
                                  Text(
                                    _failureText(l10n, state),
                                    style: textTheme.bodyMedium
                                        ?.copyWith(color: p.live),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 12),
                                ],
                                _submitButton(
                                    context, state, p, textTheme, l10n),
                              ],
                            );
                          },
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
    );
  }

  Widget _field({
    Key? key,
    required NativeTextFieldController controller,
    required FocusNode focusNode,
    required String label,
    required AppPalette p,
    required TextTheme textTheme,
    bool obscure = false,
    bool isLast = false,
    Widget? suffix,
  }) {
    void onSubmit() {
      if (isLast) {
        focusNode.unfocus();
      } else {
        FocusScope.of(context).nextFocus();
      }
    }

    if (Platform.isAndroid) {
      return AndroidTVTextField(
        key: key,
        focusNode: focusNode,
        controller: controller,
        hint: label,
        height: 58,
        obscureText: obscure,
        showPasswordToggle: obscure,
        backgroundColor: p.surface2,
        textColor: p.fg,
        focusedBorderColor: p.accent,
        unfocusedBorderColor: p.border,
        onSubmitted: (_) => onSubmit(),
      );
    }
    return TextFormField(
      key: key,
      controller: controller,
      focusNode: focusNode,
      obscureText: obscure && !_passwordVisible,
      textInputAction: isLast ? TextInputAction.done : TextInputAction.next,
      onFieldSubmitted: (_) => onSubmit(),
      style: textTheme.bodyLarge?.copyWith(color: p.fg),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: textTheme.bodyMedium?.copyWith(color: p.dim),
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(color: p.border),
          borderRadius: BorderRadius.circular(8),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(color: p.accent, width: 2),
          borderRadius: BorderRadius.circular(8),
        ),
        filled: true,
        fillColor: p.surface2,
        suffixIcon: suffix,
      ),
    );
  }

  Widget _submitButton(
    BuildContext context,
    ImportState state,
    AppPalette p,
    TextTheme textTheme,
    AppLocalizations l10n,
  ) {
    return FocusableButton(
      semanticLabel: l10n.importAction,
      onPressed: state.submitting ? () {} : () => _handleSubmit(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        decoration: BoxDecoration(
          color: state.submitting ? p.surface2 : p.accent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: state.submitting
            ? Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: p.fg),
                ),
              )
            : Center(
                child: Text(
                  'Entrar',
                  style: textTheme.labelLarge?.copyWith(
                    color: p.onAccent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
      ),
    );
  }

  Future<void> _handleSubmit(BuildContext context) async {
    final username = _usernameController.text.trim();
    final password = _passwordController.text.trim();
    final cubit = context.read<ImportCubit>();

    String dns = '';
    if (sl.isRegistered<RemotePanelService>()) {
      final panel = sl<RemotePanelService>();
      if (panel.activeDns == null || panel.activeDns!.isEmpty) {
        await panel.initialize();
      }
      dns = panel.activeDns ?? '';
    }

    cubit.submit(
      name: username.isEmpty ? 'Douro Digital TV' : username,
      serverUrl: dns,
      username: username,
      password: password,
    );
  }
}

String _failureText(AppLocalizations l10n, ImportState state) =>
    switch (state.failure) {
      ImportFailure.connectionRefused => l10n.importErrorRefused,
      ImportFailure.dns => l10n.importErrorDns,
      ImportFailure.timeout => l10n.importErrorTimeout,
      ImportFailure.credentials => l10n.importErrorCredentials,
      ImportFailure.unknown => l10n.importErrorUnknown,
      null => state.error ?? l10n.importErrorUnknown,
    };
