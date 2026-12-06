import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../domain/providers/ai_provider.dart';
import '../../../../domain/providers/feature_flags_provider.dart';
import '../../../../l10n/r9_settings_strings.dart';
import '../../primitives.dart';
import '../../tokens.dart';
import 'settings_common.dart';

/// Settings · AI 助手. The switch owns whether the assistant is on; the form
/// owns the OpenAI-compatible endpoint, key and model.
class R9AiSettings extends ConsumerStatefulWidget {
  const R9AiSettings({super.key});

  @override
  ConsumerState<R9AiSettings> createState() => _R9AiSettingsState();
}

class _R9AiSettingsState extends ConsumerState<R9AiSettings> {
  final _key = TextEditingController();
  final _base = TextEditingController(text: 'https://api.openai.com/v1');
  final _model = TextEditingController(text: 'gpt-4o-mini');
  String? _error;
  bool _saving = false;
  bool _seeded = false;

  @override
  void dispose() {
    _key.dispose();
    _base.dispose();
    _model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.r9s;
    final ds = context.r9;
    final flags = ref.watch(featureFlagsProvider).valueOrNull;
    final enabled = flags?.isEnabled(FeatureFlag.aiAssistant) ?? false;
    final configured = ref.watch(isAiConfiguredProvider).valueOrNull ?? false;
    final existing = ref.watch(aiConfigProvider).valueOrNull;
    if (!_seeded && existing != null) {
      _seeded = true;
      _base.text = existing.baseUrl;
      _model.text = existing.model;
    }

    return R9SettingsScroll(
      children: [
        R9SettingsHeader(title: s.aiTitle, intro: s.aiIntro),
        R9SettingsCard(
          children: [
            R9SettingsToggleRow(
              label: s.enableAi,
              description: s.aiToggleNote,
              value: enabled,
              divider: false,
              onChanged: (value) => ref.read(setFeatureFlagProvider)(
                FeatureFlag.aiAssistant,
                value,
              ),
            ),
          ],
        ),
        R9SectionHead(label: s.aiConfigTitle),
        R9SettingsCard(
          padding: const EdgeInsets.fromLTRB(13, 10, 13, 14),
          children: [
            R9Field(
              label: s.providerLabel,
              value: s.providerValue,
              mutedValue: true,
            ),
            const SizedBox(height: 12),
            R9SettingsTextField(
              label: s.baseUrl,
              controller: _base,
              hint: 'https://api.openai.com/v1',
            ),
            const SizedBox(height: 12),
            R9SettingsTextField(
              label: s.apiKey,
              controller: _key,
              hint: 'sk-…',
              obscure: true,
            ),
            const SizedBox(height: 12),
            R9SettingsTextField(
              label: s.model,
              controller: _model,
              hint: 'gpt-4o-mini',
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: R9Type.meta.copyWith(color: ds.danger)),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                R9Button(
                  label: _saving ? s.saving : s.saveConfig,
                  variant: R9ButtonVariant.primary,
                  onPressed: _saving ? null : () => _save(existing),
                ),
                if (configured) ...[
                  const SizedBox(width: 8),
                  R9Button(
                    label: s.clearConfig,
                    variant: R9ButtonVariant.danger,
                    onPressed: _saving ? null : () => _clear(context, s),
                  ),
                ],
              ],
            ),
            if (configured && existing != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  s.currentConfig(existing.baseUrl, existing.model),
                  style: R9Type.meta.copyWith(color: ds.ok),
                ),
              ),
          ],
        ),
        R9SettingsNote(s.aiConfigNote),
      ],
    );
  }

  Future<void> _save(AiConfig? existing) async {
    final s = context.r9s;
    var key = _key.text.trim();
    if (key.isEmpty) key = existing?.apiKey ?? '';
    if (key.isEmpty) {
      setState(() => _error = s.apiKeyRequired);
      return;
    }
    final base = _base.text.trim().isEmpty
        ? 'https://api.openai.com/v1'
        : _base.text.trim();
    final model = _model.text.trim().isEmpty
        ? 'gpt-4o-mini'
        : _model.text.trim();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(saveAiConfigProvider)(
        apiKey: key,
        baseUrl: base,
        model: model,
      );
      if (!mounted) return;
      _key.clear();
      setState(() => _saving = false);
      r9Toast(context, s.configSaved);
    } catch (error) {
      debugPrint('settings: save AI config failed: $error');
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = s.configSaveFailed;
      });
    }
  }

  Future<void> _clear(BuildContext context, R9SettingsStrings s) async {
    final confirmed = await r9Confirm(
      context,
      title: s.clearConfig,
      body: s.aiConfigNote,
      confirmLabel: s.clearConfig,
      danger: true,
    );
    if (!confirmed) return;
    try {
      await ref.read(deleteAiConfigProvider)();
      if (!context.mounted) return;
      _key.clear();
      r9Toast(context, s.configCleared);
    } catch (error) {
      debugPrint('settings: clear AI config failed: $error');
      if (context.mounted) r9Toast(context, s.error);
    }
  }
}
