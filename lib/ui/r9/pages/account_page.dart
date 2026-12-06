import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/providers/account_provider.dart';
import '../../../domain/providers/sync_client_provider.dart';
import '../../../domain/sync/sync_engine.dart';
import '../../../l10n/r9_strings.dart';
import '../format.dart';
import '../primitives.dart';
import '../state.dart';
import '../tokens.dart';

class R9AccountPage extends ConsumerStatefulWidget {
  const R9AccountPage({super.key});

  @override
  ConsumerState<R9AccountPage> createState() => _R9AccountPageState();
}

class _R9AccountPageState extends ConsumerState<R9AccountPage> {
  final _server = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _seeded = false;

  @override
  void dispose() {
    _server.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    final auth = ref.watch(accountAuthProvider);
    final state = auth.valueOrNull;
    final sync = ref.watch(syncStatusProvider);
    final settings = ref.watch(syncSettingsProvider).valueOrNull;
    if (!_seeded && settings?.baseUrl != null) {
      _server.text = settings!.baseUrl!;
      _seeded = true;
    }

    final loggedIn = state?.email != null;
    return Column(
      children: [
        Container(
          height: 54,
          padding: EdgeInsets.symmetric(horizontal: context.r9Desktop ? 18 : 8),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: ds.line)),
          ),
          child: Row(
            children: [
              R9IconButton(
                icon: context.r9Desktop ? Icons.close : Icons.arrow_back,
                iconSize: 18,
                onPressed: () =>
                    ref.read(r9WorkspaceProvider.notifier).closeOverlay(),
              ),
              const SizedBox(width: 6),
              Text(
                r9s.accountAndSync,
                style: R9Type.rowTitle.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: ds.ink,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              // Prototype `.aux-in>*` clamps the account body to 640px.
              constraints: const BoxConstraints(maxWidth: 640),
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  context.r9Desktop ? 30 : 20,
                  20,
                  context.r9Desktop ? 30 : 20,
                  32,
                ),
                children: loggedIn
                ? [
                    R9Field(
                      label: r9s.account,
                      value: state!.email!,
                      icon: Icons.person_outline,
                    ),
                    R9Field(
                      label: r9s.server,
                      value: sync.baseUrlLabel(settings?.baseUrl),
                      icon: Icons.cloud_outlined,
                    ),
                    R9Field(
                      label: r9s.status,
                      value: sync.lastSyncAt == null
                          ? r9s.waitingFirstSync
                          : r9s.lastSync(
                              r9Md(sync.lastSyncAt!),
                              r9Clock(sync.lastSyncAt!),
                            ),
                      mutedValue: true,
                    ),
                    if (sync.lastError != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          r9s.syncNotice(sync.lastError!),
                          style: R9Type.meta.copyWith(color: ds.danger),
                        ),
                      ),
                    const SizedBox(height: 20),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: R9Button(
                        label: r9s.signOut,
                        variant: R9ButtonVariant.danger,
                        onPressed: state.busy
                            ? null
                            : () => ref
                                  .read(accountAuthProvider.notifier)
                                  .logout(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      r9s.signOutNote,
                      style: R9Type.meta.copyWith(color: ds.muted),
                    ),
                  ]
                : [
                    Text(
                      r9s.loginIntro,
                      style: R9Type.body.copyWith(color: ds.muted),
                    ),
                    const SizedBox(height: 18),
                    _input(
                      context,
                      label: r9s.server,
                      controller: _server,
                      hint: 'https://sync.dayspark.app',
                      keyboardType: TextInputType.url,
                    ),
                    const SizedBox(height: 12),
                    _input(
                      context,
                      label: r9s.email,
                      controller: _email,
                      hint: 'you@example.com',
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 12),
                    _input(
                      context,
                      label: r9s.password,
                      controller: _password,
                      hint: r9s.atLeast8,
                      obscure: true,
                    ),
                    if (state?.error != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        _errorText(state!.error!),
                        style: R9Type.meta.copyWith(color: ds.danger),
                      ),
                    ],
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        R9Button(
                          label: r9s.signIn,
                          variant: R9ButtonVariant.primary,
                          onPressed: state?.busy == true
                              ? null
                              : () => ref
                                    .read(accountAuthProvider.notifier)
                                    .login(
                                      serverUrl: _server.text,
                                      email: _email.text,
                                      password: _password.text,
                                    ),
                        ),
                        const SizedBox(width: 8),
                        R9Button(
                          label: r9s.signUp,
                          onPressed: state?.busy == true
                              ? null
                              : () => ref
                                    .read(accountAuthProvider.notifier)
                                    .register(
                                      serverUrl: _server.text,
                                      email: _email.text,
                                      password: _password.text,
                                    ),
                        ),
                        if (state?.busy == true) ...[
                          const SizedBox(width: 12),
                          const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      r9s.loginNote,
                      style: R9Type.meta.copyWith(color: ds.muted),
                    ),
                  ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _input(
    BuildContext context, {
    required String label,
    required TextEditingController controller,
    String? hint,
    bool obscure = false,
    TextInputType? keyboardType,
  }) {
    final ds = context.r9;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: R9Type.fieldLabel.copyWith(color: ds.muted)),
        const SizedBox(height: 5),
        TextField(
          controller: controller,
          obscureText: obscure,
          keyboardType: keyboardType,
          style: R9Type.fieldValue.copyWith(color: ds.ink),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: R9Type.fieldValue.copyWith(color: ds.faint),
            filled: true,
            fillColor: ds.surface,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 12,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(R9Size.r3),
              borderSide: BorderSide(color: ds.line),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(R9Size.r3),
              borderSide: BorderSide(color: ds.primary),
            ),
          ),
        ),
      ],
    );
  }

  String _errorText(AccountAuthError error) => switch (error) {
    AccountAuthError.invalidUrl => r9s.invalidUrl,
    AccountAuthError.invalidEmail => r9s.invalidEmail,
    AccountAuthError.passwordRequired => r9s.passwordRequired,
    AccountAuthError.passwordTooShort => r9s.passwordTooShort,
    AccountAuthError.emailExists => r9s.emailExists,
    AccountAuthError.invalidCredentials => r9s.invalidCredentials,
    AccountAuthError.failed => r9s.connectionFailed,
  };
}

extension _SyncLabel on SyncStatus {
  String baseUrlLabel(String? baseUrl) =>
      baseUrl == null || baseUrl.isEmpty ? r9s.notConfigured : baseUrl;
}
