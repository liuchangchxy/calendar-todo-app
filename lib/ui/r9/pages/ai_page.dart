import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../domain/providers/ai_provider.dart';
import '../../../domain/providers/feature_flags_provider.dart';
import '../../../l10n/r9_strings.dart';
import '../../../l10n/r9_ai_strings.dart';
import '../primitives.dart';
import '../state.dart';
import '../tokens.dart';
import 'ai_proposal.dart';
import 'ai_review.dart';

enum _AiMode { proposal, chat }

/// R9.1 AI assistant.
///
/// Two surfaces share one page:
/// - 提案: the prototype's local, deterministic proposer over the real store —
///   one sentence, a review card, then a guarded write.
/// - 对话: the product's remote chat, using the OpenAI-compatible endpoint and
///   key configured in Settings · AI. Chat never writes records.
class R9AiPage extends ConsumerStatefulWidget {
  const R9AiPage({super.key, this.startInChat = false});

  /// `/ai-chat` opens the remote conversation directly, as the old route did.
  final bool startInChat;

  @override
  ConsumerState<R9AiPage> createState() => _R9AiPageState();
}

class _R9AiPageState extends ConsumerState<R9AiPage> {
  final _input = TextEditingController();
  final _chatInput = TextEditingController();
  final _chatScroll = ScrollController();
  _AiMode _mode = _AiMode.proposal;
  bool _busy = false;
  bool _chatBusy = false;

  @override
  void initState() {
    super.initState();
    _mode = widget.startInChat ? _AiMode.chat : _AiMode.proposal;
  }

  @override
  void dispose() {
    _input.dispose();
    _chatInput.dispose();
    _chatScroll.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    final sentence = _input.text.trim();
    if (sentence.isEmpty || _busy) return;
    setState(() => _busy = true);
    try {
      final items = await ref.read(r9ProposalEngineProvider).propose(sentence);
      if (!mounted) return;
      setState(() => _busy = false);
      if (items.isEmpty) return;
      final result = await showR9ProposalReview(
        context,
        ref,
        sentence: sentence,
        items: items,
      );
      if (!mounted || result == null) return;
      _toastResult(result);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _toastResult(R9ProposalApplyResult result) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    final skipped = result.record.items
        .where((i) => i.status == R9ProposalStatus.skipped)
        .length;
    messenger.hideCurrentSnackBar();
    if (result.applied == 0) {
      final first = result.record.items
          .firstWhere(
            (i) => i.status == R9ProposalStatus.failed,
            orElse: () => result.record.items.first,
          )
          .text;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            result.failed > 0 ? r9s.aiSomeFailed(first) : r9s.aiNothingApplied,
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    messenger.showSnackBar(
      SnackBar(
        content: Text(r9s.aiApplied(result.applied, skipped)),
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: r9s.aiUndoThis,
          onPressed: () => _undo(result.record),
        ),
      ),
    );
    if (result.failed > 0) {
      final first = result.record.items
          .firstWhere(
            (i) => i.status == R9ProposalStatus.failed,
            orElse: () => result.record.items.first,
          )
          .text;
      messenger.showSnackBar(
        SnackBar(
          content: Text(r9s.aiSomeFailed(first)),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 7),
        ),
      );
    }
  }

  Future<void> _undo(R9ProposalRecord record) async {
    final outcome = await undoProposal(ref, record);
    if (!mounted) return;
    final message = switch (outcome) {
      R9UndoOutcome.done => r9s.aiUndone,
      R9UndoOutcome.touched => r9s.aiUndoTouched,
      R9UndoOutcome.recordGone => r9s.aiUndoGone,
      R9UndoOutcome.identityChanged => r9s.aiUndoIdentityChanged,
    };
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  Future<void> _sendChat() async {
    final text = _chatInput.text.trim();
    if (text.isEmpty || _chatBusy) return;
    _chatInput.clear();
    setState(() => _chatBusy = true);
    try {
      await ref.read(aiChatProvider.notifier).sendMessage(text);
    } finally {
      if (mounted) setState(() => _chatBusy = false);
    }
  }

  Future<void> _retryChat() async {
    if (_chatBusy) return;
    setState(() => _chatBusy = true);
    try {
      await ref.read(aiChatProvider.notifier).retry();
    } finally {
      if (mounted) setState(() => _chatBusy = false);
    }
  }

  Future<void> _clearChat() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(r9s.aiChatClear),
        content: Text(r9s.aiChatClearConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(r9s.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(r9s.aiChatClear),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    ref.read(aiChatProvider.notifier).clear();
  }

  void _openAiSettings() {
    ref
        .read(r9WorkspaceProvider.notifier)
        .openOverlay(R9Overlay.settings, settingsSection: 'ai');
  }

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(aiConfigProvider).valueOrNull;
    final flags = ref.watch(featureFlagsProvider).valueOrNull;
    final aiEnabled = flags?.isEnabled(FeatureFlag.aiAssistant) ?? false;
    return Column(
      children: [
        _header(context, config, aiEnabled),
        _modeBar(context),
        Expanded(
          child: _mode == _AiMode.proposal
              ? _proposalBody(context)
              : _chatBody(
                  context,
                  aiEnabled: aiEnabled,
                  configured: config != null,
                ),
        ),
      ],
    );
  }

  Widget _header(BuildContext context, AiConfig? config, bool aiEnabled) {
    final ds = context.r9;
    final desktop = context.r9Desktop;
    final providerLabel = config == null
        ? r9s.aiProviderLocal
        : '${r9s.aiProviderRemote} · ${config.model}';
    final title = Text(
      r9s.aiLocalTitle,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: desktop ? TextAlign.start : TextAlign.center,
      style: R9Type.rowTitle.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: ds.ink,
      ),
    );
    final clear = _mode == _AiMode.chat && ref.watch(aiChatProvider).isNotEmpty
        ? R9IconButton(
            icon: Icons.delete_outline,
            iconSize: 17,
            tooltip: r9s.aiChatClear,
            onPressed: _chatBusy ? null : _clearChat,
          )
        : null;
    return Container(
      // me.js aiView: desktop `.aux-top` (54px) with the title beside the back
      // arrow; phone `.m-sub-top` (52px) centres the title and keeps the
      // provider label as a small right-hand note.
      height: desktop ? 54 : 52,
      padding: EdgeInsets.symmetric(horizontal: desktop ? 18 : 8),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: ds.line)),
      ),
      child: Row(
        children: [
          R9IconButton(
            icon: desktop ? Icons.close : Icons.arrow_back,
            iconSize: 18,
            onPressed: () =>
                ref.read(r9WorkspaceProvider.notifier).closeOverlay(),
          ),
          if (desktop) ...[
            const SizedBox(width: 6),
            Expanded(child: title),
            if (clear != null) clear,
            const SizedBox(width: 6),
            Text(providerLabel, style: R9Type.micro.copyWith(color: ds.muted)),
          ] else ...[
            Expanded(child: Center(child: title)),
            if (clear != null) clear,
            const SizedBox(width: 4),
            Text(
              providerLabel,
              style: R9Type.micro.copyWith(fontSize: 10.5, color: ds.muted),
            ),
          ],
        ],
      ),
    );
  }

  Widget _modeBar(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        context.r9Desktop ? 30 : 20,
        14,
        context.r9Desktop ? 30 : 20,
        0,
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: R9Segmented<_AiMode>(
          value: _mode,
          options: [
            R9SegmentedOption(_AiMode.proposal, r9s.aiModeProposal),
            R9SegmentedOption(_AiMode.chat, r9s.aiModeChat),
          ],
          onChanged: (mode) => setState(() => _mode = mode),
        ),
      ),
    );
  }

  Widget _proposalBody(BuildContext context) {
    final ds = context.r9;
    final records = ref.watch(r9AiProposalsProvider);
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            context.r9Desktop ? 30 : 20,
            18,
            context.r9Desktop ? 30 : 20,
            28,
          ),
          children: [
            Text(
              r9s.aiLocalTitle,
              style: R9Type.sectionTitle.copyWith(fontSize: 22, color: ds.ink),
            ),
            const SizedBox(height: 6),
            Text(
              r9s.aiLocalIntro,
              style: R9Type.body.copyWith(color: ds.muted),
            ),
            const SizedBox(height: 18),
            _composeBox(context),
            const SizedBox(height: 10),
            // me.js `aiInner`: 提案记录 is a `.section-h` — an 11px letterspaced
            // label with the count beside it, not a 13px row title.
            R9SectionHead(
              label: r9s.aiHistory,
              action: Text(
                '${records.length}',
                style: R9Type.meta.copyWith(color: ds.muted),
              ),
            ),
            Text(
              r9s.aiHistoryNote,
              style: R9Type.micro.copyWith(
                fontSize: 10.5,
                height: 1.5,
                color: ds.faint,
              ),
            ),
            const SizedBox(height: 8),
            if (records.isEmpty)
              R9EmptyState(
                title: r9s.aiNoProposals,
                body: r9s.aiNoProposalsBody,
                compact: true,
              )
            else
              for (final record in records.reversed)
                _historyCard(context, record),
          ],
        ),
      ),
    );
  }

  Widget _composeBox(BuildContext context) {
    final ds = context.r9;
    return R9Surface(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            r9s.aiOneLine,
            style: R9Type.fieldLabel.copyWith(color: ds.muted),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _input,
            minLines: 1,
            maxLines: 3,
            onSubmitted: (_) => _generate(),
            style: R9Type.body.copyWith(fontSize: 14, color: ds.ink),
            decoration: InputDecoration(
              hintText: r9s.aiOneLineHint,
              hintStyle: R9Type.body.copyWith(color: ds.faint),
              filled: true,
              fillColor: ds.surface2,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 11,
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
          const SizedBox(height: 10),
          // base.css `.form-acts`: two flex:1 36px buttons across the box.
          Row(
            children: [
              Expanded(
                flex: 1,
                child: R9Button(
                  label: _busy ? '…' : r9s.aiGenerate,
                  icon: Icons.auto_awesome,
                  variant: R9ButtonVariant.primary,
                  large: true,
                  stretch: true,
                  onPressed: _busy ? null : _generate,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: R9Button(
                  label: r9s.aiConfig,
                  large: true,
                  stretch: true,
                  onPressed: _openAiSettings,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chatBody(
    BuildContext context, {
    required bool aiEnabled,
    required bool configured,
  }) {
    if (!aiEnabled || !configured) {
      return Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              context.r9Desktop ? 30 : 20,
              22,
              context.r9Desktop ? 30 : 20,
              28,
            ),
            children: [
              R9EmptyState(
                title: r9s.aiModeChat,
                body: aiEnabled ? r9s.aiChatNeedConfig : r9s.aiChatNeedEnable,
                action: R9Button(
                  label: r9s.aiChatOpenSettings,
                  variant: R9ButtonVariant.primary,
                  onPressed: _openAiSettings,
                ),
              ),
            ],
          ),
        ),
      );
    }
    final ds = context.r9;
    final messages = ref.watch(aiChatProvider);
    final hasError = messages.isNotEmpty && messages.last.isError;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Column(
          children: [
            Expanded(
              child: messages.isEmpty
                  ? ListView(
                      padding: EdgeInsets.fromLTRB(
                        context.r9Desktop ? 30 : 20,
                        22,
                        context.r9Desktop ? 30 : 20,
                        28,
                      ),
                      children: [
                        R9EmptyState(
                          title: r9s.aiChatEmpty,
                          body: r9s.aiChatEmptyBody,
                        ),
                      ],
                    )
                  : ListView.builder(
                      controller: _chatScroll,
                      reverse: true,
                      padding: EdgeInsets.fromLTRB(
                        context.r9Desktop ? 30 : 20,
                        16,
                        context.r9Desktop ? 30 : 20,
                        16,
                      ),
                      itemCount: messages.length + (_chatBusy ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (_chatBusy && index == 0) {
                          return _chatBubble(
                            context,
                            role: 'assistant',
                            text: r9s.aiChatThinking,
                            muted: true,
                          );
                        }
                        final message =
                            messages[messages.length -
                                1 -
                                (index - (_chatBusy ? 1 : 0))];
                        return _chatBubble(
                          context,
                          role: message.role,
                          text: message.isError
                              ? r9s.aiChatFailed
                              : message.content,
                          error: message.isError,
                        );
                      },
                    ),
            ),
            if (hasError)
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: context.r9Desktop ? 30 : 20,
                  ),
                  child: R9Button(
                    label: r9s.aiChatRetry,
                    small: true,
                    onPressed: _chatBusy ? null : _retryChat,
                  ),
                ),
              ),
            Container(
              padding: EdgeInsets.fromLTRB(
                context.r9Desktop ? 30 : 16,
                10,
                context.r9Desktop ? 30 : 16,
                14,
              ),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: ds.line)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _chatInput,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendChat(),
                      style: R9Type.body.copyWith(fontSize: 14, color: ds.ink),
                      decoration: InputDecoration(
                        hintText: r9s.aiChatPlaceholder,
                        hintStyle: R9Type.body.copyWith(color: ds.faint),
                        filled: true,
                        fillColor: ds.surface2,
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
                    label: r9s.aiChatSend,
                    icon: Icons.arrow_upward,
                    variant: R9ButtonVariant.primary,
                    onPressed: _chatBusy ? null : _sendChat,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chatBubble(
    BuildContext context, {
    required String role,
    required String text,
    bool error = false,
    bool muted = false,
  }) {
    final ds = context.r9;
    final mine = role == 'user';
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.fromLTRB(12, 9, 12, 9),
        constraints: const BoxConstraints(maxWidth: 520),
        decoration: BoxDecoration(
          color: error
              ? ds.danger.withValues(alpha: 0.08)
              : mine
              ? ds.primarySoft
              : ds.surface,
          border: Border.all(color: error ? ds.danger : ds.line),
          borderRadius: BorderRadius.circular(R9Size.r5),
        ),
        child: SelectableText(
          text,
          style: R9Type.body.copyWith(
            fontSize: 13.5,
            height: 1.6,
            color: error
                ? ds.danger
                : muted
                ? ds.muted
                : ds.ink,
          ),
        ),
      ),
    );
  }

  Widget _historyCard(BuildContext context, R9ProposalRecord record) {
    final ds = context.r9;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: ds.surface,
        border: Border.all(color: ds.line),
        borderRadius: BorderRadius.circular(R9Size.r5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            record.query,
            style: R9Type.body.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: ds.ink,
            ),
          ),
          const SizedBox(height: 6),
          for (final item in record.items)
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 2),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: ds.surface3,
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: Text(
                      item.kindLabel,
                      style: R9Type.micro.copyWith(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        color: ds.ink2,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      item.text,
                      style: R9Type.micro.copyWith(
                        fontSize: 11.5,
                        color: ds.muted,
                        height: 1.5,
                      ),
                    ),
                  ),
                  if (_statusLabel(item.status) != null) ...[
                    const SizedBox(width: 6),
                    Text(
                      _statusLabel(item.status)!,
                      style: R9Type.micro.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: _statusColor(ds, item.status),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 4),
          Row(
            children: [
              Text(
                record.applied ? r9s.aiItemApplied : r9s.aiItemNotApplied,
                style: R9Type.micro.copyWith(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: record.applied ? ds.ok : ds.muted,
                ),
              ),
              const Spacer(),
              if (record.applied && !record.undone)
                R9Button(
                  label: r9s.aiUndoThis,
                  small: true,
                  variant: R9ButtonVariant.ghost,
                  onPressed: () => _undo(record),
                ),
            ],
          ),
        ],
      ),
    );
  }

  String? _statusLabel(R9ProposalStatus status) => switch (status) {
    R9ProposalStatus.applied => null,
    R9ProposalStatus.skipped => r9s.aiItemSkipped,
    R9ProposalStatus.failed => r9s.aiItemFailed,
    R9ProposalStatus.revoked => r9s.aiItemRevoked,
    R9ProposalStatus.pending => null,
  };

  Color _statusColor(DsColors ds, R9ProposalStatus status) {
    return switch (status) {
      R9ProposalStatus.failed => ds.danger,
      R9ProposalStatus.revoked => ds.muted,
      R9ProposalStatus.skipped => ds.muted,
      _ => ds.muted,
    };
  }
}
