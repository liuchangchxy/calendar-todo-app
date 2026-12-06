import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/providers/ai_provider.dart';
import '../../../domain/providers/ai_scheduler_provider.dart';
import '../../../domain/providers/todos_provider.dart';
import '../../../l10n/r9_strings.dart';
import '../data.dart';
import '../format.dart';
import '../primitives.dart';
import '../state.dart';
import '../tokens.dart';

class R9AiPage extends ConsumerWidget {
  const R9AiPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final configured = ref.watch(isAiConfiguredProvider);
    final messages = ref.watch(aiChatProvider);
    return Column(
      children: [
        _header(context, ref, r9s.aiAssistant, canClear: messages.isNotEmpty),
        Expanded(
          child: configured.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, stack) => _ConfigForm(error: '$error'),
            data: (value) => value ? const _ChatView() : const _ConfigForm(),
          ),
        ),
      ],
    );
  }

  Widget _header(
    BuildContext context,
    WidgetRef ref,
    String title, {
    bool canClear = false,
  }) {
    final ds = context.r9;
    return Container(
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
            title,
            style: R9Type.rowTitle.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: ds.ink,
            ),
          ),
          const Spacer(),
          if (canClear)
            R9IconButton(
              icon: Icons.delete_outline,
              iconSize: 16,
              tooltip: r9s.clearChat,
              onPressed: () => _confirmClear(context, ref),
            ),
          const SizedBox(width: 6),
          Text(
            r9s.openAiCompatible,
            style: R9Type.micro.copyWith(color: ds.muted),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmClear(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: context.r9.scrim,
      builder: (dialogContext) => Dialog(
        backgroundColor: dialogContext.r9.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(R9Size.r6),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 16, 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  r9s.clearChat,
                  style: R9Type.sheetTitle.copyWith(
                    color: dialogContext.r9.ink,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  r9s.clearChatConfirm,
                  style: R9Type.body.copyWith(
                    color: dialogContext.r9.muted,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Spacer(),
                    R9Button(
                      label: r9s.cancel,
                      variant: R9ButtonVariant.ghost,
                      onPressed: () => Navigator.of(dialogContext).pop(false),
                    ),
                    const SizedBox(width: 8),
                    R9Button(
                      label: r9s.clearChatAction,
                      variant: R9ButtonVariant.danger,
                      onPressed: () => Navigator.of(dialogContext).pop(true),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (confirmed == true) ref.read(aiChatProvider.notifier).clear();
  }
}

class _ConfigForm extends ConsumerStatefulWidget {
  const _ConfigForm({this.error});

  final String? error;

  @override
  ConsumerState<_ConfigForm> createState() => _ConfigFormState();
}

class _ConfigFormState extends ConsumerState<_ConfigForm> {
  final _key = TextEditingController();
  final _base = TextEditingController(text: 'https://api.openai.com/v1');
  final _model = TextEditingController(text: 'gpt-4o-mini');
  bool _seeded = false;
  bool _saving = false;

  @override
  void dispose() {
    _key.dispose();
    _base.dispose();
    _model.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_key.text.trim().isEmpty || _saving) return;
    setState(() => _saving = true);
    try {
      await ref.read(saveAiConfigProvider)(
        apiKey: _key.text.trim(),
        baseUrl: _base.text.trim().isEmpty
            ? 'https://api.openai.com/v1'
            : _base.text.trim(),
        model: _model.text.trim().isEmpty ? 'gpt-4o-mini' : _model.text.trim(),
      );
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(r9s.aiConfigSaved)));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(r9s.saveFailed(error))));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    final existing = ref.watch(aiConfigProvider).valueOrNull;
    if (!_seeded && existing != null) {
      _base.text = existing.baseUrl;
      _model.text = existing.model;
      _seeded = true;
    }
    return ListView(
      padding: EdgeInsets.fromLTRB(
        context.r9Desktop ? 30 : 20,
        20,
        context.r9Desktop ? 30 : 20,
        28,
      ),
      children: [
        Text(
          r9s.aiIntro,
          style: R9Type.body.copyWith(color: ds.muted),
        ),
        if (existing != null) ...[
          const SizedBox(height: 10),
          Text(
            r9s.currentConfig(existing.baseUrl, existing.model),
            style: R9Type.meta.copyWith(color: ds.ok),
          ),
        ],
        const SizedBox(height: 18),
        _field(context, 'API Key', _key, 'sk-…', obscure: true),
        const SizedBox(height: 12),
        _field(context, 'Base URL', _base, 'https://api.openai.com/v1'),
        const SizedBox(height: 12),
        _field(context, r9s.model, _model, 'gpt-4o-mini'),
        if (widget.error != null) ...[
          const SizedBox(height: 10),
          Text(widget.error!, style: R9Type.meta.copyWith(color: ds.danger)),
        ],
        const SizedBox(height: 18),
        Row(
          children: [
            R9Button(
              label: _saving ? r9s.saving : r9s.saveConfig,
              variant: R9ButtonVariant.primary,
              onPressed: _saving ? null : _save,
            ),
            if (existing != null) ...[
              const SizedBox(width: 8),
              R9Button(
                label: r9s.deleteConfig,
                variant: R9ButtonVariant.danger,
                onPressed: () async {
                  await ref.read(deleteAiConfigProvider)();
                },
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _field(
    BuildContext context,
    String label,
    TextEditingController controller,
    String hint, {
    bool obscure = false,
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
}

class _ChatView extends ConsumerStatefulWidget {
  const _ChatView();

  @override
  ConsumerState<_ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends ConsumerState<_ChatView> {
  final _input = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    _input.clear();
    await ref.read(aiChatProvider.notifier).sendMessage(text);
    if (mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.animateTo(
            _scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    final messages = ref.watch(aiChatProvider);
    final busy =
        messages.isNotEmpty &&
        messages.last.role == 'assistant' &&
        messages.last.content == '...';
    return Column(
      children: [
        Expanded(
          child: messages.isEmpty
              ? Center(
                  child: R9EmptyState(
                    title: r9s.askSomething,
                    body: r9s.aiEmptyBody,
                    compact: true,
                  ),
                )
              : ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[index];
                    final isLast = index == messages.length - 1;
                    final actionable =
                        isLast &&
                        message.role == 'assistant' &&
                        !message.isError &&
                        message.content != '...';
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Bubble(message: message),
                        if (actionable)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _AiActions(
                              content: message.content,
                              prompt: index > 0 &&
                                      messages[index - 1].role == 'user'
                                  ? messages[index - 1].content
                                  : null,
                            ),
                          ),
                      ],
                    );
                  },
                ),
        ),
        if (messages.isNotEmpty && messages.last.isError)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: R9Button(
              label: r9s.retry,
              small: true,
              onPressed: () => ref.read(aiChatProvider.notifier).retry(),
            ),
          ),
        Container(
          padding: EdgeInsets.fromLTRB(
            context.r9Desktop ? 20 : 12,
            8,
            context.r9Desktop ? 20 : 12,
            12,
          ),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: ds.line)),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _input,
                  minLines: 1,
                  maxLines: 4,
                  onSubmitted: (_) => _send(),
                  style: R9Type.body.copyWith(fontSize: 14, color: ds.ink),
                  decoration: InputDecoration(
                    hintText: r9s.inputMessage,
                    hintStyle: R9Type.body.copyWith(color: ds.faint),
                    filled: true,
                    fillColor: ds.surface,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 11,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(R9Size.r4),
                      borderSide: BorderSide(color: ds.line),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(R9Size.r4),
                      borderSide: BorderSide(color: ds.primary),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              R9Button(
                label: busy ? '…' : r9s.send,
                variant: R9ButtonVariant.primary,
                onPressed: busy ? null : _send,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message});

  final AiChatMessage message;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    final user = message.role == 'user';
    if (message.isError) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(
          r9s.aiNoResponse,
          style: R9Type.meta.copyWith(color: ds.danger),
        ),
      );
    }
    return Align(
      alignment: user ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 560),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: user ? ds.primarySoft : ds.surface,
          border: Border.all(color: user ? ds.primarySoft : ds.line),
          borderRadius: BorderRadius.circular(R9Size.r5),
        ),
        child: SelectableText(
          message.content,
          style: R9Type.body.copyWith(
            color: user ? ds.primary : ds.ink,
            height: 1.55,
          ),
        ),
      ),
    );
  }
}

/// The latest answer can become a real row. Every action opens an editable
/// proposal instead of writing silently: the model parsed a sentence, the user
/// still confirms the row.
class _AiActions extends ConsumerStatefulWidget {
  const _AiActions({required this.content, this.prompt});

  final String content;
  final String? prompt;

  @override
  ConsumerState<_AiActions> createState() => _AiActionsState();
}

class _AiActionsState extends ConsumerState<_AiActions> {
  bool _busy = false;

  String get _input => widget.prompt ?? widget.content;

  void _notice(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _create(String type) async {
    final config = ref.read(aiConfigProvider).value;
    if (config == null || _busy) return;
    setState(() => _busy = true);
    try {
      final result = await ref.read(parseNaturalLanguageProvider)(
        config: config,
        input: _input,
        type: type,
      );
      if (!mounted) return;
      final calendars = ref.read(r9CalendarsProvider);
      if (calendars.isEmpty) {
        _notice(r9s.noCalendarYet);
        return;
      }
      final summary = (result['summary'] as String?)?.trim();
      final notes = (result['description'] as String?)?.trim();
      final workspace = ref.read(r9WorkspaceProvider.notifier);
      if (type == 'event') {
        final start = DateTime.tryParse(result['start'] as String? ?? '');
        final end = DateTime.tryParse(result['end'] as String? ?? '');
        final allDay = result['is_all_day'] == true;
        final anchor = start ?? DateTime.now();
        workspace.openComposer(
          R9ComposerRequest(
            isEvent: true,
            date: r9Day(anchor),
            start: allDay ? null : anchor,
            end: allDay
                ? null
                : (end ?? anchor.add(const Duration(hours: 1))),
            allDay: allDay,
            summary: summary == null || summary.isEmpty ? null : summary,
            notes: notes == null || notes.isEmpty ? null : notes,
          ),
        );
      } else {
        final due = DateTime.tryParse(result['due_date'] as String? ?? '');
        final hasTime = result['due_has_time'] == true;
        workspace.openComposer(
          R9ComposerRequest(
            date: due == null ? null : r9Day(due),
            start: due != null && hasTime ? due : null,
            summary: summary == null || summary.isEmpty ? null : summary,
            notes: notes == null || notes.isEmpty ? null : notes,
            priority: result['priority'] is int
                ? result['priority'] as int
                : 0,
          ),
        );
      }
    } catch (_) {
      _notice(r9s.parseFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _breakDown() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final steps = await ref.read(suggestTaskBreakdownProvider)(_input);
      if (!mounted) return;
      if (steps.isEmpty) {
        _notice(r9s.noSteps);
        return;
      }
      final selected = <int>{for (var i = 0; i < steps.length; i++) i};
      var saving = false;
      final added = await showR9Sheet<int>(
        context,
        desktopDialog: true,
        builder: (sheetContext) => StatefulBuilder(
          builder: (sheetContext, setSheet) {
            final ds = sheetContext.r9;
            return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 12, 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            r9s.breakdownTitle,
                            style: R9Type.sheetTitle.copyWith(color: ds.ink),
                          ),
                        ),
                        R9IconButton(
                          icon: Icons.close,
                          iconSize: 15,
                          onPressed: () => Navigator.of(sheetContext).pop(),
                        ),
                      ],
                    ),
                  ),
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      padding: const EdgeInsets.fromLTRB(12, 0, 16, 8),
                      children: [
                        for (var i = 0; i < steps.length; i++)
                          InkWell(
                            onTap: saving
                                ? null
                                : () => setSheet(() {
                                    if (!selected.remove(i)) selected.add(i);
                                  }),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: Row(
                                children: [
                                  R9Check(
                                    done: selected.contains(i),
                                    onTap: () => setSheet(() {
                                      if (!selected.remove(i)) selected.add(i);
                                    }),
                                  ),
                                  Expanded(
                                    child: Text(
                                      steps[i],
                                      style: R9Type.body.copyWith(
                                        fontSize: 13.5,
                                        color: ds.ink,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(color: ds.lineSoft),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Spacer(),
                        R9Button(
                          label: r9s.cancel,
                          variant: R9ButtonVariant.ghost,
                          onPressed: saving
                              ? null
                              : () => Navigator.of(sheetContext).pop(),
                        ),
                        const SizedBox(width: 8),
                        R9Button(
                          label: r9s.addAll(selected.length),
                          variant: R9ButtonVariant.primary,
                          onPressed: selected.isEmpty || saving
                              ? null
                              : () async {
                                  final calendars = ref.read(
                                    r9CalendarsProvider,
                                  );
                                  if (calendars.isEmpty) return;
                                  final calendar = calendars.values.firstWhere(
                                    (c) => c.isDefault,
                                    orElse: () => calendars.values.first,
                                  );
                                  setSheet(() => saving = true);
                                  var count = 0;
                                  for (final index in selected.toList()
                                    ..sort()) {
                                    await ref.read(createTodoProvider)(
                                      calendarId: calendar.id,
                                      summary: steps[index],
                                      priority: 0,
                                      status: 'NEEDS-ACTION',
                                    );
                                    count++;
                                  }
                                  if (sheetContext.mounted) {
                                    Navigator.of(sheetContext).pop(count);
                                  }
                                },
                        ),
                      ],
                    ),
                  ),
                ],
              );
          },
        ),
      );
      if (added != null) _notice(r9s.addedCount(added));
    } catch (_) {
      _notice(r9s.breakdownFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        R9Button(
          label: r9s.addAsTodo,
          small: true,
          icon: Icons.check_box_outlined,
          onPressed: _busy ? null : () => _create('todo'),
        ),
        R9Button(
          label: r9s.addAsEvent,
          small: true,
          icon: Icons.calendar_today_outlined,
          onPressed: _busy ? null : () => _create('event'),
        ),
        R9Button(
          label: r9s.breakDown,
          small: true,
          variant: R9ButtonVariant.ghost,
          icon: Icons.account_tree_outlined,
          onPressed: _busy ? null : _breakDown,
        ),
      ],
    );
  }
}
