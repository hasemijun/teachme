import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../content.dart';
import '../db.dart';
import '../i18n.dart';
import '../models.dart';
import '../theme.dart';
import '../ui.dart';
import 'home_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _name = TextEditingController();
  final _pin = TextEditingController();
  bool _register = false;
  bool _hidePin = true;
  bool _busy = false;
  Tr? _error;

  @override
  void dispose() {
    _name.dispose();
    _pin.dispose();
    super.dispose();
  }

  Future<void> _submit() {
    final db = AppDb.instance;
    return _signIn(
      () => _register
          ? db.register(_name.text, _pin.text)
          : db.login(_name.text, _pin.text),
    );
  }

  Future<void> _guest() => _signIn(AppDb.instance.continueAsGuest);

  Future<void> _signIn(Future<AppUser> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final user = await action();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => HomeScreen(user: user)),
        (_) => false,
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final s = L.of(context);
    InputDecoration field(String label, {Widget? suffix}) => InputDecoration(
          labelText: label,
          counterText: '',
          fillColor: AppColors.cream,
          suffixIcon: suffix,
        );

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const IconBubble(
                      icon: Icons.school,
                      size: 52,
                      background: AppColors.blue,
                      foreground: Colors.white,
                    ),
                    const SizedBox(width: 12),
                    Text('TeachMe', style: tt.headlineMedium),
                  ],
                ),
                const SizedBox(height: 16),
                const LanguagePicker(),
                const SizedBox(height: 16),
                _hero(s, tt),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.tile,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        _register
                            ? s.t('Gumawa ng Account', 'Create an Account')
                            : s.t('Mag-login', 'Log In'),
                        style: tt.titleLarge,
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _name,
                        textCapitalization: TextCapitalization.words,
                        maxLength: AppDb.maxNameLength,
                        style: tt.bodyLarge,
                        decoration: field(s.t('Pangalan', 'Name')),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _pin,
                        keyboardType: TextInputType.number,
                        obscureText: _hidePin,
                        maxLength: AppDb.pinLength,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        style: tt.bodyLarge,
                        decoration: field(
                          s.t('PIN (6 na numero)', 'PIN (6 digits)'),
                          suffix: IconButton(
                            tooltip: _hidePin
                                ? s.t('Ipakita ang PIN', 'Show PIN')
                                : s.t('Itago ang PIN', 'Hide PIN'),
                            icon: Icon(
                              _hidePin
                                  ? Icons.visibility
                                  : Icons.visibility_off,
                            ),
                            onPressed: () =>
                                setState(() => _hidePin = !_hidePin),
                          ),
                        ),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          s.pick(_error!),
                          textAlign: TextAlign.center,
                          style: tt.bodyMedium?.copyWith(
                            color: Theme.of(context).colorScheme.error,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: _busy ? null : _submit,
                        child: Text(
                          _register
                              ? s.t('Gumawa ng Account', 'Create Account')
                              : s.t('Mag-login', 'Log In'),
                        ),
                      ),
                      const SizedBox(height: 4),
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => setState(() {
                                  _register = !_register;
                                  _error = null;
                                }),
                        child: Text(
                          _register
                              ? s.t('May account na? Mag-login',
                                  'Have an account? Log in')
                              : s.t('Wala pang account? Magrehistro',
                                  'No account yet? Register'),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Expanded(child: DashedDivider()),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        s.t('o', 'or'),
                        style: tt.bodyMedium?.copyWith(color: AppColors.muted),
                      ),
                    ),
                    const Expanded(child: DashedDivider()),
                  ],
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: _busy ? null : _guest,
                  icon: const Icon(Icons.person_outline),
                  label: Text(
                    s.t('Magpatuloy bilang Bisita', 'Continue as Guest'),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  s.t(
                    'Walang kailangang account. Mabubura ang progreso kapag nag-logout.',
                    'No account needed. Your progress is erased when you log out.',
                  ),
                  textAlign: TextAlign.center,
                  style: tt.bodySmall?.copyWith(color: AppColors.muted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Orange welcome card, styled like the summary card on the home screen.
  Widget _hero(L s, TextTheme tt) {
    const label = TextStyle(
      fontSize: 15,
      height: 1.2,
      color: AppColors.onOrangeMuted,
      fontWeight: FontWeight.w500,
    );
    const value = TextStyle(
      fontSize: 22,
      fontWeight: FontWeight.w900,
      color: AppColors.ink,
    );
    Widget stat(String v, String l) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [Text(v, style: value), Text(l, style: label)],
          ),
        );
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 20, 18, 20),
      decoration: BoxDecoration(
        color: AppColors.orange,
        borderRadius: BorderRadius.circular(32),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  s.t(
                    'Matuto ng cellphone nang dahan-dahan',
                    'Learn your phone, one step at a time',
                  ),
                  style: tt.titleLarge?.copyWith(height: 1.15),
                ),
              ),
              const SizedBox(width: 12),
              const IconBubble(icon: Icons.phone_android, size: 56),
            ],
          ),
          const SizedBox(height: 16),
          const DashedDivider(color: Color(0x591F1D1B)),
          const SizedBox(height: 14),
          Row(
            children: [
              stat('${seedLessons.length}', s.t('Aralin', 'Lessons')),
              stat('${seedModules.length}', s.t('Paksa', 'Topics')),
              stat('${AppLang.values.length}', s.t('Wika', 'Languages')),
            ],
          ),
        ],
      ),
    );
  }
}
