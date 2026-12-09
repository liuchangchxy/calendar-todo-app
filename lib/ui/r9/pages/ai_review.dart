import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/r9_strings.dart';
import '../../../l10n/r9_ai_strings.dart';
import '../data.dart';
import '../format.dart';
import '../primitives.dart';
import '../tokens.dart';
import 'ai_proposal.dart';
import 'editors.dart';

/// The Review card. Every proposal passes through here before anything is
/// written (me.js `review`).
///
/// Items are editable where the prototype makes them editable, skippable
/// everywhere, and validated against the values the user currently sees — never
/// against the stale proposal (R47/U163/U198). Apply keeps this card open on
/// failure so the user can retry without re-typing (U47).
Future<R9ProposalApplyResult?> showR9ProposalReview(
  BuildContext context,
  WidgetRef ref, {
  required String sentence,
  required List<R9ProposalItem> items,
}) {
  return showR9Sheet<R9ProposalApplyResult>(
    context,
    desktopDialog: true,
    builder: (sheetContext) => _ReviewCard(sentence: sentence, items: items),
  );
}

class _ReviewCard extends ConsumerStatefulWidget {
  const _ReviewCard({required this.sentence, required this.items});

  final String sentence;
  final List<R9ProposalItem> items;

  @override
  ConsumerState<_ReviewCard> createState() => _ReviewCardState();
}

class _ReviewCardState extends ConsumerState<_ReviewCard> {
  late final List<R9ProposalItem> _items = widget.items
      .map((i) => i.copy())
      .toList();
  final _title = <int, TextEditingController>{};
  final _start = <int, TextEditingController>{};
  final _end = <int, TextEditingController>{};
  final _due = <int, TextEditingController>{};
  final _place = <int, TextEditingController>{};
  final _alloc = <int, TextEditingController>{};
  final _errors = <int, String>{};
  String? _applyError;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    for (var i = 0; i < _items.length; i++) {
      final item = _items[i];
      if (item.kind == R9ProposalKind.todo ||
          item.kind == R9ProposalKind.event) {
        _title[i] = TextEditingController(text: item.title);
      }
      if (item.kind == R9ProposalKind.event) {
        _start[i] = TextEditingController(text: _stamp(item.eventStart));
        _end[i] = TextEditingController(text: _stamp(item.eventEnd));
        _place[i] = TextEditingController(text: item.location);
      }
      if (item.kind == R9ProposalKind.todo) {
        _due[i] = TextEditingController(text: _dueText(item));
      }
      if (item.kind == R9ProposalKind.allocation) {
        _alloc[i] = TextEditingController(
          text:
              '${_stamp(item.allocStart)!.replaceFirst(' ', ' ')}'
              '–${_clock(item.allocEnd)}',
        );
      }
    }
  }

  @override
  void dispose() {
    for (final list in [_title, _start, _end, _due, _place, _alloc]) {
      for (final controller in list.values) {
        controller.dispose();
      }
    }
    super.dispose();
  }

  static String? _stamp(DateTime? value) {
    if (value == null) return null;
    return '${value.year.toString().padLeft(4, '0')}-'
        '${value.month.toString().padLeft(2, '0')}-'
        '${value.day.toString().padLeft(2, '0')} '
        '${r9Clock(value)}';
  }

  static String _clock(DateTime? value) => value == null ? '' : r9Clock(value);

  String _dueText(R9ProposalItem item) {
    final due = item.due;
    if (due == null) return r9s.aiReminderNone;
    // The field is an editable stamp, so it must round-trip through
    // `_parseStamp` — a localized date here would be unreadable to the same
    // card's validator. Localized wording appears in the history, not here.
    return item.dueHasTime ? _stamp(due)! : _stamp(due)!.split(' ').first;
  }

  /// Parse the structured "YYYY-MM-DD HH:MM" value the card shows. A value the
  /// user really typed as natural language falls back to the shared parser
  /// (U163), never through it first.
  DateTime? _parseStamp(String raw, {bool requireClock = false}) {
    final text = raw.trim();
    if (text.isEmpty) return null;
    final m = RegExp(
      r'^(\d{4})-(\d{1,2})-(\d{1,2})(?:[ T](\d{1,2}):(\d{2}))?$',
    ).firstMatch(text);
    if (m != null) {
      final hasClock = m.group(4) != null;
      if (requireClock && !hasClock) return null;
      final hour = hasClock ? int.parse(m.group(4)!) : 0;
      final minute = hasClock ? int.parse(m.group(5)!) : 0;
      final probe = DateTime(
        int.parse(m.group(1)!),
        int.parse(m.group(2)!),
        int.parse(m.group(3)!),
        hour,
        minute,
      );
      if (probe.month != int.parse(m.group(2)!) ||
          probe.day != int.parse(m.group(3)!)) {
        return null;
      }
      return probe;
    }
    return null;
  }

  String? _validate(int index) {
    final item = _items[index];
    if (!item.editable || item.skip) return null;
    if (item.kind == R9ProposalKind.event || item.kind == R9ProposalKind.todo) {
      if ((_title[index]?.text ?? '').trim().isEmpty) {
        return r9s.aiTitleEmpty;
      }
    }
    if (item.kind == R9ProposalKind.event) {
      final start = _parseStamp(_start[index]?.text ?? '', requireClock: true);
      if (start == null) return r9s.aiTimeNeedsClock;
      final end = _parseStamp(_end[index]?.text ?? '', requireClock: true);
      if (end == null) return r9s.aiEndNeedsClock;
      if (!end.isAfter(start)) return r9s.aiEndBeforeStart;
    }
    if (item.kind == R9ProposalKind.todo) {
      final raw = (_due[index]?.text ?? '').trim();
      if (raw.isNotEmpty && raw != r9s.aiReminderNone) {
        if (_parseStamp(raw) == null) return r9s.aiDueInvalid;
      }
    }
    if (item.kind == R9ProposalKind.allocation) {
      if (!_parseAlloc(_alloc[index]?.text ?? '')) return r9s.aiAllocInvalid;
      final todo = item.todoId;
      if (todo != null && _isRecurringTodo(todo)) {
        // A recurring target must name the occurrence it is scheduled on
        // (R45/U161) — a stale non-empty date is not enough.
        final date = item.occurrenceDate;
        if (date == null) return r9s.aiAllocNeedsOccurrence;
      }
    }
    return null;
  }

  bool _isRecurringTodo(int id) {
    final todos = ref.read(r9AiTodosForReviewProvider).valueOrNull ?? const [];
    for (final todo in todos) {
      if (todo.id == id) return r9TodoRecurring(todo);
    }
    return false;
  }

  bool _parseAlloc(String raw) {
    final m = RegExp(
      r'(\d{1,2}:\d{2})\s*[–-]\s*(\d{1,2}:\d{2})',
    ).firstMatch(raw.trim());
    return m != null;
  }

  void _readBack(int index) {
    final item = _items[index];
    final title = _title[index];
    if (title != null) item.title = title.text.trim();
    if (item.kind == R9ProposalKind.event) {
      final start = _parseStamp(_start[index]?.text ?? '', requireClock: true);
      final end = _parseStamp(_end[index]?.text ?? '', requireClock: true);
      if (start != null) item.eventStart = start;
      if (end != null) item.eventEnd = end;
      item.location = _place[index]?.text.trim() ?? '';
    }
    if (item.kind == R9ProposalKind.todo) {
      final raw = (_due[index]?.text ?? '').trim();
      if (raw.isEmpty || raw == r9s.aiReminderNone) {
        item.due = null;
        item.dueHasTime = false;
      } else {
        final due = _parseStamp(raw);
        if (due != null) {
          item.due = due;
          item.dueHasTime = raw.contains(':');
        }
      }
    }
    if (item.kind == R9ProposalKind.allocation) {
      final m = RegExp(
        r'(\d{1,2}):(\d{2})\s*[–-]\s*(\d{1,2}):(\d{2})',
      ).firstMatch(_alloc[index]?.text ?? '');
      if (m != null) {
        final base = item.allocStart ?? DateTime.now();
        final start = DateTime(
          base.year,
          base.month,
          base.day,
          int.parse(m.group(1)!),
          int.parse(m.group(2)!),
        );
        var end = DateTime(
          base.year,
          base.month,
          base.day,
          int.parse(m.group(3)!),
          int.parse(m.group(4)!),
        );
        if (!end.isAfter(start)) end = end.add(const Duration(days: 1));
        item.allocStart = start;
        item.allocEnd = end;
      }
    }
  }

  Future<void> _pickOccurrence(int index) async {
    final item = _items[index];
    final todoId = item.todoId;
    if (todoId == null) return;
    final todos = ref.read(r9AiTodosForReviewProvider).valueOrNull ?? const [];
    final todo = todos.where((t) => t.id == todoId).firstOrNull;
    if (todo == null) return;
    _readBack(index);
    final chosen = await showR9OccurrencePicker(context, ref, todo: todo);
    if (!mounted) return;
    if (chosen == null) {
      // A cancelled picker returns to this same card with every field intact.
      setState(() {});
      return;
    }
    final date = r9Day(
      chosen.occurrence.resolvedStartInstant ??
          item.allocStart ??
          DateTime.now(),
    );
    setState(() {
      item.occurrenceDate = date;
      _errors.remove(index);
    });
  }

  Future<void> _apply() async {
    if (_busy) return;
    var valid = true;
    final errors = <int, String>{};
    for (var i = 0; i < _items.length; i++) {
      final message = _validate(i);
      if (message != null) {
        errors[i] = message;
        valid = false;
      }
    }
    if (!valid) {
      setState(
        () => _errors
          ..clear()
          ..addAll(errors),
      );
      return;
    }
    setState(() {
      _busy = true;
      _applyError = null;
    });
    try {
      for (var i = 0; i < _items.length; i++) {
        _readBack(i);
      }
      final result = await ref
          .read(r9ProposalApplierProvider)
          .apply(widget.sentence, _items);
      if (!mounted) return;
      setState(() => _busy = false);
      if (result.applied == 0 && result.failed > 0) {
        // U47: nothing landed — keep the card open with the reason.
        setState(() {
          _errors
            ..clear()
            ..addAll({
              for (var i = 0; i < _items.length; i++)
                if (_items[i].status == R9ProposalStatus.failed)
                  i: _items[i].text,
            });
        });
        return;
      }
      Navigator.of(context).pop(result);
    } catch (error) {
      // An unexpected failure rolls the whole batch back now. Keep the card
      // editable so the user can correct and retry instead of losing it.
      debugPrint('r9 ai review: apply failed: $error');
      if (!mounted) return;
      setState(() {
        _busy = false;
        for (final item in _items) {
          if (item.status == R9ProposalStatus.applied) {
            item.status = R9ProposalStatus.pending;
          }
        }
        _errors.clear();
        _applyError = r9s.aiSomeFailed(error.toString());
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    final s = r9s;
    // While the batch is writing, the card must not be dismissed by the close
    // button, the barrier or a back gesture: that would hide the only place
    // the result can be shown.
    return PopScope(
      canPop: !_busy,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 12, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    s.aiReviewTitle,
                    style: R9Type.sheetTitle.copyWith(color: ds.ink),
                  ),
                ),
                R9IconButton(
                  icon: Icons.close,
                  iconSize: 15,
                  onPressed: _busy ? null : () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              children: [
                Text(
                  widget.sentence,
                  style: R9Type.body.copyWith(color: ds.muted, height: 1.5),
                ),
                const SizedBox(height: 10),
                if (_applyError != null) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: ds.dangerSoft,
                      borderRadius: BorderRadius.circular(R9Size.r3),
                    ),
                    child: Text(
                      _applyError!,
                      style: R9Type.meta.copyWith(color: ds.danger),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                for (var i = 0; i < _items.length; i++) _card(context, i),
                const SizedBox(height: 6),
                Text(
                  s.aiReviewNote,
                  style: R9Type.micro.copyWith(
                    fontSize: 11,
                    height: 1.6,
                    color: ds.muted,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: ds.lineSoft)),
            ),
            child: Row(
              children: [
                R9Button(
                  label: s.cancel,
                  onPressed: _busy ? null : () => Navigator.of(context).pop(),
                ),
                const Spacer(),
                R9Button(
                  label: _busy ? '…' : s.aiApplyAll,
                  variant: R9ButtonVariant.primary,
                  onPressed: _busy ? null : _apply,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(BuildContext context, int index) {
    final ds = context.r9;
    final item = _items[index];
    final editable = item.editable;
    final error = _errors[index];
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
      decoration: BoxDecoration(
        color: item.skip ? ds.surface2 : ds.surface,
        border: Border.all(color: error != null ? ds.danger : ds.line),
        borderRadius: BorderRadius.circular(R9Size.r5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _tag(context, item.kindLabel),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _calendarName(item.calendarId),
                  style: R9Type.micro.copyWith(color: ds.muted),
                ),
              ),
              R9IconButton(
                icon: item.skip ? Icons.add : Icons.close,
                iconSize: 12,
                tooltip: item.skip ? r9s.aiRestoreItem : r9s.aiSkipItem,
                onPressed: () => setState(() => item.skip = !item.skip),
              ),
            ],
          ),
          const SizedBox(height: 4),
          if (!editable)
            Text(
              item.text,
              style: R9Type.body.copyWith(fontSize: 12.5, color: ds.ink2),
            )
          else ...[
            if (item.kind == R9ProposalKind.allocation)
              _row(
                context,
                r9s.aiFieldTarget,
                Text(
                  item.title,
                  style: R9Type.fieldValue.copyWith(color: ds.ink2),
                ),
              )
            else
              _row(
                context,
                r9s.aiFieldTitle,
                _textField(
                  context,
                  _title[index]!,
                  onChanged: (_) => setState(() => _errors.remove(index)),
                ),
              ),
            if (item.kind == R9ProposalKind.event) ...[
              _row(
                context,
                r9s.aiFieldStart,
                _textField(
                  context,
                  _start[index]!,
                  hint: '2026-12-10 15:00',
                  onChanged: (_) => setState(() => _errors.remove(index)),
                ),
              ),
              _row(
                context,
                r9s.aiFieldEnd,
                _textField(
                  context,
                  _end[index]!,
                  hint: '2026-12-10 16:00',
                  onChanged: (_) => setState(() => _errors.remove(index)),
                ),
              ),
              _row(
                context,
                r9s.aiFieldPlace,
                _textField(
                  context,
                  _place[index]!,
                  hint: '—',
                  onChanged: (_) {},
                ),
              ),
              _row(context, r9s.aiFieldCalendar, _calendarLabel(context, item)),
            ],
            if (item.kind == R9ProposalKind.todo) ...[
              _row(
                context,
                r9s.aiFieldDue,
                _textField(
                  context,
                  _due[index]!,
                  hint: '2026-12-10 / none',
                  onChanged: (_) => setState(() => _errors.remove(index)),
                ),
              ),
              _row(context, r9s.aiFieldCalendar, _calendarLabel(context, item)),
            ],
            if (item.kind == R9ProposalKind.allocation) ...[
              _row(
                context,
                r9s.aiFieldTime,
                _textField(
                  context,
                  _alloc[index]!,
                  hint: '09:00–10:00',
                  onChanged: (_) => setState(() => _errors.remove(index)),
                ),
              ),
              _row(
                context,
                r9s.aiFieldTarget,
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        item.occurrenceDate == null
                            ? r9s.aiOccurrenceNone
                            : r9s.aiOccurrenceChosen(
                                r9Md(item.occurrenceDate!),
                              ),
                        style: R9Type.fieldValue.copyWith(color: ds.ink2),
                      ),
                    ),
                    const SizedBox(width: 8),
                    R9Button(
                      label: item.occurrenceDate == null
                          ? r9s.aiChooseOccurrence
                          : r9s.aiFieldTime,
                      small: true,
                      onPressed: () => _pickOccurrence(index),
                    ),
                  ],
                ),
              ),
            ],
            _row(
              context,
              r9s.aiFieldReminder,
              Text(
                item.remindMinutes == null
                    ? r9s.aiReminderNone
                    : r9s.aiReminderMinutes(item.remindMinutes!),
                style: R9Type.fieldValue.copyWith(color: ds.ink2),
              ),
            ),
          ],
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                error,
                style: R9Type.micro.copyWith(fontSize: 11, color: ds.danger),
              ),
            ),
        ],
      ),
    );
  }

  Widget _tag(BuildContext context, String label) {
    final ds = context.r9;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        color: ds.surface3,
        borderRadius: BorderRadius.circular(3),
      ),
      child: Text(
        label,
        style: R9Type.micro.copyWith(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: ds.ink2,
        ),
      ),
    );
  }

  Widget _calendarLabel(BuildContext context, R9ProposalItem item) {
    final ds = context.r9;
    return Text(
      _calendarName(item.calendarId),
      style: R9Type.fieldValue.copyWith(color: ds.ink2),
    );
  }

  String _calendarName(int? id) {
    if (id == null) return '—';
    final calendars = ref.read(r9CalendarsProvider);
    return calendars[id]?.name ?? '—';
  }

  Widget _textField(
    BuildContext context,
    TextEditingController controller, {
    String? hint,
    required ValueChanged<String> onChanged,
  }) {
    final ds = context.r9;
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textAlign: TextAlign.right,
      style: R9Type.fieldValue.copyWith(color: ds.ink),
      decoration: InputDecoration(
        isDense: true,
        border: InputBorder.none,
        hintText: hint,
        hintStyle: R9Type.fieldValue.copyWith(color: ds.faint),
        contentPadding: EdgeInsets.zero,
      ),
    );
  }

  Widget _row(BuildContext context, String label, Widget child) {
    final ds = context.r9;
    return Container(
      constraints: const BoxConstraints(minHeight: 38),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: ds.lineSoft)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 52,
            child: Text(
              label,
              style: R9Type.fieldLabel.copyWith(color: ds.muted),
            ),
          ),
          Expanded(
            child: Align(alignment: Alignment.centerRight, child: child),
          ),
        ],
      ),
    );
  }
}
