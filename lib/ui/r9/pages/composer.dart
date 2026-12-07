import 'package:dayspark_recurrence/dayspark_recurrence.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../data/local/database/app_database.dart';
import '../../../domain/providers/attachments_provider.dart';
import '../../../domain/providers/database_provider.dart';
import '../../../domain/providers/events_provider.dart';
import '../../../domain/providers/reminders_provider.dart';
import '../../../domain/providers/tags_provider.dart';
import '../../../domain/providers/task_allocations_provider.dart';
import '../../../domain/providers/todos_provider.dart';
import '../../../domain/records/record_scope.dart';
import '../../../domain/records/todo_recurrence.dart';
import '../../../domain/utils/due_semantics.dart';
import '../../../domain/utils/r9_nlp.dart';
import '../../../l10n/r9_editor_strings.dart';
import '../../../l10n/r9_strings.dart';
import '../composer_draft.dart';
import '../data.dart';
import '../feedback.dart';
import '../format.dart';
import '../primitives.dart';
import '../state.dart';
import '../tokens.dart';
import 'editors.dart';
import 'pickers/date_pickers.dart';

/// The one draft surface for a to-do and an event, ported from
/// `composer.js`. The desktop instance is an inline card in the workspace's
/// composer slot; the phone instance is a sheet. Both render the same draft.
class R9ComposerSurface extends ConsumerStatefulWidget {
  const R9ComposerSurface({super.key, required this.mobile});

  final bool mobile;

  @override
  ConsumerState<R9ComposerSurface> createState() => _R9ComposerSurfaceState();
}

class _R9ComposerSurfaceState extends ConsumerState<R9ComposerSurface> {
  final _title = TextEditingController();
  final _notes = TextEditingController();
  final _titleFocus = FocusNode();
  bool _submitting = false;
  String? _syncedTitle;
  String? _syncedNotes;

  @override
  void initState() {
    super.initState();
    final draft = ref.read(r9ComposerProvider);
    final initialTitle = draft?.title ?? '';
    _title.value = TextEditingValue(
      text: initialTitle,
      selection: TextSelection.collapsed(offset: initialTitle.length),
    );
    _notes.value = TextEditingValue(text: draft?.notes ?? '');
    _syncedTitle = _title.text;
    _syncedNotes = _notes.text;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _titleFocus.requestFocus();
      // Keep the caret at the end of a prefilled draft; focusing a web text
      // field otherwise paints the whole title as a selection block. The
      // browser applies its own selection after focus, so collapse it again on
      // the next frame rather than with a timer.
      _title.selection = TextSelection.collapsed(offset: _title.text.length);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_titleFocus.hasFocus) return;
        _title.selection = TextSelection.collapsed(offset: _title.text.length);
      });
    });
  }

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    _titleFocus.dispose();
    super.dispose();
  }

  R9ComposerNotifier get _notifier => ref.read(r9ComposerProvider.notifier);

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(r9ComposerProvider);
    if (draft == null) return const SizedBox.shrink();
    // Keep the fields in step with changes made elsewhere (reopening a draft,
    // applying a suggestion) without stealing the caret while typing.
    if (!_titleFocus.hasFocus && draft.title != _syncedTitle) {
      _title.text = draft.title;
      _syncedTitle = draft.title;
    }
    if (draft.notes != _syncedNotes) {
      _notes.text = draft.notes;
      _syncedNotes = draft.notes;
    }

    final ds = context.r9;
    final card = Container(
      constraints: BoxConstraints(
        maxWidth: widget.mobile ? double.infinity : R9Size.composerWidth,
        maxHeight: widget.mobile
            ? MediaQuery.sizeOf(context).height * 0.92
            : MediaQuery.sizeOf(context).height * 0.86,
      ),
      decoration: BoxDecoration(
        color: ds.surface,
        borderRadius: widget.mobile
            ? const BorderRadius.vertical(top: Radius.circular(R9Size.r7))
            : BorderRadius.circular(R9Size.r6),
        border: Border.all(color: ds.line),
        boxShadow: R9Shadows.two(context),
      ),
      child: Shortcuts(
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.escape): DismissIntent(),
        },
        child: Actions(
          actions: {
            DismissIntent: CallbackAction<DismissIntent>(
              onInvoke: (_) {
                _minimize();
                return null;
              },
            ),
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _head(context, draft),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _titleField(context, draft),
                      if (draft.suggestions.isNotEmpty)
                        _suggestions(context, draft),
                      _chips(context, draft),
                      if (draft.more) _more(context, draft),
                    ],
                  ),
                ),
              ),
              _foot(context, draft),
            ],
          ),
        ),
      ),
    );

    if (!widget.mobile) {
      return Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(26, 0, 26, 14),
          child: card,
        ),
      );
    }
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            onTap: _minimize,
            child: Container(color: ds.scrim),
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: card,
          ),
        ),
      ],
    );
  }

  Widget _head(BuildContext context, R9ComposerDraft draft) {
    return Padding(
      // `.m-cdraft .cd-top{padding:2px 16px 6px}` on the phone. Desktop
      // `composer.js` leaves `.cd-top` flush (its 8px track radius then rubs the
      // card's 10px corner); we keep the same 12px gutter as `.cd-input` so the
      // track sits inside the radius.
      padding: EdgeInsets.fromLTRB(
        widget.mobile ? 16 : 12,
        widget.mobile ? 2 : 8,
        widget.mobile ? 8 : 6,
        widget.mobile ? 6 : 2,
      ),
      child: Row(
        children: [
          R9Segmented<R9ComposerKind>(
            value: draft.kind,
            onChanged: (kind) => _notifier.setKind(kind),
            options: [
              R9SegmentedOption(R9ComposerKind.todo, r9s.todo),
              R9SegmentedOption(R9ComposerKind.event, r9s.event),
            ],
          ),
          const Spacer(),
          R9IconButton(
            // composer.js `draftHTML`: `dots` collapsed, a chevron expanded.
            // The prototype draws a *down* chevron for both this and 收起创建器,
            // which reads as two identical controls; pointing this one up keeps
            // "collapse" distinct from "minimize".
            icon: draft.more ? Icons.expand_less : Icons.more_horiz,
            iconSize: draft.more ? 13 : 14,
            tooltip: draft.more ? r9s.fewerFields : r9s.moreFields,
            onPressed: () => _notifier.update((d) => d.copyWith(more: !d.more)),
          ),
          R9IconButton(
            icon: Icons.expand_more,
            iconSize: 13,
            tooltip: r9s.minimizeComposer,
            onPressed: _minimize,
          ),
          R9IconButton(
            icon: Icons.close,
            iconSize: 13,
            tooltip: r9s.discardDraftAction,
            onPressed: () => _confirmDiscard(context),
          ),
        ],
      ),
    );
  }

  Widget _titleField(BuildContext context, R9ComposerDraft draft) {
    final ds = context.r9;
    return Padding(
      // `.cd-input{padding:0 12px 9px}` / `.m-cdraft .cd-input{padding:0 16px 10px}`.
      padding: EdgeInsets.fromLTRB(
        widget.mobile ? 16 : 12,
        0,
        widget.mobile ? 16 : 12,
        widget.mobile ? 10 : 9,
      ),
      child: TextField(
        controller: _title,
        focusNode: _titleFocus,
        textInputAction: TextInputAction.done,
        style: R9Type.composerInput.copyWith(
          fontSize: widget.mobile ? 16 : 15,
          color: ds.ink,
        ),
        decoration: InputDecoration(
          isCollapsed: true,
          hintText: draft.isTodo ? r9s.composerTodoHint : r9s.composerEventHint,
          hintStyle: R9Type.composerInput.copyWith(
            fontSize: widget.mobile ? 16 : 15,
            color: ds.faint,
            fontWeight: FontWeight.w400,
          ),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          disabledBorder: InputBorder.none,
        ),
        onChanged: (value) {
          _syncedTitle = value;
          _notifier.setTitle(value);
        },
        onSubmitted: (_) => _submit(),
      ),
    );
  }

  Widget _suggestions(BuildContext context, R9ComposerDraft draft) {
    final ds = context.r9;
    final nlp = draft.suggestions.first.result;
    if (nlp.dateError != null || nlp.timeError != null) {
      return Container(
        margin: EdgeInsets.symmetric(horizontal: widget.mobile ? 16 : 12),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: ds.warnSoft,
          borderRadius: BorderRadius.circular(R9Size.r3),
        ),
        child: Text(
          nlp.dateError != null ? r9s.nlpBadDate : r9s.nlpBadTime,
          style: R9Type.micro.copyWith(color: ds.warn),
        ),
      );
    }
    final label = _suggestionTarget(nlp);
    return Container(
      margin: EdgeInsets.symmetric(horizontal: widget.mobile ? 16 : 12),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: ds.warnSoft,
        borderRadius: BorderRadius.circular(R9Size.r3),
      ),
      child: Wrap(
        spacing: 6,
        runSpacing: 5,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Icon(Icons.auto_awesome_outlined, size: 12, color: ds.warn),
          for (final suggestion in draft.suggestions)
            _suggestionButton(context, draft, suggestion, label),
        ],
      ),
    );
  }

  String _suggestionTarget(R9NlpResult nlp) {
    final date = nlp.date;
    final parts = <String>[];
    if (date != null) {
      parts.add(r9RelativeDay(date, r9Day(DateTime.now())));
    }
    if (nlp.hasTime) {
      parts.add('${r9Two(nlp.hour!)}:${r9Two(nlp.minute ?? 0)}');
    }
    return parts.join(' ');
  }

  Widget _suggestionButton(
    BuildContext context,
    R9ComposerDraft draft,
    R9Suggestion suggestion,
    String label,
  ) {
    final ds = context.r9;
    final text = switch (suggestion.action) {
      R9SuggestionAction.due =>
        suggestion.replace ? r9s.nlpReplaceDue(label) : r9s.nlpSetDue(label),
      R9SuggestionAction.plan =>
        suggestion.replace ? r9s.nlpReplacePlan(label) : r9s.nlpSetPlan(label),
      R9SuggestionAction.eventTime =>
        suggestion.replace
            ? r9s.nlpReplaceEventTime(label)
            : r9s.nlpSetEventTime(label),
      R9SuggestionAction.ignore => r9s.nlpIgnore,
    };
    return GestureDetector(
      onTap: () {
        if (suggestion.replace) {
          _confirmReplace(context, text, () {
            _notifier.applySuggestion(suggestion);
          });
          return;
        }
        _notifier.applySuggestion(suggestion);
      },
      child: Container(
        height: 24,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: ds.surface,
          borderRadius: BorderRadius.circular(R9Size.r2),
          border: Border.all(color: ds.warn.withValues(alpha: 0.45)),
        ),
        alignment: Alignment.center,
        child: Text(
          text,
          style: R9Type.micro.copyWith(
            fontSize: 10.5,
            color: suggestion.action == R9SuggestionAction.ignore
                ? ds.muted
                : ds.ink2,
          ),
        ),
      ),
    );
  }

  Widget _chips(BuildContext context, R9ComposerDraft draft) {
    final tags = ref.watch(r9TagsProvider);
    final tagById = {for (final tag in tags) tag.id: tag};
    final chips = <Widget>[
      for (final id in draft.tags)
        if (tagById[id] != null)
          R9Chip(
            label: tagById[id]!.name,
            leading: R9Dot(color: r9ColorFromHex(tagById[id]!.color), size: 6),
            onRemove: () => _notifier.update(
              (d) => d.copyWith(tags: [...d.tags]..remove(id)),
            ),
          ),
    ];

    if (draft.isTodo) {
      final due = draft.due;
      final dueLabel = due == null
          ? null
          : '${r9RelativeDay(due, r9Day(DateTime.now()))}'
                '${draft.dueHasTime ? ' ${r9Clock(due)}' : ''}';
      chips.add(
        R9Chip(
          label: dueLabel == null ? r9s.setDue : r9s.dueChip(dueLabel),
          icon: R9Icons.deadline,
          selected: due != null,
          onTap: () => _pickDue(context, draft),
        ),
      );
      final plan = draft.planStart;
      chips.add(
        R9Chip(
          label: plan == null
              ? r9s.scheduleTime
              : r9s.planChip(
                  '${r9RelativeDay(plan, r9Day(DateTime.now()))} ${r9Clock(plan)}',
                ),
          icon: R9Icons.plan,
          selected: plan != null,
          onTap: () => _pickPlan(context, draft),
        ),
      );
      chips.add(
        PopupMenuButton<int>(
          tooltip: r9s.priority,
          onSelected: (value) => _notifier.update(
            (d) => d.copyWith(priority: value, manualPlan: d.manualPlan),
          ),
          itemBuilder: (context) => [
            PopupMenuItem(value: 0, height: 38, child: Text(r9s.noPriority)),
            PopupMenuItem(value: 1, height: 38, child: Text(r9s.low)),
            PopupMenuItem(value: 2, height: 38, child: Text(r9s.medium)),
            PopupMenuItem(value: 3, height: 38, child: Text(r9s.high)),
          ],
          child: R9Chip(
            // composer.js `draftChips`: the chip always names the current level —
            // `无优先级` / `低` / `中` / `高` — and wears the shared flag glyph.
            label: draft.priority == 0
                ? r9s.noPriority
                : r9PriorityLabel(draft.priority),
            icon: r9PriorityIcon(draft.priority),
            selected: draft.priority == 1,
            tone: draft.priority >= 3
                ? R9ChipTone.danger
                : draft.priority == 2
                ? R9ChipTone.warn
                : null,
          ),
        ),
      );
      chips.add(
        R9Chip(
          label: draft.repeatRule == null
              ? r9s.setRepeat
              : r9RepeatLabel(draft.repeatRule),
          icon: R9Icons.repeat,
          selected: draft.repeatRule != null,
          onTap: () => _pickRepeat(context, draft),
        ),
      );
    } else {
      final start = draft.eventStart;
      final end = draft.eventEnd;
      final lastDay = end == null
          ? null
          : r9Day(end.subtract(const Duration(minutes: 1)));
      final timeLabel = draft.eventAllDay
          ? start == null
                ? r9s.allDay
                : lastDay != null && !r9SameDay(start, lastDay)
                ? r9s.allDayRange(
                    r9RelativeDay(start, r9Day(DateTime.now())),
                    r9Md(lastDay),
                  )
                : '${r9RelativeDay(start, r9Day(DateTime.now()))} ${r9s.allDay}'
          : start == null || end == null
          ? r9s.noTime
          : '${r9RelativeDay(start, r9Day(DateTime.now()))} '
                '${r9Clock(start)}–${r9Clock(end)}'
                '${r9SameDay(start, end) ? '' : ' +1'}';
      chips.add(
        R9Chip(
          label: timeLabel,
          icon: R9Icons.event,
          selected: true,
          onTap: () => _pickEventTime(context, draft),
        ),
      );
      chips.add(
        R9Chip(
          label: draft.location.trim().isEmpty
              ? r9s.setLocation
              : draft.location.trim(),
          icon: Icons.place_outlined,
          selected: draft.location.trim().isNotEmpty,
          onTap: () => _pickLocation(context, draft),
        ),
      );
      chips.add(
        R9Chip(
          label: draft.repeatRule == null
              ? r9s.setRepeat
              : r9RepeatLabel(draft.repeatRule),
          icon: R9Icons.repeat,
          selected: draft.repeatRule != null,
          onTap: () => _pickRepeat(context, draft),
        ),
      );
    }

    chips.add(
      R9Chip(
        label: draft.tags.isEmpty
            ? r9s.setTags
            : r9s.tagCount(draft.tags.length),
        icon: Icons.sell_outlined,
        selected: draft.tags.isNotEmpty,
        onTap: () => _pickTags(context, draft),
      ),
    );
    chips.add(
      R9Chip(
        label: draft.reminders.isEmpty
            ? r9s.setReminders
            : r9s.reminderCount(draft.reminders.length),
        icon: R9Icons.reminder,
        selected: draft.reminders.isNotEmpty,
        onTap: () => _pickReminders(context, draft),
      ),
    );
    chips.add(
      R9Chip(
        label: draft.attachments.isEmpty
            ? r9s.setAttachments
            : r9s.attachmentCount(draft.attachments.length),
        icon: Icons.attach_file,
        selected: draft.attachments.isNotEmpty,
        onTap: () => _addAttachment(draft),
      ),
    );
    if (draft.fromSearch) {
      chips.add(
        R9Chip(label: r9s.fromSearch, icon: Icons.search, selected: true),
      );
    }

    return Padding(
      // `.cd-chips{padding:0 12px 10px}` / mobile 16px gutters, `.chip` gap 5.
      padding: EdgeInsets.fromLTRB(
        widget.mobile ? 16 : 12,
        0,
        widget.mobile ? 16 : 12,
        10,
      ),
      child: Wrap(spacing: 5, runSpacing: 5, children: chips),
    );
  }

  Widget _more(BuildContext context, R9ComposerDraft draft) {
    final ds = context.r9;
    final calendars = ref.watch(r9CalendarsProvider);
    return Container(
      margin: const EdgeInsets.only(top: 2),
      padding: EdgeInsets.fromLTRB(
        widget.mobile ? 16 : 12,
        widget.mobile ? 10 : 8,
        widget.mobile ? 16 : 12,
        widget.mobile ? 2 : 4,
      ),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: ds.lineSoft)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        // `.cd-more{display:flex;flex-direction:column;gap:9px}`.
        spacing: 9,
        children: [
          _moreRow(
            context,
            icon: Icons.folder_outlined,
            label: r9s.calendar,
            // composer.js `moreRows`: `日历 · [swatch name 默认 chevron]`. The
            // value is a link, so it carries the accent ink; the calendar lives
            // only here — the chip row never draws one.
            child: Builder(
              builder: (context) {
                final effectiveId = calendars.isEmpty
                    ? draft.calendarId
                    : draft.calendarId ?? _defaultCalendarId(calendars);
                final defaultId = calendars.isEmpty
                    ? null
                    : _defaultCalendarId(calendars);
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: ds.surface,
                        shape: BoxShape.circle,
                        border: Border.all(color: ds.line),
                      ),
                      child: R9Dot(
                        color: r9CalendarColor(calendars, effectiveId, context),
                        size: 6,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      r9CalendarName(calendars, effectiveId),
                      style: R9Type.micro.copyWith(
                        fontSize: 12,
                        color: ds.primary,
                      ),
                    ),
                    if (effectiveId == defaultId) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: ds.primarySoft,
                          borderRadius: BorderRadius.circular(3),
                        ),
                        child: Text(
                          r9s.defaultBadge,
                          style: R9Type.micro.copyWith(
                            fontSize: 9.5,
                            color: ds.primary,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(width: 6),
                    Icon(Icons.chevron_right, size: 11, color: ds.primary),
                  ],
                );
              },
            ),
            onTap: () => _pickCalendar(context, draft),
          ),
          if (draft.isTodo)
            _moreRow(
              context,
              // `moreRows` draws the shared flag glyph so priority reads the
              // same here as it does in a list row or the detail pane.
              icon: R9Icons.priority,
              label: r9s.priority,
              // `.seg-mini`: 24px segments at 11px, no thumb shadow.
              child: R9Segmented<int>(
                value: draft.priority,
                mini: true,
                onChanged: (value) =>
                    _notifier.update((d) => d.copyWith(priority: value)),
                options: [
                  R9SegmentedOption(0, r9s.none),
                  R9SegmentedOption(
                    1,
                    r9s.low,
                    tone: (c) => r9PriorityTone(c, 1),
                  ),
                  R9SegmentedOption(
                    2,
                    r9s.medium,
                    tone: (c) => r9PriorityTone(c, 2),
                  ),
                  R9SegmentedOption(
                    3,
                    r9s.high,
                    tone: (c) => r9PriorityTone(c, 3),
                  ),
                ],
              ),
            ),
          Padding(
            // `.mrow.col` only adds 2px above its key; the 9px column gap
            // already separates it from the priority row.
            padding: const EdgeInsets.only(top: 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // `moreRows` uses the framed `note` glyph.
                    Icon(
                      Icons.sticky_note_2_outlined,
                      size: 12,
                      color: ds.faint,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      r9s.notes,
                      style: R9Type.micro.copyWith(color: ds.muted),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                // `.mrow.col textarea`: a bordered writing surface, not a bare field.
                Container(
                  decoration: BoxDecoration(
                    color: ds.surface,
                    borderRadius: BorderRadius.circular(R9Size.r3),
                    border: Border.all(color: ds.lineSoft),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 1,
                  ),
                  child: TextField(
                    controller: _notes,
                    maxLines: 3,
                    minLines: 2,
                    style: R9Type.fieldLabel.copyWith(
                      fontSize: 12.5,
                      color: ds.ink,
                    ),
                    decoration: InputDecoration(
                      isCollapsed: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 6),
                      hintText: r9s.composerNotesHint,
                      hintStyle: R9Type.fieldLabel.copyWith(
                        fontSize: 12.5,
                        color: ds.faint,
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                    ),
                    onChanged: (value) {
                      _syncedNotes = value;
                      _notifier.update((d) => d.copyWith(notes: value));
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _moreRow(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Widget child,
    VoidCallback? onTap,
  }) {
    final ds = context.r9;
    // `.mrow`: min-height 34, 8px gap, an 11px muted key in a 64px column.
    final row = Container(
      constraints: const BoxConstraints(minHeight: 34),
      padding: const EdgeInsets.only(top: 2),
      child: Row(
        children: [
          SizedBox(
            width: 64,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 12, color: ds.muted),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: R9Type.micro.copyWith(fontSize: 11, color: ds.muted),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          child,
        ],
      ),
    );
    if (onTap == null) return row;
    return InkWell(onTap: onTap, child: row);
  }

  Widget _foot(BuildContext context, R9ComposerDraft draft) {
    final ds = context.r9;
    return Container(
      padding: EdgeInsets.fromLTRB(
        widget.mobile ? 16 : 12,
        widget.mobile ? 10 : 9,
        widget.mobile ? 16 : 12,
        widget.mobile ? 10 + MediaQuery.paddingOf(context).bottom : 9,
      ),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: ds.lineSoft)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              draft.isTodo
                  ? r9s.composerTodoFootHint
                  : r9s.composerEventFootHint,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: R9Type.hint.copyWith(color: ds.faint),
            ),
          ),
          const SizedBox(width: 8),
          // `.cd-foot .btn.sm`: 28px tall, 9px side padding. The phone sheet
          // lifts the two actions to 40px (`.m-cdraft .cd-foot .btn`).
          R9Button(
            label: r9s.cancel,
            variant: R9ButtonVariant.ghost,
            small: !widget.mobile,
            tall: widget.mobile,
            onPressed: _minimize,
          ),
          const SizedBox(width: 8),
          R9Button(
            label: _submitting
                ? r9s.adding
                : (draft.isTodo ? r9s.createTodoAction : r9s.createEventAction),
            variant: R9ButtonVariant.primary,
            small: !widget.mobile,
            tall: widget.mobile,
            onPressed: _submitting ? null : _submit,
          ),
        ],
      ),
    );
  }

  // ── Field pickers ──────────────────────────────────────────────────────

  Future<void> _pickDue(BuildContext context, R9ComposerDraft draft) async {
    final value = await showR9DuePicker(
      context,
      initial: R9DueValue(draft.due, draft.dueHasTime),
      base: r9Day(DateTime.now()),
    );
    if (value == null || !mounted) return;
    _notifier.update(
      (d) => d.copyWith(
        due: value.date,
        dueHasTime: value.hasTime,
        manualDue: true,
      ),
    );
    _notifier.refreshSuggestions();
  }

  Future<void> _pickPlan(BuildContext context, R9ComposerDraft draft) async {
    final value = await showR9SchedulePicker(
      context,
      ref,
      date: draft.planDate ?? r9Day(DateTime.now()),
      start: draft.planStart,
      end: draft.planEnd,
    );
    if (value == null || !mounted) return;
    _notifier.update(
      (d) => d.copyWith(
        planDate: value.date,
        planStart: value.start,
        planEnd: value.end,
        manualPlan: true,
      ),
    );
    _notifier.refreshSuggestions();
  }

  Future<void> _pickEventTime(
    BuildContext context,
    R9ComposerDraft draft,
  ) async {
    final now = DateTime.now();
    final value = await showR9EventTimePicker(
      context,
      start: draft.eventStart ?? now,
      end: draft.eventEnd ?? now.add(const Duration(hours: 1)),
      allDay: draft.eventAllDay,
      base: now,
    );
    if (value == null || !mounted) return;
    _notifier.update(
      (d) => d.copyWith(
        eventStart: value.start,
        eventEnd: value.end,
        eventAllDay: value.allDay,
        manualEventTime: true,
      ),
    );
    _notifier.refreshSuggestions();
  }

  Future<void> _pickRepeat(BuildContext context, R9ComposerDraft draft) async {
    final anchor = draft.isTodo
        ? (draft.due ?? r9Day(DateTime.now()))
        : (draft.eventStart ?? DateTime.now());
    final dateOnly = draft.isTodo ? !draft.dueHasTime : false;
    final result = await showR9RepeatEditor(
      context,
      initial: R9RepeatDraft.fromRule(draft.repeatRule, fallbackStart: anchor),
      anchor: anchor,
      dateOnly: dateOnly,
      lockUnsupported: false,
    );
    if (result == null || !mounted) return;
    final rule = result.draft.toRrule(
      valueType: dateOnly
          ? RecurrenceValueType.date
          : RecurrenceValueType.dateTime,
      anchor: anchor,
    );
    _notifier.update((d) => d.copyWith(repeatRule: rule));
  }

  Future<void> _pickTags(BuildContext context, R9ComposerDraft draft) async {
    final picked = await showR9TagEditor(
      context,
      ref,
      initial: draft.tags.toSet(),
    );
    if (picked == null || !mounted) return;
    _notifier.update((d) => d.copyWith(tags: picked.toList()));
  }

  Future<void> _pickReminders(
    BuildContext context,
    R9ComposerDraft draft,
  ) async {
    final anchor = draft.isTodo
        ? (draft.due != null && draft.dueHasTime ? draft.due : null)
        : draft.eventStart;
    final result = await showR9ReminderEditor(
      context,
      initial: [
        for (final time in draft.reminders) R9ReminderDraft(triggerTime: time),
      ],
      anchor: anchor,
    );
    if (result == null || !mounted) return;
    _notifier.update(
      (d) => d.copyWith(reminders: [for (final r in result) r.triggerTime]),
    );
  }

  Future<void> _addAttachment(R9ComposerDraft draft) async {
    try {
      final picked = await r9PickAttachmentDraft();
      if (picked == null || !mounted) return;
      _notifier.update(
        (d) => d.copyWith(
          attachments: [
            ...d.attachments,
            R9ComposerAttachment(
              fileName: picked.fileName,
              mimeType: picked.mimeType,
              fileSize: picked.fileSize,
              bytes: picked.bytes,
              sourcePath: picked.sourcePath,
            ),
          ],
        ),
      );
    } catch (error) {
      debugPrint('r9 composer: attach failed: $error');
      if (!mounted) return;
      final message = R9EditorStrings.of(context).filePickFailed;
      if (mounted) _toast(context, message);
    }
  }

  Future<void> _pickCalendar(
    BuildContext context,
    R9ComposerDraft draft,
  ) async {
    final calendars = ref.read(r9CalendarsProvider);
    final picked = await showR9CalendarPicker(
      context,
      ref,
      selected:
          draft.calendarId ??
          (calendars.isEmpty ? null : _defaultCalendarId(calendars)),
    );
    if (picked == null || !mounted) return;
    _notifier.update(
      (d) => d.copyWith(calendarId: picked, manualCalendar: true),
    );
  }

  Future<void> _pickLocation(
    BuildContext context,
    R9ComposerDraft draft,
  ) async {
    final controller = TextEditingController(text: draft.location);
    final value = await showDialog<String>(
      context: context,
      barrierColor: context.r9.scrim,
      builder: (dialogContext) {
        final ds = dialogContext.r9;
        return AlertDialog(
          backgroundColor: ds.surface,
          title: Text(r9s.setLocation, style: R9Type.sheetTitle),
          content: TextField(
            controller: controller,
            autofocus: true,
            style: R9Type.fieldValue.copyWith(color: ds.ink),
            decoration: InputDecoration(hintText: r9s.setLocation),
            onSubmitted: (text) => Navigator.of(dialogContext).pop(text),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(r9s.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(controller.text),
              child: Text(r9s.apply),
            ),
          ],
        );
      },
    );
    controller.dispose();
    if (value == null || !mounted) return;
    _notifier.update((d) => d.copyWith(location: value.trim()));
  }

  // ── Close / discard ────────────────────────────────────────────────────

  void _minimize() {
    // Minimizing hides the surface and keeps the draft, exactly like the
    // prototype's chevron: the bar then offers "continue draft".
    ref.read(r9ComposerOpenProvider.notifier).state = false;
    _returnToSearchIfNeeded();
  }

  /// S35: a draft Search opened came from a live query. Closing it (minimize or
  /// discard) returns to that exact Search — query, selection and scroll —
  /// instead of leaving the user in a workspace they never chose.
  void _returnToSearchIfNeeded() {
    final draft = ref.read(r9ComposerProvider);
    if (draft == null || !draft.fromSearch) return;
    if (!ref.read(r9SearchProvider).returnPending) return;
    ref.read(r9WorkspaceProvider.notifier).reopenSearch();
  }

  Future<void> _confirmDiscard(BuildContext context) async {
    final draft = ref.read(r9ComposerProvider);
    if (draft == null) return;
    if (!draft.hasContent) {
      _discard();
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: context.r9.scrim,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: dialogContext.r9.surface,
        title: Text(r9s.discardConfirmTitle, style: R9Type.sheetTitle),
        content: Text(
          r9s.discardConfirmBody,
          style: R9Type.body.copyWith(color: dialogContext.r9.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(r9s.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              r9s.discardDraftAction,
              style: TextStyle(color: dialogContext.r9.danger),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) _discard();
  }

  void _discard() {
    final fromSearch = ref.read(r9ComposerProvider)?.fromSearch ?? false;
    ref.read(r9ComposerProvider.notifier).close();
    ref.read(r9ComposerOpenProvider.notifier).state = false;
    if (fromSearch && ref.read(r9SearchProvider).returnPending) {
      ref.read(r9WorkspaceProvider.notifier).reopenSearch();
    }
    _toast(context, r9s.draftDiscarded);
  }

  Future<void> _confirmReplace(
    BuildContext context,
    String label,
    VoidCallback apply,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: context.r9.scrim,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: dialogContext.r9.surface,
        title: Text(r9s.discardConfirmTitle, style: R9Type.sheetTitle),
        content: Text(
          label,
          style: R9Type.body.copyWith(color: dialogContext.r9.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(r9s.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(r9s.apply),
          ),
        ],
      ),
    );
    if (confirmed == true) apply();
  }

  // ── Write ──────────────────────────────────────────────────────────────

  Future<void> _submit() async {
    final draft = ref.read(r9ComposerProvider);
    if (draft == null || _submitting) return;
    final title = draft.title.trim();
    if (title.isEmpty) {
      _toast(context, r9s.composerTitleRequired);
      _titleFocus.requestFocus();
      return;
    }
    final calendars = ref.read(r9CalendarsProvider);
    final calendarId =
        draft.calendarId ??
        (calendars.isEmpty ? null : _defaultCalendarId(calendars));
    if (calendarId == null) {
      _toast(context, r9s.noCalendarYet);
      return;
    }
    setState(() => _submitting = true);
    try {
      if (draft.isTodo) {
        // Before anything is written, check whether the requested plan lands
        // on a real instance of the repeat rule. Silently dropping it after
        // the save told the user too late; they should choose.
        var writePlan = true;
        if (draft.hasPlan && draft.repeatRule != null) {
          final anchor = draft.due ?? r9Day(DateTime.now());
          final spec = _buildTodoSpec(draft, anchor);
          if (spec != null && !_planFallsOnOccurrence(spec, draft.planStart!)) {
            if (!mounted) return;
            final saveWithoutPlan = await _confirmPlanOutsideRule();
            if (saveWithoutPlan == null) return;
            writePlan = !saveWithoutPlan;
          }
        }
        await _createTodo(draft, title, calendarId, writePlan: writePlan);
      } else {
        await _createEvent(draft, title, calendarId);
      }
    } catch (error) {
      debugPrint('r9 composer: write failed: $error');
      if (mounted) _toast(context, r9s.saveFailed(error));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<bool?> _confirmPlanOutsideRule() {
    return showDialog<bool>(
      context: context,
      barrierColor: context.r9.scrim,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: dialogContext.r9.surface,
        title: Text(r9s.planRuleMismatchTitle, style: R9Type.sheetTitle),
        content: Text(
          r9s.planOutsideRule,
          style: R9Type.body.copyWith(color: dialogContext.r9.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(r9s.adjustPlan),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(r9s.saveWithoutPlan),
          ),
        ],
      ),
    );
  }

  /// True when the plan's day is an occurrence of [spec].
  bool _planFallsOnOccurrence(RecurrenceSpec spec, DateTime planStart) {
    try {
      ensureTodoRecurrenceTimeZonesInitialized();
      final day = r9Day(planStart);
      final nextDay = r9AddDays(day, 1);
      final RecurrenceWindow window;
      if (spec.anchor.valueType == RecurrenceValueType.date) {
        window = LocalDateWindow(
          startInclusive: LocalDate(day.year, day.month, day.day),
          endExclusive: LocalDate(nextDay.year, nextDay.month, nextDay.day),
        );
      } else {
        window = InstantWindow(
          startInclusive: day.toUtc(),
          endExclusive: nextDay.toUtc(),
        );
      }
      return const RecurrenceEngine()
          .expand(spec, window: window, limit: 1)
          .isNotEmpty;
    } catch (error) {
      // An unreadable rule is reported by the editor, not silently treated as
      // "the plan is fine"; keep the plan only when the rule cannot be checked.
      debugPrint('r9 composer: plan/rule check failed: $error');
      return true;
    }
  }

  int _defaultCalendarId(Map<int, Calendar> calendars) {
    for (final calendar in calendars.values) {
      if (calendar.isDefault) return calendar.id;
    }
    return calendars.values.first.id;
  }

  RecurrenceSpec? _buildTodoSpec(R9ComposerDraft draft, DateTime anchor) {
    final rule = draft.repeatRule;
    if (rule == null) return null;
    ensureTodoRecurrenceTimeZonesInitialized();
    final local = anchor.toLocal();
    final dateOnly = !draft.dueHasTime;
    return RecurrenceSpec.parse(
      anchor: RecurrenceAnchor(
        source: RecurrenceAnchorSource.due,
        value: dateOnly
            ? LocalDate(local.year, local.month, local.day)
            : LocalDateTime(
                local.year,
                local.month,
                local.day,
                local.hour,
                local.minute,
                0,
              ),
      ),
      timeZone: tz.local.name,
      rrule: rule,
    );
  }

  /// Reads every staged attachment before the transaction opens: a source
  /// file that has disappeared must fail the save while the draft is still
  /// intact, never halfway through the write.
  Future<List<List<int>>> _resolveAttachmentBytes(R9ComposerDraft draft) async {
    final stage = ref.read(stageAttachmentProvider);
    return [
      for (final attachment in draft.attachments)
        await stage(
          bytes: attachment.bytes,
          sourcePath: attachment.sourcePath,
          fileName: attachment.fileName,
        ),
    ];
  }

  Future<void> _createTodo(
    R9ComposerDraft draft,
    String title,
    int calendarId, {
    bool writePlan = true,
  }) async {
    final anchor = draft.due ?? r9Day(DateTime.now());
    final spec = _buildTodoSpec(draft, anchor);
    final due = draft.due == null
        ? null
        : dueValueFor(draft.due, withTime: draft.dueHasTime);
    final bytes = await _resolveAttachmentBytes(draft);
    final stagedFiles = <String?>[];
    final uploaded = <({int id, List<int>? bytes})>[];
    final db = ref.read(databaseProvider);
    late final int id;
    var planDropped = !writePlan && draft.hasPlan;
    try {
      // §P0: one transaction owns the to-do, its tags, reminders, attachments
      // and plan. A failure leaves none of them behind, so a retry cannot
      // duplicate a half-written record.
      await RecordScope.run(db, (tx) async {
        id = await ref.read(createTodoProvider)(
          calendarId: calendarId,
          summary: title,
          priority: draft.priority,
          status: 'NEEDS-ACTION',
          dueDate: due,
          dueHasTime: due == null
              ? null
              : dueKindFor(due, withTime: draft.dueHasTime),
          description: draft.notes.trim().isEmpty ? null : draft.notes.trim(),
          rrule: draft.repeatRule,
          recurrenceSpec: spec,
        );
        await _writeAssociations(
          tx,
          id,
          draft,
          parentType: 'todo',
          bytes: bytes,
          stagedFiles: stagedFiles,
          uploaded: uploaded,
        );
        if (draft.hasPlan && writePlan) {
          planDropped = !await _writePlan(id, draft);
        }
      });
    } catch (error) {
      await ref.read(discardStagedFilesProvider)(stagedFiles);
      rethrow;
    }
    // Blobs leave the transaction once the rows are committed. A deferred
    // upload is not a failed save: the to-do exists and must not be retried.
    try {
      await ref.read(uploadAttachmentsProvider)(uploaded);
    } catch (error) {
      debugPrint('r9 composer: attachment upload deferred: $error');
    }
    Todo? todo;
    try {
      todo = await (db.select(
        db.todos,
      )..where((row) => row.id.equals(id))).getSingleOrNull();
    } catch (error) {
      debugPrint('r9 composer: reading back the new todo failed: $error');
    }
    if (!mounted) return;
    // The composer surface unmounts the moment the draft closes, so capture
    // the workspace notifier before that: the toast's action outlives this
    // widget and must not read a disposed `ref`.
    final workspace = ref.read(r9WorkspaceProvider.notifier);
    final todoId = todo?.id;
    ref.read(r9ComposerProvider.notifier).close();
    ref.read(r9ComposerOpenProvider.notifier).state = false;
    _toast(
      context,
      planDropped
          ? '${r9s.added(title)} · ${r9s.planOutsideRule}'
          : r9s.added(title),
      action: todoId == null
          ? null
          : SnackBarAction(
              label: r9s.viewAction,
              onPressed: () => workspace.openTodo(todoId),
            ),
    );
  }

  Future<void> _createEvent(
    R9ComposerDraft draft,
    String title,
    int calendarId,
  ) async {
    final start = draft.eventStart ?? DateTime.now();
    final end = draft.eventEnd ?? start.add(const Duration(hours: 1));
    if (!draft.eventAllDay && !end.isAfter(start)) {
      _toast(context, r9s.eventEndAfterStart);
      return;
    }
    final bytes = await _resolveAttachmentBytes(draft);
    final stagedFiles = <String?>[];
    final uploaded = <({int id, List<int>? bytes})>[];
    final db = ref.read(databaseProvider);
    late final int id;
    try {
      await RecordScope.run(db, (tx) async {
        id = await ref.read(createEventProvider)(
          calendarId: calendarId,
          summary: title,
          startDt: draft.eventAllDay ? r9Day(start) : start,
          // `eventEnd` already holds an exclusive midnight for an all-day
          // range (the event-time picker and the seed both produce it). Adding
          // another day here made every all-day event one day too long.
          endDt: draft.eventAllDay ? r9Day(end) : end,
          isAllDay: draft.eventAllDay,
          description: draft.notes.trim().isEmpty ? null : draft.notes.trim(),
          location: draft.location.trim().isEmpty
              ? null
              : draft.location.trim(),
          rrule: draft.repeatRule,
        );
        await _writeAssociations(
          tx,
          id,
          draft,
          parentType: 'event',
          bytes: bytes,
          stagedFiles: stagedFiles,
          uploaded: uploaded,
        );
      });
    } catch (error) {
      await ref.read(discardStagedFilesProvider)(stagedFiles);
      rethrow;
    }
    try {
      await ref.read(uploadAttachmentsProvider)(uploaded);
    } catch (error) {
      debugPrint('r9 composer: attachment upload deferred: $error');
    }
    if (!mounted) return;
    final workspace = ref.read(r9WorkspaceProvider.notifier);
    ref.read(r9ComposerProvider.notifier).close();
    ref.read(r9ComposerOpenProvider.notifier).state = false;
    _toast(
      context,
      r9s.added(title),
      action: SnackBarAction(
        label: r9s.viewAction,
        onPressed: () => workspace.openEvent(id),
      ),
    );
  }

  Future<void> _writeAssociations(
    RecordScope tx,
    int id,
    R9ComposerDraft draft, {
    required String parentType,
    required List<List<int>> bytes,
    required List<String?> stagedFiles,
    required List<({int id, List<int>? bytes})> uploaded,
  }) async {
    for (final tagId in draft.tags) {
      if (parentType == 'todo') {
        await ref.read(addTagToTodoProvider)(todoId: id, tagId: tagId);
      } else {
        await ref.read(addTagToEventProvider)(eventId: id, tagId: tagId);
      }
    }
    for (final time in draft.reminders) {
      await ref.read(createReminderProvider)(
        parentType: parentType,
        parentId: id,
        triggerTime: time,
      );
    }
    final insertRow = ref.read(insertAttachmentRowProvider);
    for (var index = 0; index < draft.attachments.length; index++) {
      final attachment = draft.attachments[index];
      final stage = await insertRow(
        tx,
        parentType: parentType,
        parentId: id,
        fileName: attachment.fileName,
        mimeType: attachment.mimeType,
        data: bytes[index],
        onFileWritten: stagedFiles.add,
      );
      uploaded.add((id: stage.id, bytes: bytes[index]));
    }
  }

  /// Writes the plan. A recurring to-do must name the real occurrence it
  /// serves; if the chosen interval misses every instance the plan is dropped
  /// and the caller says so — nothing is written against a fake occurrence.
  Future<bool> _writePlan(int todoId, R9ComposerDraft draft) async {
    final start = draft.planStart;
    final end = draft.planEnd;
    if (start == null || end == null) return false;
    final db = ref.read(databaseProvider);
    final todo = await (db.select(
      db.todos,
    )..where((row) => row.id.equals(todoId))).getSingleOrNull();
    if (todo == null) return false;
    String? occurrenceId;
    if (r9TodoRecurring(todo)) {
      final occurrence = r9OccurrenceOn(todo, start);
      if (occurrence == null) return false;
      occurrenceId = occurrence.occurrenceId;
    }
    await ref.read(createTaskAllocationProvider)(
      todoId: todoId,
      startAt: start,
      endAt: end,
      occurrenceId: occurrenceId,
    );
    return true;
  }

  void _toast(BuildContext context, String message, {SnackBarAction? action}) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.hideCurrentSnackBar();
    messenger?.showR9SnackBar(
      SnackBar(
        content: Text(message),
        action: action,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
