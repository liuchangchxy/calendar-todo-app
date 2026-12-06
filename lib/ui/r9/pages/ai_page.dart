import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../l10n/r9_strings.dart';
import '../../../l10n/r9_ai_strings.dart';
import '../primitives.dart';
import '../state.dart';
import '../tokens.dart';
import 'ai_proposal.dart';
import 'ai_review.dart';

/// R9.1 AI assistant: a local, deterministic proposer over the real store.
///
/// The prototype's surface is not a chat box — it is one sentence, a Review
/// card the user edits before anything is written, and a history of what really
/// landed (me.js). That is what this page draws; the remote-model chat lives in
/// Settings → AI and is a separate, optional surface.
class R9AiPage extends ConsumerStatefulWidget {
  const R9AiPage({super.key});

  @override
  ConsumerState<R9AiPage> createState() => _R9AiPageState();
}

class _R9AiPageState extends ConsumerState<R9AiPage> {
  final _input = TextEditingController();
  bool _busy = false;
  bool _configOpen = false;

  @override
  void dispose() {
    _input.dispose();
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
            result.failed > 0
                ? r9s.aiSomeFailed(first)
                : r9s.aiNothingApplied,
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
    };
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    final records = ref.watch(r9AiProposalsProvider);
    return Column(
      children: [
        _header(context),
        Expanded(
          child: Align(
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
                  Text(
                    r9s.aiLocalTitle,
                    style: R9Type.sectionTitle.copyWith(
                      fontSize: 22,
                      color: ds.ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    r9s.aiLocalIntro,
                    style: R9Type.body.copyWith(color: ds.muted),
                  ),
                  const SizedBox(height: 18),
                  _composeBox(context),
                  if (_configOpen) ...[
                    const SizedBox(height: 14),
                    _configBox(context),
                  ],
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Text(
                        r9s.aiHistory,
                        style: R9Type.rowTitle.copyWith(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: ds.ink,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${records.length}',
                        style: R9Type.meta.copyWith(color: ds.muted),
                      ),
                    ],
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
          ),
        ),
      ],
    );
  }

  Widget _header(BuildContext context) {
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
            r9s.aiLocalTitle,
            style: R9Type.rowTitle.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: ds.ink,
            ),
          ),
          const Spacer(),
          Text(
            r9s.aiProviderLocal,
            style: R9Type.micro.copyWith(color: ds.muted),
          ),
        ],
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
          Row(
            children: [
              R9Button(
                label: _busy ? '…' : r9s.aiGenerate,
                icon: Icons.auto_awesome,
                variant: R9ButtonVariant.primary,
                onPressed: _busy ? null : _generate,
              ),
              const SizedBox(width: 8),
              R9Button(
                label: r9s.aiConfig,
                onPressed: () =>
                    setState(() => _configOpen = !_configOpen),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _configBox(BuildContext context) {
    final ds = context.r9;
    Widget row(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          SizedBox(
            width: 92,
            child: Text(
              label,
              style: R9Type.fieldLabel.copyWith(color: ds.muted),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: R9Type.fieldValue.copyWith(color: ds.ink2),
            ),
          ),
        ],
      ),
    );
    return R9Surface(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            r9s.aiConfigTitle,
            style: R9Type.rowTitle.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: ds.ink,
            ),
          ),
          const SizedBox(height: 4),
          row(r9s.aiProvider, r9s.aiProviderLocal),
          row(r9s.aiBaseUrl, 'https://api.anthropic.com'),
          row(r9s.model, 'claude-sonnet-5-5'),
          const SizedBox(height: 4),
          Text(
            r9s.aiDetectToast,
            style: R9Type.micro.copyWith(
              fontSize: 11,
              height: 1.6,
              color: ds.muted,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              R9Button(
                label: r9s.aiDetect,
                small: true,
                onPressed: () => ScaffoldMessenger.maybeOf(context)
                    ?.showSnackBar(
                      SnackBar(
                        content: Text(r9s.aiDetectToast),
                        behavior: SnackBarBehavior.floating,
                      ),
                    ),
              ),
              const SizedBox(width: 8),
              R9Button(
                label: r9s.aiSaveConfig,
                small: true,
                onPressed: () {
                  setState(() => _configOpen = false);
                  ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                    SnackBar(
                      content: Text(r9s.aiConfigSaved),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
              ),
            ],
          ),
        ],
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
                record.applied
                    ? r9s.aiItemApplied
                    : r9s.aiItemNotApplied,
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
