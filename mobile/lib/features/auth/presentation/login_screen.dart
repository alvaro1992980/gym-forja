import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/auth/session_controller.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/error_messages.dart';
import '../../../core/utils/phone.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/phone_field.dart';
import '../../../l10n/generated/app_localizations.dart';

/// How someone signs in.
enum LoginMode {
  /// [R-47] Members: the activation code from the front desk.
  member,

  /// Admin, trainer and kiosk: phone + password (section 9.1 #2).
  staff,
}

/// Canonical activation code (`k7-mp` → `K7MP`), or null if it cannot be one.
String? normalizeActivationCode(String input) {
  final code = input.replaceAll(RegExp(r'[\s-]'), '').toUpperCase();
  return RegExp(r'^[A-HJKMNP-Z2-9]{4}$').hasMatch(code) ? code : null;
}

/// Login: members type their activation code, staff use phone + password.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _code = TextEditingController();
  LoginMode _mode = LoginMode.member;
  String _countryCode = defaultCountryCode;
  bool _obscure = true;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
    final l10n = AppLocalizations.of(context);
    setState(() {
      _submitting = true;
      _error = null;
    });
    final session = ref.read(sessionControllerProvider.notifier);
    try {
      if (_mode == LoginMode.member) {
        await session.activate(normalizeActivationCode(_code.text)!);
      } else {
        await session.signIn(
          phone: normalizePhone(_phone.text, countryCode: _countryCode)!,
          password: _password.text,
        );
      }
      // The router moves on to the next screen.
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        // A member who tried the old password: show the code form.
        if (e.code == 'MEMBER_USE_ACTIVATION_CODE') _mode = LoginMode.member;
        _error = errorMessage(l10n, e);
      });
    } on Object catch (e) {
      if (mounted) setState(() => _error = errorMessage(l10n, e));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final validators = Validators(l10n);
    final theme = Theme.of(context);
    final session = ref.watch(sessionControllerProvider);
    final replaced =
        _error == null &&
        session is SessionSignedOut &&
        session.reason == 'SESSION_REPLACED';
    final error = _error ?? (replaced ? l10n.loginSessionReplaced : null);
    final member = _mode == LoginMode.member;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: AutofillGroup(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Icon(
                        Icons.fitness_center,
                        size: 64,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        l10n.loginTitle,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 8),
                      const SizedBox(height: 24),
                      SegmentedButton<LoginMode>(
                        key: const Key('login.mode'),
                        segments: [
                          ButtonSegment(
                            value: LoginMode.member,
                            icon: const Icon(Icons.badge_outlined),
                            label: Text(
                              l10n.loginModeMember,
                              key: const Key('login.mode.member'),
                            ),
                          ),
                          ButtonSegment(
                            value: LoginMode.staff,
                            icon: const Icon(Icons.admin_panel_settings),
                            label: Text(
                              l10n.loginModeStaff,
                              key: const Key('login.mode.staff'),
                            ),
                          ),
                        ],
                        selected: {_mode},
                        onSelectionChanged: (s) => setState(() {
                          _mode = s.single;
                          _error = null;
                        }),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        member
                            ? l10n.loginCodeSubtitle
                            : l10n.loginStaffSubtitle,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 24),
                      if (member)
                        TextFormField(
                          key: const Key('login.code'),
                          controller: _code,
                          autofocus: true,
                          textAlign: TextAlign.center,
                          textCapitalization: TextCapitalization.characters,
                          autocorrect: false,
                          enableSuggestions: false,
                          textInputAction: TextInputAction.done,
                          inputFormatters: [
                            LengthLimitingTextInputFormatter(9),
                            TextInputFormatter.withFunction(
                              (_, v) => v.copyWith(text: v.text.toUpperCase()),
                            ),
                          ],
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontFamily: 'monospace',
                            letterSpacing: 8,
                          ),
                          onFieldSubmitted: (_) => _submit(),
                          decoration: InputDecoration(
                            labelText: l10n.loginCodeLabel,
                            hintText: 'K7MP',
                          ),
                          validator: (v) =>
                              normalizeActivationCode(v ?? '') == null
                              ? l10n.loginCodeInvalid
                              : null,
                        )
                      else ...[
                        PhoneField(
                          key: const Key('login.phone'),
                          controller: _phone,
                          countryCode: _countryCode,
                          autofill: true,
                          onCountryCodeChanged: (code) =>
                              setState(() => _countryCode = code),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          key: const Key('login.password'),
                          controller: _password,
                          obscureText: _obscure,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.password],
                          onFieldSubmitted: (_) => _submit(),
                          decoration: InputDecoration(
                            labelText: l10n.loginPasswordLabel,
                            suffixIcon: IconButton(
                              tooltip: _obscure
                                  ? l10n.loginShowPassword
                                  : l10n.loginHidePassword,
                              icon: Icon(
                                _obscure
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                              onPressed: () =>
                                  setState(() => _obscure = !_obscure),
                            ),
                          ),
                          validator: validators.password,
                        ),
                      ],
                      if (error != null) ...[
                        const SizedBox(height: 16),
                        Text(
                          error,
                          key: const Key('login.error'),
                          textAlign: TextAlign.center,
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                      ],
                      const SizedBox(height: 24),
                      FilledButton(
                        key: const Key('login.submit'),
                        onPressed: _submitting ? null : _submit,
                        child: _submitting
                            ? const SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(l10n.loginSubmit),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
