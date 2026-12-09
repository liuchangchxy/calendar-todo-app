import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../domain/providers/account_provider.dart';
import '../../../../domain/providers/cloud_sync_provider.dart';
import '../../../../domain/providers/sync_client_provider.dart';
import '../../../../domain/sync/cloud/cloud_sync_settings.dart';
import '../../../../domain/sync/cloud/cloud_webdav_config.dart';
import '../../../../domain/sync/sync_config.dart';
import '../../../../domain/sync/sync_engine.dart';
import '../../../../l10n/r9_settings_strings.dart';
import '../../data.dart';
import '../../primitives.dart';
import '../../tokens.dart';
import 'settings_common.dart';

/// Settings · 账号与同步. Login and registration against the configured
/// server, the sync state in user-facing words, a manual round, the device
/// list and a guarded sign-out.
class R9AccountSettings extends ConsumerStatefulWidget {
  const R9AccountSettings({super.key});

  @override
  ConsumerState<R9AccountSettings> createState() => _R9AccountSettingsState();
}

class _R9AccountSettingsState extends ConsumerState<R9AccountSettings> {
  final _server = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _davUrl = TextEditingController();
  final _davPath = TextEditingController(
    text: CloudWebDavConfig.defaultDocumentPath,
  );
  final _davUser = TextEditingController();
  final _davSecret = TextEditingController();
  bool _seeded = false;
  bool _davSeeded = false;
  bool _davSaving = false;
  bool _switchingSource = false;
  String? _davError;

  @override
  void dispose() {
    _server.dispose();
    _email.dispose();
    _password.dispose();
    _davUrl.dispose();
    _davPath.dispose();
    _davUser.dispose();
    _davSecret.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.r9s;
    final ds = context.r9;
    final auth = ref.watch(accountAuthProvider);
    final state = auth.valueOrNull;
    final serverSync = ref.watch(syncStatusProvider);
    final cloudSync = ref.watch(cloudSyncStatusProvider);
    final davConfig = ref.watch(cloudWebDavConfigProvider).valueOrNull;
    final pendingSync = ref.watch(r9PendingSyncCountProvider).valueOrNull ?? 0;
    final settings = ref.watch(syncSettingsProvider).valueOrNull;
    if (!_seeded && settings?.baseUrl != null) {
      _server.text = settings!.baseUrl!;
      _seeded = true;
    }
    final source = settings?.source ?? CloudSyncSource.daysparkServer;
    final webDav = source == CloudSyncSource.webdav;
    final sync = webDav ? cloudSync : serverSync;
    if (webDav && !_davSeeded && davConfig != null) {
      _davUrl.text = davConfig.baseUrl;
      _davPath.text = davConfig.documentPath;
      _davUser.text = davConfig.username ?? '';
      _davSecret.text = davConfig.password ?? '';
      _davSeeded = true;
    }
    final loggedIn = state?.email != null;
    final configured = webDav
        ? (davConfig?.isComplete ?? false)
        : loggedIn;
    final syncState = r9SyncStateOf(
      configured: configured,
      status: sync,
      pending: pendingSync,
    );

    return R9SettingsScroll(
      children: [
        R9SettingsHeader(title: s.accountTitle, intro: s.accountIntro),
        _sourceSelector(context, s, source),
        const SizedBox(height: 18),
        if (webDav)
          _webDav(context, s, sync, syncState, davConfig)
        else if (auth.isLoading && state == null)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (auth.hasError)
          Row(
            children: [
              Expanded(
                child: Text(
                  s.accountLoadFailed,
                  style: R9Type.body.copyWith(color: ds.danger),
                ),
              ),
              R9Button(
                label: s.retry,
                variant: R9ButtonVariant.ghost,
                small: true,
                onPressed: () => ref.invalidate(accountAuthProvider),
              ),
            ],
          )
        else if (!loggedIn)
          _loggedOut(context, s, state)
        else
          _loggedIn(context, s, state!, sync, syncState, settings?.baseUrl),
      ],
    );
  }

  /// The transport picker. It lives here, not in Settings' nine sections:
  /// §17 keeps account & sync on its own auxiliary page.
  Widget _sourceSelector(
    BuildContext context,
    R9SettingsStrings s,
    CloudSyncSource source,
  ) {
    final busy = _switchingSource || _davSaving;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 6),
          child: Text(
            s.syncSourceTitle,
            style: R9Type.micro.copyWith(
              fontSize: 10.5,
              letterSpacing: 0.06,
              color: context.r9.muted,
            ),
          ),
        ),
        R9SettingsCard(
          children: [
            _SourceRow(
              icon: Icons.dns_outlined,
              title: s.sourceServerTitle,
              subtitle: s.sourceServerSubtitle,
              selected: source == CloudSyncSource.daysparkServer,
              enabled: !busy,
              onTap: () => _selectSource(CloudSyncSource.daysparkServer),
            ),
            _SourceRow(
              icon: Icons.folder_shared_outlined,
              title: s.sourceWebDavTitle,
              subtitle: s.sourceWebDavSubtitle,
              selected: source == CloudSyncSource.webdav,
              enabled: !busy,
              divider: false,
              onTap: () => _selectSource(CloudSyncSource.webdav),
            ),
          ],
        ),
        R9SettingsNote(s.syncSourceNote),
      ],
    );
  }

  Future<void> _selectSource(CloudSyncSource next) async {
    if (_switchingSource || _davSaving) return;
    final current =
        ref.read(syncSettingsProvider).valueOrNull?.source ??
        CloudSyncSource.daysparkServer;
    if (current == next) return;
    setState(() {
      _switchingSource = true;
      _davError = null;
      if (next == CloudSyncSource.webdav) _davSeeded = false;
    });
    try {
      await ref.read(cloudSyncControllerProvider).selectSource(next);
    } finally {
      if (mounted) setState(() => _switchingSource = false);
    }
  }

  Widget _webDav(
    BuildContext context,
    R9SettingsStrings s,
    SyncStatus sync,
    R9SyncState syncState,
    CloudWebDavConfig? config,
  ) {
    final statusText = _statusText(s, syncState);
    final failure = _webDavFailure(s, sync);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        R9SettingsForm(
          children: [
            R9SettingsFormField(
              label: s.webDavAddress,
              controller: _davUrl,
              hint: s.webDavAddressHint,
              keyboardType: TextInputType.url,
            ),
            R9SettingsFormField(
              label: s.webDavPath,
              controller: _davPath,
              hint: s.webDavPathHint,
            ),
            R9SettingsFormField(
              label: s.webDavUsername,
              controller: _davUser,
              hint: s.webDavUsernameHint,
            ),
            R9SettingsFormField(
              label: s.webDavPassword,
              controller: _davSecret,
              hint: s.webDavPasswordHint,
              obscure: true,
            ),
            if (_davError != null) R9SettingsFormError(_davError!),
            if (failure != null) R9SettingsFormError(failure),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            R9Button(
              label: s.save,
              large: true,
              onPressed: _davSaving
                  ? null
                  : () => _saveWebDav(notify: true),
            ),
            const SizedBox(width: 8),
            R9Button(
              label: s.syncNow,
              icon: Icons.sync,
              variant: R9ButtonVariant.primary,
              large: true,
              onPressed: _davSaving ? null : _syncWebDavNow,
            ),
            if (_davSaving) ...[
              const SizedBox(width: 12),
              SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: context.r9.primary,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 18),
        R9SettingsCard(
          children: [
            R9Field(
              label: s.syncStatusLabel,
              value: statusText,
              mutedValue: true,
            ),
            R9Field(
              label: s.lastSyncLabel,
              value: sync.lastSyncAt == null
                  ? s.neverSynced
                  : s.shortDateTime(sync.lastSyncAt!.toLocal()),
              mutedValue: true,
            ),
            R9Field(
              label: s.webDavTarget,
              value: config?.documentUri.toString() ?? s.notSet,
              icon: Icons.link,
            ),
          ],
        ),
        R9SettingsNote(s.webDavSecurityNote),
        R9SettingsNote(s.webDavScopeNote),
      ],
    );
  }

  Future<bool> _saveWebDav({required bool notify}) async {
    final s = context.r9s;
    final raw = _davUrl.text.trim().replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.tryParse(raw);
    if (uri == null ||
        uri.host.isEmpty ||
        (!uri.isScheme('http') && !uri.isScheme('https'))) {
      setState(() => _davError = s.webDavInvalidAddress);
      return false;
    }
    final path = _davPath.text.trim().isEmpty
        ? CloudWebDavConfig.defaultDocumentPath
        : _davPath.text.trim();
    if (!path.startsWith('/')) {
      setState(() => _davError = s.webDavInvalidPath);
      return false;
    }
    setState(() {
      _davSaving = true;
      _davError = null;
    });
    try {
      final username = _davUser.text.trim();
      await ref
          .read(cloudSyncControllerProvider)
          .saveWebDav(
            CloudWebDavConfig(
              baseUrl: raw,
              documentPath: path,
              username: username.isEmpty ? null : username,
              password: _davSecret.text,
            ),
          );
      if (notify && mounted) r9Toast(context, s.webDavSaved);
      return true;
    } catch (error) {
      debugPrint('settings: save WebDAV config failed: $error');
      if (mounted) setState(() => _davError = s.error);
      return false;
    } finally {
      if (mounted) setState(() => _davSaving = false);
    }
  }

  Future<void> _syncWebDavNow() async {
    final s = context.r9s;
    if (!await _saveWebDav(notify: false)) return;
    final ok = await ref.read(cloudSyncControllerProvider).syncNow();
    if (!ok && mounted) r9Toast(context, s.error);
  }

  String? _webDavFailure(R9SettingsStrings s, SyncStatus sync) {
    if (sync.phase != SyncPhase.error) return null;
    final error = sync.lastError;
    if (error == null) return null;
    if (error.contains('ETag')) return s.webDavNoEtag;
    if (error.contains('MKCOL')) return s.webDavFolderFailed;
    if (error.contains('401') || error.contains('403')) {
      return s.webDavUnauthorized;
    }
    return s.webDavSyncFailed;
  }

  Widget _loggedOut(
    BuildContext context,
    R9SettingsStrings s,
    AccountAuthState? state,
  ) {
    final busy = state?.busy ?? false;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // me.js `accountInner`: a `.form` card holds the three rows; the
        // actions follow and the local-first note closes the page.
        R9SettingsForm(
          children: [
            R9SettingsFormField(
              label: s.serverUrl,
              controller: _server,
              hint: s.serverUrlHint,
              keyboardType: TextInputType.url,
            ),
            R9SettingsFormField(
              label: s.email,
              controller: _email,
              hint: s.emailHint,
              keyboardType: TextInputType.emailAddress,
            ),
            R9SettingsFormField(
              label: s.password,
              controller: _password,
              hint: s.passwordHint,
              obscure: true,
            ),
            if (state?.error != null)
              R9SettingsFormError(_errorText(s, state!.error!)),
          ],
        ),
        const SizedBox(height: 16),
        // me.js `form-acts`: 注册 and 登录 split the form's width evenly.
        Row(
          children: [
            Expanded(
              child: R9Button(
                label: s.register,
                large: true,
                stretch: true,
                onPressed: busy
                    ? null
                    : () => _submit(context, registering: true),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: R9Button(
                label: s.login,
                variant: R9ButtonVariant.primary,
                large: true,
                stretch: true,
                onPressed: busy
                    ? null
                    : () => _submit(context, registering: false),
              ),
            ),
            if (busy) ...[
              const SizedBox(width: 12),
              SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: context.r9.primary,
                ),
              ),
            ],
          ],
        ),
        R9SettingsNote(s.localOnlyNote),
        R9SettingsNote(s.accountSignInNote),
      ],
    );
  }

  Widget _loggedIn(
    BuildContext context,
    R9SettingsStrings s,
    AccountAuthState state,
    SyncStatus sync,
    R9SyncState syncState,
    String? baseUrl,
  ) {
    final ds = context.r9;
    final server = baseUrl ?? s.notSet;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        R9SettingsCard(
          children: [
            R9Field(
              label: s.email,
              value: state.email!,
              icon: Icons.person_outline,
            ),
            R9Field(
              label: s.serverLabel,
              value: server,
              icon: Icons.cloud_outlined,
              trailing: R9Button(
                label: s.changeServer,
                small: true,
                variant: R9ButtonVariant.ghost,
                onPressed: state.busy
                    ? null
                    : () => _changeServer(
                        context,
                        server == s.notSet ? '' : server,
                      ),
              ),
            ),
            R9Field(
              label: s.syncStatusLabel,
              value: _statusText(s, syncState),
              mutedValue: true,
            ),
            R9Field(
              label: s.lastSyncLabel,
              value: sync.lastSyncAt == null
                  ? s.neverSynced
                  : s.shortDateTime(sync.lastSyncAt!.toLocal()),
              mutedValue: true,
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            R9Button(
              label: s.syncNow,
              icon: Icons.sync,
              onPressed: () => _syncNow(context, s),
            ),
            const SizedBox(width: 8),
            R9Button(
              label: s.devices,
              onPressed: () => _showDevices(context, s),
            ),
          ],
        ),
        if (sync.lastFailure == SyncFailure.authRequired) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: R9Button(
              label: s.signInAgain,
              variant: R9ButtonVariant.primary,
              onPressed: state.busy ? null : () => _reauthenticate(context, s),
            ),
          ),
        ],
        const SizedBox(height: 20),
        Align(
          alignment: Alignment.centerLeft,
          child: R9Button(
            label: s.logout,
            variant: R9ButtonVariant.danger,
            onPressed: state.busy ? null : () => _logout(context, s),
          ),
        ),
        R9SettingsNote(s.confirmLogoutBody),
        Text(
          s.localOnlyNote,
          style: R9Type.micro.copyWith(color: ds.muted, height: 1.6),
        ),
      ],
    );
  }

  Future<void> _submit(
    BuildContext context, {
    required bool registering,
  }) async {
    final notifier = ref.read(accountAuthProvider.notifier);
    final server = _server.text;
    final email = _email.text;
    final password = _password.text;
    if (registering) {
      await notifier.register(
        serverUrl: server,
        email: email,
        password: password,
      );
    } else {
      await notifier.login(serverUrl: server, email: email, password: password);
    }
    final state = ref.read(accountAuthProvider).valueOrNull;
    if (state?.email != null) _password.clear();
  }

  Future<void> _syncNow(BuildContext context, R9SettingsStrings s) async {
    final engine = ref.read(syncEngineProvider);
    if (engine == null) {
      r9Toast(context, s.error);
      return;
    }
    await engine.requestRound();
  }

  Future<void> _logout(BuildContext context, R9SettingsStrings s) async {
    final confirmed = await r9Confirm(
      context,
      title: s.confirmLogoutTitle,
      body: s.confirmLogoutBody,
      confirmLabel: s.logout,
      danger: true,
    );
    if (!confirmed) return;
    await ref.read(accountAuthProvider.notifier).logout();
  }

  Future<void> _reauthenticate(
    BuildContext context,
    R9SettingsStrings s,
  ) async {
    final confirmed = await r9Confirm(
      context,
      title: s.signInAgain,
      body: s.reauthBody,
      confirmLabel: s.signInAgain,
    );
    if (!confirmed) return;
    await ref.read(accountAuthProvider.notifier).logout();
  }

  Future<void> _changeServer(BuildContext context, String current) async {
    final s = context.r9s;
    final url = await showR9SettingsSheet<String>(
      context,
      title: s.changeServerTitle,
      children: [_ServerEditor(initial: current)],
    );
    if (url == null || !mounted) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await PrefsSyncConfigStore(prefs).save(SyncConfig(baseUrl: url));
      ref.invalidate(syncSettingsProvider);
      ref.invalidate(syncEngineProvider);
      await ref.read(accountAuthProvider.notifier).logout();
      if (!context.mounted) return;
      _server.text = url;
      _seeded = true;
      r9Toast(context, s.changeServerBody);
    } catch (error) {
      debugPrint('settings: change server failed: $error');
      if (context.mounted) r9Toast(context, s.error);
    }
  }

  void _showDevices(BuildContext context, R9SettingsStrings s) {
    showR9SettingsSheet<void>(
      context,
      title: s.devices,
      children: [
        Consumer(
          builder: (ctx, ref, _) {
            final devices = ref.watch(connectedDevicesProvider);
            return devices.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, stack) => Row(
                children: [
                  Expanded(
                    child: Text(
                      s.devicesLoadFailed,
                      style: R9Type.body.copyWith(color: ctx.r9.danger),
                    ),
                  ),
                  R9Button(
                    label: s.retry,
                    variant: R9ButtonVariant.ghost,
                    small: true,
                    onPressed: () => ref.invalidate(connectedDevicesProvider),
                  ),
                ],
              ),
              data: (list) {
                if (list.isEmpty) {
                  return R9SettingsNote(s.devicesEmpty);
                }
                return R9SettingsCard(
                  children: [
                    for (var i = 0; i < list.length; i++)
                      R9Field(
                        label: list[i].name ?? s.deviceUnknown,
                        value: s.deviceLastSeen(
                          s.shortDateTime(list[i].lastSeen.toLocal()),
                        ),
                      ),
                  ],
                );
              },
            );
          },
        ),
      ],
      footer: [
        R9Button(
          label: s.ok,
          variant: R9ButtonVariant.primary,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }

  String _statusText(R9SettingsStrings s, R9SyncState state) {
    return switch (state) {
      R9SyncState.localOnly => s.syncNotSynced,
      R9SyncState.syncing => s.syncSyncing,
      R9SyncState.synced => s.syncSynced,
      R9SyncState.waiting => s.syncNotSynced,
      R9SyncState.offline => s.syncOfflinePending,
      R9SyncState.authRequired => s.syncActionRequired,
      R9SyncState.rejected => s.syncActionRejected,
      R9SyncState.failed => s.syncPhaseError,
    };
  }

  String _errorText(R9SettingsStrings s, AccountAuthError error) {
    return switch (error) {
      AccountAuthError.invalidUrl => s.invalidUrl,
      AccountAuthError.invalidEmail => s.invalidEmail,
      AccountAuthError.passwordRequired => s.passwordRequired,
      AccountAuthError.passwordTooShort => s.passwordTooShort,
      AccountAuthError.emailExists => s.emailExists,
      AccountAuthError.invalidCredentials => s.invalidCredentials,
      AccountAuthError.failed => s.authFailed,
    };
  }
}

class _SourceRow extends StatelessWidget {
  const _SourceRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    this.enabled = true,
    this.divider = true,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;
  final bool enabled;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: Container(
          constraints: const BoxConstraints(minHeight: 58),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
          decoration: BoxDecoration(
            border: divider ? Border(bottom: BorderSide(color: ds.lineSoft)) : null,
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 18,
                color: enabled ? ds.ink : ds.faint,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: R9Type.fieldLabel.copyWith(
                        fontSize: 13,
                        color: enabled ? ds.ink : ds.faint,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: R9Type.meta.copyWith(color: ds.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                selected ? Icons.check_circle : Icons.radio_button_unchecked,
                size: 18,
                color: selected ? ds.primary : ds.faint,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ServerEditor extends StatefulWidget {
  const _ServerEditor({required this.initial});

  final String initial;

  @override
  State<_ServerEditor> createState() => _ServerEditorState();
}

class _ServerEditorState extends State<_ServerEditor> {
  late final TextEditingController _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initial);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _apply() {
    final s = context.r9s;
    final raw = _controller.text.trim();
    final uri = Uri.tryParse(raw);
    if (uri == null ||
        uri.host.isEmpty ||
        (!uri.isScheme('http') && !uri.isScheme('https'))) {
      setState(() => _error = s.invalidUrl);
      return;
    }
    Navigator.of(context).pop(raw.replaceAll(RegExp(r'/+$'), ''));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.r9s;
    final ds = context.r9;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        R9SettingsTextField(
          label: s.serverUrl,
          controller: _controller,
          hint: s.serverUrlHint,
          keyboardType: TextInputType.url,
          autofocus: true,
          onSubmitted: (_) => _apply(),
        ),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(_error!, style: R9Type.meta.copyWith(color: ds.danger)),
        ],
        R9SettingsNote(s.changeServerBody),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            R9Button(
              label: s.cancel,
              variant: R9ButtonVariant.ghost,
              onPressed: () => Navigator.of(context).pop(),
            ),
            const SizedBox(width: 8),
            R9Button(
              label: s.save,
              variant: R9ButtonVariant.primary,
              onPressed: _apply,
            ),
          ],
        ),
      ],
    );
  }
}
