import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../db.dart';
import '../i18n.dart';
import '../models.dart';
import '../theme.dart';
import '../ui.dart';
import 'auth_screen.dart';

/// View and edit the profile, pick the language, reset progress, or log out.
/// A guest can turn the guest profile into an account here.
class ProfileScreen extends StatefulWidget {
  final AppUser user;
  final ValueChanged<AppUser> onChanged;
  const ProfileScreen({super.key, required this.user, required this.onChanged});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late AppUser _user = widget.user;
  late final TextEditingController _name =
      TextEditingController(text: _user.isGuest ? '' : _user.name);
  final _pin = TextEditingController();
  final _currentPin = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _pin.dispose();
    _currentPin.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final s = L.of(context);
    setState(() => _busy = true);
    try {
      final wasGuest = _user.isGuest;
      final updated = wasGuest
          ? await AppDb.instance.convertGuest(_user, _name.text, _pin.text)
          : await AppDb.instance
              .updateProfile(_user,
                  name: _name.text, pin: _pin.text, currentPin: _currentPin.text);
      if (!mounted) return;
      setState(() => _user = updated);
      _pin.clear();
      _currentPin.clear();
      widget.onChanged(updated);
      showMessage(
        context,
        wasGuest
            ? s.t(
                'Nagawa na ang account. Nai-save ang progreso mo.',
                'Account created. Your progress has been kept.',
              )
            : s.t('Nai-save na ang profile.', 'Profile saved.'),
      );
    } on AuthException catch (e) {
      if (mounted) showMessage(context, s.pick(e.message));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirm({
    required String title,
    required String body,
    required String yes,
  }) async {
    final s = L.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body, style: const TextStyle(fontSize: 18)),
        actions: [
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(64, 52)),
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(s.t('Huwag', 'Cancel')),
          ),
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(64, 52)),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(yes),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _resetProgress() async {
    final s = L.of(context);
    final ok = await _confirm(
      title: s.t('Burahin ang progreso?', 'Erase your progress?'),
      body: s.t(
        'Mabubura ang lahat ng natapos na aralin at iskor sa pagsasanay.',
        'All finished lessons and practice scores will be erased.',
      ),
      yes: s.t('Oo, burahin', 'Yes, erase'),
    );
    if (!ok) return;
    await AppDb.instance.resetProgress(_user.id);
    if (mounted) {
      showMessage(context, s.t('Nabura na ang progreso.', 'Progress erased.'));
    }
  }

  Future<void> _logout() async {
    final s = L.of(context);
    if (_user.isGuest) {
      final ok = await _confirm(
        title: s.t('Lumabas bilang bisita?', 'Leave the guest profile?'),
        body: s.t(
          'Mabubura ang progreso ng bisita. Para hindi ito mawala, gumawa muna ng account.',
          'The guest progress will be erased. To keep it, create an account first.',
        ),
        yes: s.t('Oo, lumabas', 'Yes, leave'),
      );
      if (!ok) return;
    }
    await AppDb.instance.logout(_user);
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AuthScreen()),
      (_) => false,
    );
  }

  Widget _section(String title, List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.tile,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final s = L.of(context);
    final guest = _user.isGuest;
    // Fields sit on a tile, so they use the background color to stand out.
    InputDecoration field(String label) => InputDecoration(
          labelText: label,
          counterText: '',
          fillColor: AppColors.cream,
        );

    return Column(
      children: [
        const PageHeader(title: 'Profile'),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.blue,
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        color: AppColors.cream,
                        shape: BoxShape.circle,
                      ),
                      child: UserAvatar(user: _user, size: 64),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _user.displayName(s.lang),
                            style: tt.titleLarge?.copyWith(color: Colors.white),
                          ),
                          Text(
                            guest
                                ? s.t('Bisita (walang account)', 'Guest (no account)')
                                : s.t('May account', 'Account'),
                            style: const TextStyle(
                              fontSize: 17,
                              color: AppColors.cream,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _section(s.t('Wika', 'Language'), [const LanguagePicker(onTile: true)]),
              const SizedBox(height: 14),
              _section(
                s.t('Laki ng Display', 'Display Size'),
                [const DisplaySizeControl()],
              ),
              const SizedBox(height: 14),
              _section(
                guest
                    ? s.t('Gumawa ng Account', 'Create an Account')
                    : s.t('Pangalan at PIN', 'Name and PIN'),
                [
                  if (guest) ...[
                    Text(
                      s.t(
                        'Bisita ka ngayon. Ilagay ang pangalan at PIN para hindi mawala ang progreso mo.',
                        'You are a guest. Enter a name and PIN to keep your progress.',
                      ),
                      style: tt.bodyMedium?.copyWith(color: AppColors.muted),
                    ),
                    const SizedBox(height: 14),
                  ],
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
                    maxLength: AppDb.pinLength,
                    obscureText: true,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: tt.bodyLarge,
                    decoration: field(
                      guest
                          ? s.t('PIN (6 na numero)', 'PIN (6 digits)')
                          : s.t(
                              'Bagong PIN (blangko kung hindi papalitan)',
                              'New PIN (blank to keep current)',
                            ),
                    ),
                  ),
                  if (!guest) ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: _currentPin,
                      keyboardType: TextInputType.number,
                      maxLength: AppDb.pinLength,
                      obscureText: true,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      style: tt.bodyLarge,
                      decoration: field(s.t(
                        'Kasalukuyang PIN (kung papalitan ang PIN)',
                        'Current PIN (only to change the PIN)',
                      )),
                    ),
                  ],
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: _busy ? null : _save,
                    child: Text(
                      guest
                          ? s.t('Gumawa ng Account', 'Create Account')
                          : s.t('I-save', 'Save'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: _resetProgress,
                icon: const Icon(Icons.restart_alt),
                label: Text(s.t('Burahin ang Progreso', 'Erase Progress')),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.orange,
                  foregroundColor: AppColors.ink,
                ),
                onPressed: _logout,
                icon: const Icon(Icons.logout),
                label: Text(
                  guest
                      ? s.t('Lumabas bilang Bisita', 'Leave Guest Profile')
                      : s.t('Mag-logout', 'Log Out'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
