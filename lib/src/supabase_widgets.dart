import 'package:flutter/material.dart';

import 'supabase_controller.dart';
import 'supabase_strings.dart';

class SupabaseAuthSheet extends StatefulWidget {
  final SmartSupabaseController controller;
  final SupabaseStrings strings;

  const SupabaseAuthSheet({
    super.key,
    required this.controller,
    this.strings = const SupabaseStrings(),
  });

  static Future<bool> show(
    BuildContext context, {
    required SmartSupabaseController controller,
    SupabaseStrings strings = const SupabaseStrings(),
  }) async {
    final res = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => SupabaseAuthSheet(
        controller: controller,
        strings: strings,
      ),
    );
    return res ?? false;
  }

  @override
  State<SupabaseAuthSheet> createState() => _SupabaseAuthSheetState();
}

class _SupabaseAuthSheetState extends State<SupabaseAuthSheet> {
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  bool _signUpMode = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        return Padding(
          padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + inset),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _signUpMode ? s.signUpTitle : s.signInTitle,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 12),
                if (!widget.controller.isConfigured)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      s.offlineSafeModeNote,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                TextField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: s.emailLabel,
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _password,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: s.passwordLabel,
                    border: const OutlineInputBorder(),
                  ),
                ),
                if (widget.controller.lastError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    widget.controller.lastError!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                      fontSize: 12,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: widget.controller.isBusy
                      ? null
                      : () async {
                          final ok = _signUpMode
                              ? await widget.controller.signUpWithEmail(
                                  email: _email.text,
                                  password: _password.text,
                                )
                              : await widget.controller.signInWithEmail(
                                  email: _email.text,
                                  password: _password.text,
                                );
                          if (ok && context.mounted) {
                            Navigator.of(context).pop(true);
                          }
                        },
                  child: Text(
                    _signUpMode ? s.createAccountButton : s.signInButton,
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() => _signUpMode = !_signUpMode),
                  child: Text(
                    _signUpMode ? s.switchToSignInLabel : s.switchToSignUpLabel,
                  ),
                ),
                OutlinedButton(
                  onPressed: () async {
                    await widget.controller.continueOfflineAsGuest();
                    if (context.mounted) {
                      Navigator.of(context).pop(false);
                    }
                  },
                  child: Text(s.continueOfflineGuestButton),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class SupabaseAccountCard extends StatelessWidget {
  final SmartSupabaseController controller;
  final SupabaseStrings strings;
  final Future<void> Function()? onExtraLocalWipe;

  const SupabaseAccountCard({
    super.key,
    required this.controller,
    this.strings = const SupabaseStrings(),
    this.onExtraLocalWipe,
  });

  Future<void> _confirmDeleteAccount(BuildContext context) async {
    final scheme = Theme.of(context).colorScheme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(strings.deleteAccountDialogTitle),
        content: Text(strings.deleteAccountDialogBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(strings.cancelLabel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: scheme.error,
              foregroundColor: scheme.onError,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(strings.confirmDeleteButton),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await controller.deleteMyAccount(extraLocalWipe: onExtraLocalWipe);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.accountDeletedToast)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final session = controller.session;
        return Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      session != null
                          ? Icons.verified_user_outlined
                          : Icons.person_outline_rounded,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        session?.email ?? strings.guestBadgeLabel,
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (session == null)
                  FilledButton.tonalIcon(
                    icon: const Icon(Icons.cloud_outlined, size: 18),
                    label: Text(strings.signInButton),
                    onPressed: () => SupabaseAuthSheet.show(
                      context,
                      controller: controller,
                      strings: strings,
                    ),
                  )
                else
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      OutlinedButton(
                        onPressed: controller.signOut,
                        child: Text(strings.signOutButton),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: scheme.error,
                        ),
                        onPressed: () => _confirmDeleteAccount(context),
                        child: Text(strings.deleteAccountButton),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
