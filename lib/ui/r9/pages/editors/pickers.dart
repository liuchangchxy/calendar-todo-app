part of '../editors.dart';

// ── Dialog chrome ─────────────────────────────────────────────────────────

Future<T?> _showR9Dialog<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  double maxWidth = 440,
}) {
  return showDialog<T>(
    context: context,
    barrierColor: context.r9.scrim,
    builder: (dialogContext) => Dialog(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: maxWidth,
          maxHeight: MediaQuery.sizeOf(dialogContext).height * 0.88,
        ),
        child: Material(
          color: dialogContext.r9.surface,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(R9Size.r6),
            side: BorderSide(color: dialogContext.r9.line),
          ),
          child: builder(dialogContext),
        ),
      ),
    ),
  );
}

class _DialogHead extends StatelessWidget {
  const _DialogHead({required this.title, required this.onClose});

  final String title;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return Container(
      height: 50,
      padding: const EdgeInsets.fromLTRB(18, 0, 10, 0),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: ds.lineSoft)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: R9Type.sheetTitle.copyWith(color: ds.ink),
            ),
          ),
          R9IconButton(icon: Icons.close, iconSize: 15, onPressed: onClose),
        ],
      ),
    );
  }
}

class _DialogFoot extends StatelessWidget {
  const _DialogFoot({
    required this.cancelLabel,
    required this.applyLabel,
    required this.onCancel,
    required this.onApply,
  });

  final String cancelLabel;
  final String applyLabel;
  final VoidCallback onCancel;
  final VoidCallback onApply;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: ds.lineSoft)),
      ),
      child: Row(
        children: [
          const Spacer(),
          R9Button(
            label: cancelLabel,
            variant: R9ButtonVariant.ghost,
            onPressed: onCancel,
          ),
          const SizedBox(width: 8),
          R9Button(
            label: applyLabel,
            variant: R9ButtonVariant.primary,
            onPressed: onApply,
          ),
        ],
      ),
    );
  }
}

// ── Repeat rule draft ────────────────────────────────────────────────────

enum R9RepeatFrequency { none, daily, weekly, monthly, yearly }

enum R9RepeatEndMode { never, onDate, afterCount }

class R9RepeatDraft {
  const R9RepeatDraft({
    this.frequency = R9RepeatFrequency.none,
    this.interval = 1,
    this.weekdays = const {},
    this.endMode = R9RepeatEndMode.never,
    this.until,
    this.count,
    this.unsupportedRule,
    this.explicitWeekdays = false,
  });

  final R9RepeatFrequency frequency;
  final int interval;
  final Set<int> weekdays;
  final R9RepeatEndMode endMode;
  final DateTime? until;
  final int? count;

  /// True when BYDAY came from the saved rule or the user chose weekdays.
  /// A plain `FREQ=WEEKLY` keeps following the anchor's weekday; writing BYDAY
  /// there would freeze the series to the old day when the deadline moves.
  final bool explicitWeekdays;

  /// Set when an existing rule uses parts this editor cannot express. The raw
  /// rule is preserved until a dedicated editor can own it.
  final String? unsupportedRule;

  bool get isNone => frequency == R9RepeatFrequency.none;

  bool get isUnsupported => unsupportedRule != null;

  static R9RepeatDraft fromRule(String? rrule, {DateTime? fallbackStart}) {
    final parts = _ruleParts(rrule);
    if (parts == null) return const R9RepeatDraft();
    const supported = {'FREQ', 'INTERVAL', 'BYDAY', 'UNTIL', 'COUNT'};
    if (parts.keys.any((key) => !supported.contains(key))) {
      return R9RepeatDraft(unsupportedRule: rrule);
    }
    final byDayRaw = parts['BYDAY'];
    if (byDayRaw != null &&
        byDayRaw.split(',').any((token) => RegExp(r'\d').hasMatch(token))) {
      return R9RepeatDraft(unsupportedRule: rrule);
    }
    final freq = parts['FREQ'];
    final frequency = switch (freq) {
      'DAILY' => R9RepeatFrequency.daily,
      'WEEKLY' => R9RepeatFrequency.weekly,
      'MONTHLY' => R9RepeatFrequency.monthly,
      'YEARLY' => R9RepeatFrequency.yearly,
      _ => R9RepeatFrequency.none,
    };
    if (frequency == R9RepeatFrequency.none) {
      return R9RepeatDraft(unsupportedRule: rrule);
    }
    final interval = int.tryParse(parts['INTERVAL'] ?? '1') ?? 1;
    final weekdays = <int>{};
    final byDay = parts['BYDAY'];
    // BYDAY is only expressible on a weekly rule. Keeping it for DAILY,
    // MONTHLY or YEARLY would silently drop a valid part on save, so the raw
    // rule is preserved instead of being "edited" into something else.
    if (byDay != null &&
        byDay.isNotEmpty &&
        frequency != R9RepeatFrequency.weekly) {
      return R9RepeatDraft(unsupportedRule: rrule);
    }
    if (byDay != null && byDay.isNotEmpty) {
      for (final token in byDay.split(',')) {
        final code = token.replaceAll(RegExp(r'^[-+]?\d+'), '');
        final index = const [
          'MO',
          'TU',
          'WE',
          'TH',
          'FR',
          'SA',
          'SU',
        ].indexOf(code);
        if (index >= 0) weekdays.add(index + 1);
      }
    }
    if (frequency == R9RepeatFrequency.weekly && weekdays.isEmpty) {
      final seed = fallbackStart ?? DateTime.now();
      weekdays.add(seed.weekday);
    }
    final count = int.tryParse(parts['COUNT'] ?? '');
    final until = _parseUntil(parts['UNTIL']);
    return R9RepeatDraft(
      frequency: frequency,
      interval: interval,
      weekdays: weekdays,
      explicitWeekdays: byDay != null && byDay.isNotEmpty,
      endMode: until != null
          ? R9RepeatEndMode.onDate
          : (count != null
                ? R9RepeatEndMode.afterCount
                : R9RepeatEndMode.never),
      until: until,
      count: count,
    );
  }

  /// The canonical bare RRULE. [valueType] must match the recurrence anchor so
  /// a timed series does not write a DATE rule (and the reverse).
  String? toRrule({
    required RecurrenceValueType valueType,
    required DateTime anchor,
  }) {
    if (unsupportedRule != null) return unsupportedRule;
    if (isNone) return null;
    final parts = <String>[
      'FREQ=${switch (frequency) {
        R9RepeatFrequency.daily => 'DAILY',
        R9RepeatFrequency.weekly => 'WEEKLY',
        R9RepeatFrequency.monthly => 'MONTHLY',
        R9RepeatFrequency.yearly => 'YEARLY',
        R9RepeatFrequency.none => 'DAILY',
      }}',
    ];
    if (interval > 1) parts.add('INTERVAL=$interval');
    if (frequency == R9RepeatFrequency.weekly &&
        explicitWeekdays &&
        weekdays.isNotEmpty) {
      const codes = ['MO', 'TU', 'WE', 'TH', 'FR', 'SA', 'SU'];
      final ordered = weekdays.toList()..sort();
      parts.add('BYDAY=${ordered.map((day) => codes[day - 1]).join(',')}');
    }
    if (endMode == R9RepeatEndMode.onDate && until != null) {
      if (valueType == RecurrenceValueType.date) {
        parts.add(
          'UNTIL=${until!.year.toString().padLeft(4, '0')}'
          '${until!.month.toString().padLeft(2, '0')}'
          '${until!.day.toString().padLeft(2, '0')}',
        );
      } else {
        final endOfDay = DateTime(
          until!.year,
          until!.month,
          until!.day,
          23,
          59,
          59,
        ).toUtc();
        parts.add(
          'UNTIL=${endOfDay.year.toString().padLeft(4, '0')}'
          '${endOfDay.month.toString().padLeft(2, '0')}'
          '${endOfDay.day.toString().padLeft(2, '0')}T'
          '${endOfDay.hour.toString().padLeft(2, '0')}'
          '${endOfDay.minute.toString().padLeft(2, '0')}'
          '${endOfDay.second.toString().padLeft(2, '0')}Z',
        );
      }
    } else if (endMode == R9RepeatEndMode.afterCount &&
        count != null &&
        count! > 0) {
      parts.add('COUNT=$count');
    }
    return parts.join(';');
  }
}

Map<String, String>? _ruleParts(String? rrule) {
  if (rrule == null || rrule.trim().isEmpty) return null;
  final raw = rrule.trim().startsWith('RRULE:')
      ? rrule.trim().substring(6)
      : rrule.trim();
  final result = <String, String>{};
  for (final component in raw.split(';')) {
    final index = component.indexOf('=');
    if (index <= 0) continue;
    result[component.substring(0, index).toUpperCase()] = component
        .substring(index + 1)
        .toUpperCase();
  }
  return result;
}

DateTime? _parseUntil(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  if (RegExp(r'^\d{8}$').hasMatch(raw)) {
    return DateTime(
      int.parse(raw.substring(0, 4)),
      int.parse(raw.substring(4, 6)),
      int.parse(raw.substring(6, 8)),
    );
  }
  if (RegExp(r'^\d{8}T\d{6}Z$').hasMatch(raw)) {
    return DateTime.utc(
      int.parse(raw.substring(0, 4)),
      int.parse(raw.substring(4, 6)),
      int.parse(raw.substring(6, 8)),
      int.parse(raw.substring(9, 11)),
      int.parse(raw.substring(11, 13)),
      int.parse(raw.substring(13, 15)),
    ).toLocal();
  }
  return DateTime.tryParse(raw);
}

class R9RepeatEditResult {
  const R9RepeatEditResult(this.draft);
  final R9RepeatDraft draft;
}

Future<R9RepeatEditResult?> showR9RepeatEditor(
  BuildContext context, {
  required R9RepeatDraft initial,
  required DateTime anchor,
  required bool dateOnly,
  required bool lockUnsupported,
}) {
  final l = R9EditorStrings.of(context);
  return _showR9Dialog<R9RepeatEditResult>(
    context,
    maxWidth: 440,
    builder: (dialogContext) => _RepeatDialog(
      initial: initial,
      anchor: anchor,
      dateOnly: dateOnly,
      lockUnsupported: lockUnsupported,
      l: l,
    ),
  );
}

class _RepeatDialog extends StatefulWidget {
  const _RepeatDialog({
    required this.initial,
    required this.anchor,
    required this.dateOnly,
    required this.lockUnsupported,
    required this.l,
  });

  final R9RepeatDraft initial;
  final DateTime anchor;
  final bool dateOnly;
  final bool lockUnsupported;
  final R9EditorStrings l;

  @override
  State<_RepeatDialog> createState() => _RepeatDialogState();
}

class _RepeatDialogState extends State<_RepeatDialog> {
  late R9RepeatFrequency _frequency;
  late int _interval;
  late Set<int> _weekdays;
  late bool _explicitWeekdays;
  late R9RepeatEndMode _endMode;
  DateTime? _until;
  int? _count;
  late final TextEditingController _intervalController;
  late final TextEditingController _countController;
  String? _error;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _frequency = initial.frequency;
    _interval = initial.interval;
    _weekdays = {...initial.weekdays};
    _explicitWeekdays = initial.explicitWeekdays;
    _endMode = initial.endMode;
    _until = initial.until;
    _count = initial.count;
    _intervalController = TextEditingController(text: '$_interval');
    _countController = TextEditingController(text: '${_count ?? 10}');
  }

  @override
  void dispose() {
    _intervalController.dispose();
    _countController.dispose();
    super.dispose();
  }

  bool get _locked => widget.lockUnsupported && widget.initial.isUnsupported;

  @override
  Widget build(BuildContext context) {
    final l = widget.l;
    final ds = context.r9;
    final weekdayLabels = [
      for (var weekday = 1; weekday <= 7; weekday++)
        l.weekday(DateTime(2024, 1, weekday)),
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _DialogHead(
          title: l.repeatEditorTitle,
          onClose: () => Navigator.of(context).pop(),
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_locked) _EditorNote(l.legacyRecurrenceLocked),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    R9Chip(
                      label: l.repeatNever,
                      selected: _frequency == R9RepeatFrequency.none,
                      onTap: _locked
                          ? null
                          : () => setState(() {
                              _frequency = R9RepeatFrequency.none;
                              _until = null;
                              _count = null;
                            }),
                    ),
                    R9Chip(
                      label: l.repeatDaily,
                      selected: _frequency == R9RepeatFrequency.daily,
                      onTap: _locked
                          ? null
                          : () => setState(
                              () => _frequency = R9RepeatFrequency.daily,
                            ),
                    ),
                    R9Chip(
                      label: l.repeatWeekly,
                      selected: _frequency == R9RepeatFrequency.weekly,
                      onTap: _locked
                          ? null
                          : () => setState(() {
                              _frequency = R9RepeatFrequency.weekly;
                              if (_weekdays.isEmpty) {
                                _weekdays.add(widget.anchor.weekday);
                              }
                            }),
                    ),
                    R9Chip(
                      label: l.repeatMonthly,
                      selected: _frequency == R9RepeatFrequency.monthly,
                      onTap: _locked
                          ? null
                          : () => setState(
                              () => _frequency = R9RepeatFrequency.monthly,
                            ),
                    ),
                    R9Chip(
                      label: l.repeatYearly,
                      selected: _frequency == R9RepeatFrequency.yearly,
                      onTap: _locked
                          ? null
                          : () => setState(
                              () => _frequency = R9RepeatFrequency.yearly,
                            ),
                    ),
                  ],
                ),
                if (_frequency != R9RepeatFrequency.none) ...[
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Text(
                        l.repeatEvery,
                        style: R9Type.fieldLabel.copyWith(color: ds.muted),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 72,
                        child: TextField(
                          controller: _intervalController,
                          enabled: !_locked,
                          keyboardType: TextInputType.number,
                          style: R9Type.fieldValue.copyWith(color: ds.ink),
                          decoration: const InputDecoration(
                            isDense: true,
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 8,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(switch (_frequency) {
                        R9RepeatFrequency.daily => l.repeatUnitDay,
                        R9RepeatFrequency.weekly => l.repeatUnitWeek,
                        R9RepeatFrequency.monthly => l.repeatUnitMonth,
                        R9RepeatFrequency.yearly => l.repeatUnitYear,
                        R9RepeatFrequency.none => '',
                      }, style: R9Type.fieldLabel.copyWith(color: ds.muted)),
                    ],
                  ),
                  if (_frequency == R9RepeatFrequency.weekly) ...[
                    const SizedBox(height: 14),
                    Text(
                      l.repeatWeekdays,
                      style: R9Type.fieldValue.copyWith(color: ds.ink2),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (var weekday = 1; weekday <= 7; weekday++)
                          R9Chip(
                            label: weekdayLabels[weekday - 1],
                            selected: _weekdays.contains(weekday),
                            onTap: _locked
                                ? null
                                : () => setState(() {
                                    _explicitWeekdays = true;
                                    if (_weekdays.contains(weekday)) {
                                      if (_weekdays.length > 1) {
                                        _weekdays.remove(weekday);
                                      }
                                    } else {
                                      _weekdays.add(weekday);
                                    }
                                  }),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 16),
                  Text(
                    l.repeatEnd,
                    style: R9Type.fieldValue.copyWith(color: ds.ink2),
                  ),
                  const SizedBox(height: 6),
                  R9Segmented<R9RepeatEndMode>(
                    value: _endMode,
                    onChanged: _locked
                        ? (_) {}
                        : (mode) => setState(() {
                            _endMode = mode;
                            if (mode == R9RepeatEndMode.onDate) {
                              _until ??= widget.anchor.add(
                                const Duration(days: 30),
                              );
                            }
                          }),
                    options: [
                      R9SegmentedOption(
                        R9RepeatEndMode.never,
                        l.repeatEndNever,
                      ),
                      R9SegmentedOption(R9RepeatEndMode.onDate, l.repeatEndOn),
                      R9SegmentedOption(
                        R9RepeatEndMode.afterCount,
                        l.repeatEndAfter,
                      ),
                    ],
                  ),
                  if (_endMode == R9RepeatEndMode.onDate) ...[
                    const SizedBox(height: 8),
                    _EditorField(
                      label: l.repeatEndDate,
                      value: _until == null
                          ? l.notSet
                          : l.monthDayYear(_until!),
                      icon: Icons.calendar_today_outlined,
                      onTap: _locked
                          ? null
                          : () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: _until ?? widget.anchor,
                                firstDate: DateTime(
                                  widget.anchor.year,
                                  widget.anchor.month,
                                  widget.anchor.day,
                                ),
                                lastDate: DateTime(2100),
                                locale: Localizations.localeOf(context),
                              );
                              if (picked != null) {
                                setState(() => _until = picked);
                              }
                            },
                    ),
                  ],
                  if (_endMode == R9RepeatEndMode.afterCount) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text(
                          l.repeatEndCount,
                          style: R9Type.fieldLabel.copyWith(color: ds.muted),
                        ),
                        const SizedBox(width: 10),
                        SizedBox(
                          width: 84,
                          child: TextField(
                            controller: _countController,
                            enabled: !_locked,
                            keyboardType: TextInputType.number,
                            style: R9Type.fieldValue.copyWith(color: ds.ink),
                            decoration: const InputDecoration(
                              isDense: true,
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 8,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(_error!, style: R9Type.meta.copyWith(color: ds.danger)),
                ],
              ],
            ),
          ),
        ),
        _DialogFoot(
          cancelLabel: l.cancel,
          applyLabel: l.apply,
          onCancel: () => Navigator.of(context).pop(),
          onApply: _apply,
        ),
      ],
    );
  }

  void _apply() {
    if (_locked) {
      Navigator.of(context).pop(R9RepeatEditResult(widget.initial));
      return;
    }
    if (_frequency == R9RepeatFrequency.none) {
      Navigator.of(context).pop(const R9RepeatEditResult(R9RepeatDraft()));
      return;
    }
    final interval = int.tryParse(_intervalController.text.trim());
    if (interval == null || interval < 1 || interval > 30) {
      setState(() => _error = widget.l.invalidInterval);
      return;
    }
    int? count;
    if (_endMode == R9RepeatEndMode.afterCount) {
      count = int.tryParse(_countController.text.trim());
      if (count == null || count < 1 || count > 999) {
        setState(() => _error = widget.l.invalidCount);
        return;
      }
    }
    if (_endMode == R9RepeatEndMode.onDate) {
      final until = _until;
      if (until == null) {
        setState(() => _error = widget.l.repeatEndDate);
        return;
      }
      final anchorDay = DateTime(
        widget.anchor.year,
        widget.anchor.month,
        widget.anchor.day,
      );
      final untilDay = DateTime(until.year, until.month, until.day);
      if (untilDay.isBefore(anchorDay)) {
        setState(
          () => _error = widget.l.untilBeforeStart(
            widget.l.monthDay(widget.anchor),
          ),
        );
        return;
      }
    }
    Navigator.of(context).pop(
      R9RepeatEditResult(
        R9RepeatDraft(
          frequency: _frequency,
          interval: interval,
          weekdays: _frequency == R9RepeatFrequency.weekly
              ? {..._weekdays}
              : const {},
          explicitWeekdays:
              _frequency == R9RepeatFrequency.weekly && _explicitWeekdays,
          endMode: _endMode,
          until: _endMode == R9RepeatEndMode.onDate ? _until : null,
          count: _endMode == R9RepeatEndMode.afterCount ? count : null,
        ),
      ),
    );
  }
}

// ── Reminder editor ──────────────────────────────────────────────────────

class R9ReminderDraft {
  const R9ReminderDraft({this.id, required this.triggerTime});

  final int? id;
  final DateTime triggerTime;
}

String _reminderLabel(
  R9EditorStrings l,
  DateTime trigger,
  DateTime? anchor,
  DateTime today,
) {
  if (anchor != null) {
    final delta = anchor.difference(trigger);
    if (delta == Duration.zero) return l.reminderOnTime;
    if (delta.inDays >= 1 && delta.inHours % 24 == 0) {
      return l.reminderBeforeDays(delta.inDays);
    }
    if (delta.inHours >= 1 && delta.inMinutes % 60 == 0) {
      return l.reminderBeforeHours(delta.inHours);
    }
    if (delta.inMinutes >= 1) {
      return l.reminderBeforeMinutes(delta.inMinutes);
    }
  }
  return l.reminderAt(l.relative(trigger, today), l.clock(trigger));
}

Future<List<R9ReminderDraft>?> showR9ReminderEditor(
  BuildContext context, {
  required List<R9ReminderDraft> initial,
  required DateTime? anchor,
}) {
  final l = R9EditorStrings.of(context);
  return _showR9Dialog<List<R9ReminderDraft>>(
    context,
    maxWidth: 460,
    builder: (_) => _ReminderDialog(initial: initial, anchor: anchor, l: l),
  );
}

class _ReminderDialog extends StatefulWidget {
  const _ReminderDialog({
    required this.initial,
    required this.anchor,
    required this.l,
  });

  final List<R9ReminderDraft> initial;
  final DateTime? anchor;
  final R9EditorStrings l;

  @override
  State<_ReminderDialog> createState() => _ReminderDialogState();
}

class _ReminderDialogState extends State<_ReminderDialog> {
  late final List<R9ReminderDraft> _items;
  late DateTime _custom;

  @override
  void initState() {
    super.initState();
    _items = [...widget.initial];
    _custom = _defaultCustom();
  }

  DateTime _defaultCustom() {
    final base = widget.anchor ?? DateTime.now().add(const Duration(hours: 1));
    return DateTime(base.year, base.month, base.day, base.hour, base.minute);
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.l;
    final ds = context.r9;
    final today = DateTime.now();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _DialogHead(
          title: l.reminderEditorTitle,
          onClose: () => Navigator.of(context).pop(),
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l.reminderExisting,
                  style: R9Type.fieldValue.copyWith(color: ds.ink2),
                ),
                if (_items.isEmpty)
                  _EmptyHint(l.noReminders)
                else
                  for (final item in [..._items])
                    InkWell(
                      onTap: () => _edit(item),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 46),
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: ds.lineSoft),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(R9Icons.reminder, size: 15, color: ds.muted),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _reminderLabel(
                                  l,
                                  item.triggerTime,
                                  widget.anchor,
                                  today,
                                ),
                                style: R9Type.body.copyWith(color: ds.ink2),
                              ),
                            ),
                            R9IconButton(
                              icon: Icons.close,
                              iconSize: 13,
                              onPressed: () =>
                                  setState(() => _items.remove(item)),
                            ),
                          ],
                        ),
                      ),
                    ),
                const SizedBox(height: 16),
                Text(
                  l.reminderAdd,
                  style: R9Type.fieldValue.copyWith(color: ds.ink2),
                ),
                const SizedBox(height: 6),
                if (widget.anchor == null)
                  _EmptyHint(l.reminderNoAnchor)
                else
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _preset(l.reminderOnTime, Duration.zero),
                      _preset(
                        l.reminderBeforeMinutes(5),
                        const Duration(minutes: 5),
                      ),
                      _preset(
                        l.reminderBeforeMinutes(15),
                        const Duration(minutes: 15),
                      ),
                      _preset(
                        l.reminderBeforeMinutes(30),
                        const Duration(minutes: 30),
                      ),
                      _preset(
                        l.reminderBeforeHours(1),
                        const Duration(hours: 1),
                      ),
                      _preset(l.reminderBeforeDays(1), const Duration(days: 1)),
                    ],
                  ),
                const SizedBox(height: 12),
                Text(
                  l.reminderAbsolute,
                  style: R9Type.fieldLabel.copyWith(color: ds.muted),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    R9Chip(
                      label: l.monthDay(_custom),
                      icon: Icons.calendar_today_outlined,
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _custom,
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                          locale: Localizations.localeOf(context),
                        );
                        if (picked != null) {
                          setState(
                            () => _custom = DateTime(
                              picked.year,
                              picked.month,
                              picked.day,
                              _custom.hour,
                              _custom.minute,
                            ),
                          );
                        }
                      },
                    ),
                    const SizedBox(width: 6),
                    R9Chip(
                      label: l.clock(_custom),
                      icon: R9Icons.event,
                      onTap: () async {
                        final picked = await showTimePicker(
                          context: context,
                          initialTime: TimeOfDay.fromDateTime(_custom),
                        );
                        if (picked != null) {
                          setState(
                            () => _custom = DateTime(
                              _custom.year,
                              _custom.month,
                              _custom.day,
                              picked.hour,
                              picked.minute,
                            ),
                          );
                        }
                      },
                    ),
                    const SizedBox(width: 8),
                    R9Button(
                      label: l.add,
                      small: true,
                      onPressed: () => setState(
                        () => _items.add(R9ReminderDraft(triggerTime: _custom)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        _DialogFoot(
          cancelLabel: l.cancel,
          applyLabel: l.apply,
          onCancel: () => Navigator.of(context).pop(),
          onApply: () => Navigator.of(context).pop(_items),
        ),
      ],
    );
  }

  Widget _preset(String label, Duration before) {
    return R9Chip(
      label: label,
      onTap: () => setState(
        () => _items.add(
          R9ReminderDraft(triggerTime: widget.anchor!.subtract(before)),
        ),
      ),
    );
  }

  Future<void> _edit(R9ReminderDraft item) async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: item.triggerTime,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      locale: Localizations.localeOf(context),
    );
    if (pickedDate == null || !mounted) return;
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(item.triggerTime),
    );
    if (pickedTime == null || !mounted) return;
    final next = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );
    setState(() {
      final index = _items.indexOf(item);
      if (index >= 0) {
        _items[index] = R9ReminderDraft(id: item.id, triggerTime: next);
      }
    });
  }
}

// ── Tag editor ───────────────────────────────────────────────────────────

Future<Set<int>?> showR9TagEditor(
  BuildContext context,
  WidgetRef ref, {
  required Set<int> initial,
}) {
  final l = R9EditorStrings.of(context);
  return _showR9Dialog<Set<int>>(
    context,
    maxWidth: 460,
    builder: (_) => _TagDialog(initial: initial, l: l),
  );
}

class _TagDialog extends ConsumerStatefulWidget {
  const _TagDialog({required this.initial, required this.l});

  final Set<int> initial;
  final R9EditorStrings l;

  @override
  ConsumerState<_TagDialog> createState() => _TagDialogState();
}

class _TagDialogState extends ConsumerState<_TagDialog> {
  late final Set<int> _selected;
  final TextEditingController _query = TextEditingController();
  bool _creating = false;

  @override
  void initState() {
    super.initState();
    _selected = {...widget.initial};
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.l;
    final ds = context.r9;
    final tags = ref.watch(tagsProvider).valueOrNull ?? const <Tag>[];
    final byId = {for (final tag in tags) tag.id: tag};
    final query = _query.text.trim().toLowerCase();
    final available = tags
        .where((tag) => !_selected.contains(tag.id))
        .where((tag) => query.isEmpty || tag.name.toLowerCase().contains(query))
        .toList();
    final exact = tags.any((tag) => tag.name.toLowerCase() == query);
    final selectedTags = [
      for (final id in _selected)
        if (byId[id] != null) byId[id]!,
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _DialogHead(
          title: l.tagEditorTitle,
          onClose: () => Navigator.of(context).pop(),
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l.selectedTags,
                  style: R9Type.fieldValue.copyWith(color: ds.ink2),
                ),
                const SizedBox(height: 6),
                if (selectedTags.isEmpty)
                  _EmptyHint(l.noTags)
                else
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final tag in selectedTags)
                        R9Chip(
                          label: tag.name,
                          leading: R9Dot(
                            color: r9ColorFromHex(tag.color),
                            size: 6,
                          ),
                          onRemove: () =>
                              setState(() => _selected.remove(tag.id)),
                        ),
                    ],
                  ),
                const SizedBox(height: 14),
                TextField(
                  controller: _query,
                  onChanged: (_) => setState(() {}),
                  style: R9Type.body.copyWith(color: ds.ink),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: l.tagSearchHint,
                    hintStyle: R9Type.body.copyWith(color: ds.faint),
                    prefixIcon: Icon(Icons.search, size: 16, color: ds.muted),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(R9Size.r4),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  l.availableTags,
                  style: R9Type.fieldValue.copyWith(color: ds.ink2),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final tag in available)
                      R9Chip(
                        label: tag.name,
                        leading: R9Dot(
                          color: r9ColorFromHex(tag.color),
                          size: 6,
                        ),
                        onTap: () => setState(() => _selected.add(tag.id)),
                      ),
                    if (query.isNotEmpty && !exact)
                      R9Chip(
                        label: l.createTagNamed(_query.text.trim()),
                        icon: Icons.add,
                        onTap: _creating
                            ? null
                            : () => _create(_query.text.trim()),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        _DialogFoot(
          cancelLabel: l.cancel,
          applyLabel: l.apply,
          onCancel: () => Navigator.of(context).pop(),
          onApply: () => Navigator.of(context).pop({..._selected}),
        ),
      ],
    );
  }

  Future<void> _create(String name) async {
    if (_creating || name.isEmpty) return;
    setState(() => _creating = true);
    try {
      final id = await ref.read(createTagProvider)(name: name);
      if (!mounted) return;
      setState(() {
        _selected.add(id);
        _query.clear();
        _creating = false;
      });
    } catch (error) {
      debugPrint('r9 editor: create tag failed: $error');
      if (mounted) setState(() => _creating = false);
    }
  }
}

// ── Calendar picker ──────────────────────────────────────────────────────

Future<int?> showR9CalendarPicker(
  BuildContext context,
  WidgetRef ref, {
  required int? selected,
}) {
  final l = R9EditorStrings.of(context);
  final calendars = ref.read(r9CalendarsProvider);
  return _showR9Dialog<int>(
    context,
    maxWidth: 380,
    builder: (dialogContext) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _DialogHead(
          title: l.calendarPickerTitle,
          onClose: () => Navigator.of(dialogContext).pop(),
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (calendars.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      l.noCalendar,
                      style: R9Type.body.copyWith(
                        color: dialogContext.r9.muted,
                      ),
                    ),
                  )
                else
                  for (final calendar in calendars.values)
                    InkWell(
                      borderRadius: BorderRadius.circular(R9Size.r4),
                      onTap: () => Navigator.of(dialogContext).pop(calendar.id),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 48),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Row(
                          children: [
                            R9Dot(
                              color: r9CalendarColor(
                                calendars,
                                calendar.id,
                                dialogContext,
                              ),
                              size: 8,
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Text(
                                calendar.name,
                                style: R9Type.body.copyWith(
                                  color: dialogContext.r9.ink2,
                                ),
                              ),
                            ),
                            if (calendar.isDefault)
                              Text(
                                l.defaultCalendar,
                                style: R9Type.micro.copyWith(
                                  color: dialogContext.r9.faint,
                                ),
                              ),
                            if (selected == calendar.id) ...[
                              const SizedBox(width: 8),
                              Icon(
                                Icons.check,
                                size: 15,
                                color: dialogContext.r9.primary,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

// ── Attachments ──────────────────────────────────────────────────────────

class R9AttachmentDraft {
  const R9AttachmentDraft({
    this.stored,
    required this.fileName,
    this.mimeType,
    this.fileSize = 0,
    this.bytes,
    this.sourcePath,
  });

  final Attachment? stored;
  final String fileName;
  final String? mimeType;
  final int fileSize;
  final Uint8List? bytes;
  final String? sourcePath;

  int? get id => stored?.id;

  factory R9AttachmentDraft.fromRow(Attachment row) => R9AttachmentDraft(
    stored: row,
    fileName: row.fileName,
    mimeType: row.mimeType,
    fileSize: row.fileSize,
  );
}

Future<R9AttachmentDraft?> r9PickAttachmentDraft() async {
  final result = await FilePicker.platform.pickFiles(withData: true);
  if (result == null || result.files.isEmpty) return null;
  final file = result.files.first;
  return R9AttachmentDraft(
    fileName: file.name,
    mimeType: attachmentMimeType(stored: file.extension, fileName: file.name),
    fileSize: file.size,
    bytes: file.bytes,
    sourcePath: file.path,
  );
}

Future<void> r9OpenAttachmentDraft(
  BuildContext context,
  WidgetRef ref,
  R9AttachmentDraft draft,
) async {
  final stored = draft.stored;
  if (stored != null) {
    await openR9Attachment(context, ref, stored);
    return;
  }
  final l = R9EditorStrings.of(context);
  final bytes = draft.bytes;
  if (bytes == null) {
    _showSnack(context, l.attachmentUnavailable);
    return;
  }
  final mime = attachmentMimeType(
    stored: draft.mimeType,
    fileName: draft.fileName,
  );
  try {
    if (ref.read(isWebProvider)) {
      ref.read(webBytesDownloaderProvider)(
        bytes: bytes,
        filename: draft.fileName,
        mimeType: mime,
      );
      return;
    }
    await Share.shareXFiles([
      XFile.fromData(bytes, name: draft.fileName, mimeType: mime),
    ], subject: draft.fileName);
  } catch (error) {
    debugPrint('r9 editor: draft attachment open failed: $error');
    if (context.mounted) _showSnack(context, l.attachmentOpenFailed);
  }
}

// ── Attachment rows (shared by both editors) ─────────────────────────────

Widget _attachmentRows(
  BuildContext context,
  WidgetRef ref,
  R9EditorStrings l,
  List<R9AttachmentDraft> items, {
  required void Function(R9AttachmentDraft) onRemove,
}) {
  if (items.isEmpty) return _EmptyHint(l.noAttachments);
  final ds = context.r9;
  return Column(
    children: [
      for (final item in items)
        Container(
          constraints: const BoxConstraints(minHeight: 50),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: ds.lineSoft)),
          ),
          child: Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: ds.surface3,
                  borderRadius: BorderRadius.circular(R9Size.r3),
                ),
                child: Icon(
                  Icons.insert_drive_file_outlined,
                  size: 14,
                  color: ds.muted,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      item.fileName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: R9Type.body.copyWith(color: ds.ink2),
                    ),
                    Text(
                      [
                        if (item.fileSize > 0) l.fileSize(item.fileSize),
                        item.stored?.serverFileRef != null
                            ? l.attachmentSynced
                            : l.attachmentLocalOnly,
                      ].join(' · '),
                      style: R9Type.micro.copyWith(color: ds.muted),
                    ),
                  ],
                ),
              ),
              R9IconButton(
                icon: Icons.open_in_new,
                iconSize: 15,
                tooltip: l.openAttachment,
                onPressed: () => r9OpenAttachmentDraft(context, ref, item),
              ),
              R9IconButton(
                icon: Icons.delete_outline,
                iconSize: 15,
                tooltip: l.removeAttachment,
                onPressed: () => onRemove(item),
              ),
            ],
          ),
        ),
    ],
  );
}

// ── Occurrence picker ────────────────────────────────────────────────────

Future<ProjectedTaskInstance?> showR9OccurrencePicker(
  BuildContext context,
  WidgetRef ref, {
  required Todo todo,
}) async {
  final l = R9EditorStrings.of(context);
  var fresh = todo;
  try {
    if (fresh.syncId == null) {
      fresh = await ref.read(ensureTodoSyncIdentityProvider)(fresh.id);
    }
    if (TodoRecurrence.fromTodo(fresh).isUnknownLegacy) {
      if (context.mounted) _showSnack(context, l.unsupportedLegacyRecurrence);
      return null;
    }
    final db = ref.read(databaseProvider);
    final anchor = DateTime.now();
    final items = await loadOccurrencePage(
      db,
      fresh,
      historyPage: 1,
      anchorDate: anchor,
    );
    if (!context.mounted) return null;
    if (items.isEmpty) {
      _showSnack(context, l.noOccurrences);
      return null;
    }
    return await _showR9Dialog<ProjectedTaskInstance>(
      context,
      maxWidth: 420,
      builder: (_) => _OccurrenceDialog(
        initialItems: items,
        l: l,
        loadEarlier: (page) => loadOccurrencePage(
          db,
          fresh,
          historyPage: page,
          anchorDate: anchor,
        ),
      ),
    );
  } catch (error) {
    debugPrint('r9 editor: occurrence load failed: $error');
    if (context.mounted) _showSnack(context, l.occurrenceLoadFailed);
    return null;
  }
}

class _OccurrenceDialog extends StatefulWidget {
  const _OccurrenceDialog({
    required this.initialItems,
    required this.loadEarlier,
    required this.l,
  });

  final List<ProjectedTaskInstance> initialItems;
  final Future<List<ProjectedTaskInstance>> Function(int page) loadEarlier;
  final R9EditorStrings l;

  @override
  State<_OccurrenceDialog> createState() => _OccurrenceDialogState();
}

class _OccurrenceDialogState extends State<_OccurrenceDialog> {
  late final List<ProjectedTaskInstance> _items = [...widget.initialItems];
  int _page = 1;
  bool _loading = false;
  bool _exhausted = false;

  R9EditorStrings get l => widget.l;

  Future<void> _loadEarlierPage() async {
    if (_loading || _exhausted) return;
    setState(() => _loading = true);
    try {
      final next = await widget.loadEarlier(_page + 1);
      if (!mounted) return;
      final known = {for (final item in _items) item.occurrenceId};
      setState(() {
        _items.insertAll(0, next.where((item) => known.add(item.occurrenceId)));
        _page += 1;
        _exhausted = next.isEmpty;
      });
    } catch (error) {
      debugPrint('r9 picker: earlier occurrences failed: $error');
      if (mounted) setState(() => _exhausted = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _DialogHead(
          title: l.selectOccurrence,
          onClose: () => Navigator.of(context).pop(),
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l.selectOccurrenceBody,
                  style: R9Type.meta.copyWith(color: ds.muted),
                ),
                const SizedBox(height: 8),
                for (final item in _items)
                  InkWell(
                    borderRadius: BorderRadius.circular(R9Size.r4),
                    onTap: () => Navigator.of(context).pop(item),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 46),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        border: Border(bottom: BorderSide(color: ds.lineSoft)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              _occurrenceLabel(l, item),
                              style: R9Type.body.copyWith(color: ds.ink2),
                            ),
                          ),
                          if (item.isCompleted)
                            Icon(Icons.check, size: 15, color: ds.primary),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 6),
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Center(
                      child: SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  )
                else if (!_exhausted)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: R9TextAction(
                      label: l.loadEarlierOccurrences,
                      onPressed: _loadEarlierPage,
                    ),
                  )
                else
                  Text(
                    l.noEarlierOccurrences,
                    style: R9Type.micro.copyWith(color: ds.faint),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _occurrenceLabel(R9EditorStrings l, ProjectedTaskInstance item) {
    final nominal = item.occurrence.nominalAnchor;
    if (nominal is LocalDate) {
      return l.monthDay(DateTime(nominal.year, nominal.month, nominal.day));
    }
    if (nominal is LocalDateTime) {
      return l.dateAndClock(
        DateTime(
          nominal.year,
          nominal.month,
          nominal.day,
          nominal.hour,
          nominal.minute,
        ),
      );
    }
    return item.occurrence.displayLabel;
  }
}
