part of '../editors.dart';

class _TodoEditorSheet extends ConsumerStatefulWidget {
  const _TodoEditorSheet({required this.todo, this.occurrenceId});

  final Todo todo;
  final String? occurrenceId;

  @override
  ConsumerState<_TodoEditorSheet> createState() => _TodoEditorSheetState();
}

class _TodoEditorSheetState extends ConsumerState<_TodoEditorSheet> {
  late final TextEditingController _title;
  late final TextEditingController _notes;
  late int _calendarId;
  late int _priority;
  late String _status;
  late DateTime? _due;
  late bool _dueHasTime;
  late R9RepeatDraft _repeat;
  late final R9RepeatDraft _initialRepeat;
  late bool _unknownLegacy;

  Set<int> _tagIds = {};
  Set<int> _initialTagIds = {};
  List<R9ReminderDraft> _reminders = [];
  List<Reminder> _initialReminders = [];
  List<R9AttachmentDraft> _attachments = [];
  List<Attachment> _initialAttachments = [];

  bool _loading = true;
  bool _saving = false;
  bool _aiBusy = false;
  String? _loadError;

  Todo get _todo => widget.todo;

  @override
  void initState() {
    super.initState();
    final todo = widget.todo;
    _title = TextEditingController(text: todo.summary);
    _notes = TextEditingController(text: todo.description ?? '');
    _calendarId = todo.calendarId;
    _priority = todo.priority;
    _status = todo.status;
    _due = todo.dueDate;
    _dueHasTime = dueHasClock(todo.dueDate, explicit: todo.dueHasTime);
    _unknownLegacy = _detectUnknownLegacy(todo);
    _repeat = R9RepeatDraft.fromRule(
      todo.rrule ?? todo.recurrenceRule,
      fallbackStart: todo.dueDate ?? todo.startDate,
    );
    _initialRepeat = _repeat;
    _loadAssociations();
  }

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  bool _detectUnknownLegacy(Todo todo) {
    try {
      return TodoRecurrence.fromTodo(todo).isUnknownLegacy;
    } catch (_) {
      return todo.rrule != null;
    }
  }

  Future<void> _loadAssociations() async {
    try {
      final tags = await ref.read(todoTagsProvider(_todo.id).future);
      final reminders = await ref.read(todoRemindersProvider(_todo.id).future);
      final attachments = await ref.read(
        todoAttachmentsProvider(_todo.id).future,
      );
      if (!mounted) return;
      setState(() {
        _tagIds = {for (final tag in tags) tag.id};
        _initialTagIds = {..._tagIds};
        _reminders = [
          for (final row in reminders)
            R9ReminderDraft(id: row.id, triggerTime: row.triggerTime),
        ];
        _initialReminders = reminders;
        _attachments = [
          for (final row in attachments) R9AttachmentDraft.fromRow(row),
        ];
        _initialAttachments = attachments;
        _loading = false;
        _loadError = null;
      });
    } catch (error) {
      debugPrint('r9 todo editor: association load failed: $error');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = R9EditorStrings.of(context).associationsFailed;
      });
    }
  }

  void _retryAssociations() {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    _loadAssociations();
  }

  bool get _ruleDateOnly {
    final start = _todo.startDate;
    if (start != null) return start.hour == 0 && start.minute == 0;
    return !_dueHasTime;
  }

  DateTime? get _ruleAnchor => _todo.startDate ?? _due;

  bool get _hasRule => !_repeat.isNone || _repeat.isUnsupported;

  bool get _repeatLocked => _unknownLegacy || _repeat.isUnsupported;

  RecurrenceSpec? _existingSpec(Todo todo) {
    try {
      return TodoRecurrence.fromTodo(todo).spec;
    } catch (_) {
      return null;
    }
  }

  String? get _previewRule {
    if (_unknownLegacy || _repeat.isUnsupported) {
      return _todo.recurrenceRule ?? _todo.rrule;
    }
    final anchor = _ruleAnchor;
    if (anchor == null) return _repeat.isNone ? null : _todo.rrule;
    return _repeat.toRrule(
      valueType: _ruleDateOnly
          ? RecurrenceValueType.date
          : RecurrenceValueType.dateTime,
      anchor: anchor,
    );
  }

  RecurrenceSpec? _buildSpec(R9EditorStrings l, {bool preserveRule = false}) {
    if (_unknownLegacy) return null;
    final existing = _existingSpec(_todo);
    if (_repeat.isUnsupported && existing == null) return null;
    if (_repeat.isNone && !_repeat.isUnsupported) return null;
    final start = _todo.startDate;
    final anchor = start ?? _due;
    if (anchor == null) {
      _showSnack(context, l.recurrenceNeedsDate);
      return null;
    }
    final dateOnly = _ruleDateOnly;
    final local = anchor.toLocal();
    final value = dateOnly
        ? LocalDate(local.year, local.month, local.day)
        : LocalDateTime(
            local.year,
            local.month,
            local.day,
            local.hour,
            local.minute,
            0,
          );
    // An untouched rule is written back verbatim. Rebuilding it from the
    // editor's limited vocabulary would rewrite a specific UNTIL into local
    // midnight and drop valid parts the editor never offered.
    final raw = preserveRule
        ? (_todo.recurrenceRule ?? _todo.rrule)
        : _repeat.isUnsupported
        ? existing!.rule.canonical
        : _repeat.toRrule(
            valueType: dateOnly
                ? RecurrenceValueType.date
                : RecurrenceValueType.dateTime,
            anchor: anchor,
          );
    if (raw == null) return null;
    return RecurrenceSpec.parse(
      anchor: RecurrenceAnchor(
        source: start != null
            ? RecurrenceAnchorSource.start
            : RecurrenceAnchorSource.due,
        value: value,
      ),
      timeZone: _recurrenceZone(_todo),
      rrule: raw,
    );
  }

  String _recurrenceZone(Todo todo) {
    try {
      final spec = TodoRecurrence.fromTodo(todo).spec;
      if (spec != null) return spec.timeZone;
    } catch (_) {
      // A malformed legacy row falls back to the device zone below.
    }
    ensureTodoRecurrenceTimeZonesInitialized();
    return tz.local.name;
  }

  @override
  Widget build(BuildContext context) {
    final l = R9EditorStrings.of(context);
    final desktop =
        MediaQuery.sizeOf(context).width >= R9Size.desktopBreakpoint;
    final body = _loading
        ? const Center(child: CircularProgressIndicator())
        : _loadError != null
        ? _EditorError(
            message: _loadError!,
            retryLabel: l.retry,
            onRetry: _retryAssociations,
          )
        : _buildForm(context, l);
    final hasAi = ref.watch(aiConfigProvider).valueOrNull != null;
    return PopScope(
      canPop: !_isDirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _requestClose();
      },
      child: _EditorShell(
        title: l.editorTodoTitle,
        onClose: _requestClose,
        desktop: desktop,
        actions: [
          if (hasAi)
            _aiBusy
                ? const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : R9IconButton(
                    icon: Icons.auto_awesome,
                    size: 30,
                    iconSize: 16,
                    tooltip: l.aiParse,
                    onPressed: _aiParse,
                  ),
        ],
        footer: _EditorFooter(
          saving: _saving || _loading,
          onCancel: _requestClose,
          onSave: _save,
          cancelLabel: l.cancel,
          saveLabel: l.save,
          savingLabel: l.saving,
        ),
        child: body,
      ),
    );
  }

  bool get _isDirty {
    if (_title.text.trim() != _todo.summary.trim()) return true;
    if (_notes.text.trim() != (_todo.description ?? '').trim()) return true;
    if (_calendarId != _todo.calendarId) return true;
    if (_priority != _todo.priority) return true;
    if (_status != _todo.status) return true;
    if (_dueHasTime != dueHasClock(_todo.dueDate, explicit: _todo.dueHasTime)) {
      return true;
    }
    if (_due?.millisecondsSinceEpoch != _todo.dueDate?.millisecondsSinceEpoch) {
      return true;
    }
    if (!_unknownLegacy && !_sameRepeat(_initialRepeat, _repeat)) return true;
    if (!setEquals(_tagIds, _initialTagIds)) return true;
    if (_reminders.length != _initialReminders.length) return true;
    final initialReminders = {
      for (final row in _initialReminders)
        row.id: row.triggerTime.millisecondsSinceEpoch,
    };
    for (final draft in _reminders) {
      final id = draft.id;
      if (id == null) return true;
      if (initialReminders[id] != draft.triggerTime.millisecondsSinceEpoch) {
        return true;
      }
    }
    if (_attachments.length != _initialAttachments.length) return true;
    final initialAttachments = {for (final row in _initialAttachments) row.id};
    for (final draft in _attachments) {
      if (draft.id == null || !initialAttachments.contains(draft.id)) {
        return true;
      }
    }
    return false;
  }

  static bool _sameRepeat(R9RepeatDraft a, R9RepeatDraft b) =>
      a.frequency == b.frequency &&
      a.interval == b.interval &&
      setEquals(a.weekdays, b.weekdays) &&
      a.endMode == b.endMode &&
      a.until?.millisecondsSinceEpoch == b.until?.millisecondsSinceEpoch &&
      a.count == b.count &&
      a.unsupportedRule == b.unsupportedRule &&
      a.explicitWeekdays == b.explicitWeekdays;

  Future<void> _requestClose() async {
    if (_saving) return;
    if (!_isDirty) {
      if (mounted) Navigator.of(context).pop();
      return;
    }
    final discard = await _confirmEditorDiscard(context);
    if (discard && mounted) Navigator.of(context).pop();
  }

  Future<void> _aiParse() async {
    if (_aiBusy) return;
    final l = R9EditorStrings.of(context);
    final text = _title.text.trim();
    if (text.isEmpty) {
      _showSnack(context, l.aiParseNeedsTitle);
      return;
    }
    final config = ref.read(aiConfigProvider).valueOrNull;
    if (config == null) {
      _showSnack(context, l.aiParseNeedsConfig);
      return;
    }
    setState(() => _aiBusy = true);
    try {
      final result = await ref.read(parseNaturalLanguageProvider)(
        config: config,
        input: text,
        type: 'todo',
      );
      if (!mounted) return;
      final filled = <String>[];
      setState(() {
        final rawDue = result['due_date'];
        if (rawDue is String && _due == null) {
          final parsed = DateTime.tryParse(rawDue);
          if (parsed != null) {
            _due = parsed;
            _dueHasTime = parsed.hour != 0 || parsed.minute != 0;
            filled.add(l.due);
          }
        }
        final priority = result['priority'];
        if (priority is int && _priority == 0) {
          _priority = priority.clamp(0, 3);
          filled.add(l.priority);
        }
        final description = result['description'];
        if (description is String &&
            description.trim().isNotEmpty &&
            _notes.text.trim().isEmpty) {
          _notes.text = description.trim();
          filled.add(l.notes);
        }
      });
      if (!mounted) return;
      _showSnack(
        context,
        filled.isEmpty
            ? l.aiNothingFilled
            : l.aiFilledFields(filled.join(l.zh ? '、' : ', ')),
      );
    } catch (error) {
      debugPrint('r9 todo editor: ai parse failed: $error');
      if (mounted) _showSnack(context, l.aiParseFailed);
    } finally {
      if (mounted) setState(() => _aiBusy = false);
    }
  }

  Widget _buildForm(BuildContext context, R9EditorStrings l) {
    final ds = context.r9;
    final tags = ref.watch(r9TagsProvider);
    final tagById = {for (final tag in tags) tag.id: tag};
    final selectedTags = [
      for (final id in _tagIds)
        if (tagById[id] != null) tagById[id]!,
    ];
    final anchor = _due != null && _dueHasTime ? _due : null;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _EditorInput(
            label: l.titleLabel,
            controller: _title,
            hint: l.titleHintTodo,
            style: R9Type.sectionTitle.copyWith(fontSize: 19),
            maxLines: 2,
            autofocus: false,
          ),
          const SizedBox(height: 10),
          _EditorSection(
            title: l.statusSection,
            children: [
              const SizedBox(height: 4),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: R9Segmented<String>(
                  value: _status,
                  onChanged: (value) => setState(() => _status = value),
                  options: [
                    R9SegmentedOption('NEEDS-ACTION', l.statusNeedsAction),
                    R9SegmentedOption('IN-PROCESS', l.statusInProcess),
                    R9SegmentedOption('COMPLETED', l.statusCompleted),
                    R9SegmentedOption('CANCELLED', l.statusCancelled),
                  ],
                ),
              ),
            ],
          ),
          if (_unknownLegacy) _EditorNote(l.legacyRecurrenceLocked),
          _EditorSection(
            title: l.timeSection,
            children: [
              _EditorField(
                label: l.dueDate,
                value: _due == null
                    ? l.noDue
                    : '${l.monthDay(_due!)} ${l.weekday(_due!)}',
                icon: R9Icons.deadline,
                mutedValue: _due == null,
                onTap: _unknownLegacy ? null : _pickDueDate,
              ),
              if (_due != null)
                _EditorField(
                  label: l.dueTime,
                  value: _dueHasTime ? l.clock(_due!) : l.dateOnly,
                  icon: R9Icons.deadline,
                  onTap: _unknownLegacy ? null : _pickDueTime,
                ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: R9Segmented<bool>(
                  value: _dueHasTime,
                  onChanged: _unknownLegacy ? (_) {} : _setDueHasTime,
                  options: [
                    R9SegmentedOption(false, l.dateOnly),
                    R9SegmentedOption(true, l.withTime),
                  ],
                ),
              ),
              if (_due != null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: R9Button(
                    label: l.clear,
                    variant: R9ButtonVariant.ghost,
                    onPressed: _unknownLegacy
                        ? null
                        : () => setState(() {
                            _due = null;
                            _dueHasTime = false;
                          }),
                  ),
                ),
              _EditorField(
                label: l.repeat,
                value: _previewRule == null
                    ? l.repeatNever
                    : l.repeatSummary(_previewRule),
                icon: R9Icons.repeat,
                onTap: _repeatLocked ? _explainLockedRepeat : _pickRepeat,
              ),
              _EditorField(
                label: l.reminders,
                value: _reminders.isEmpty
                    ? l.noReminders
                    : l.reminderCount(_reminders.length),
                icon: R9Icons.reminder,
                mutedValue: _reminders.isEmpty,
                onTap: () => _pickReminders(anchor),
              ),
            ],
          ),
          _EditorSection(
            title: l.organizer,
            children: [
              _EditorField(
                label: l.calendar,
                value:
                    ref.watch(r9CalendarsProvider)[_calendarId]?.name ??
                    l.calendar,
                icon: Icons.folder_outlined,
                onTap: _pickCalendar,
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: R9Segmented<int>(
                  value: _priority,
                  onChanged: (value) => setState(() => _priority = value),
                  options: [
                    R9SegmentedOption(0, l.priorityNone),
                    R9SegmentedOption(
                      1,
                      l.priorityLow,
                      tone: (c) => r9PriorityTone(c, 1),
                    ),
                    R9SegmentedOption(
                      2,
                      l.priorityMedium,
                      tone: (c) => r9PriorityTone(c, 2),
                    ),
                    R9SegmentedOption(
                      3,
                      l.priorityHigh,
                      tone: (c) => r9PriorityTone(c, 3),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Text(
                    l.tags,
                    style: R9Type.fieldValue.copyWith(color: ds.ink2),
                  ),
                  const Spacer(),
                  R9Button(label: l.add, small: true, onPressed: _pickTags),
                ],
              ),
              const SizedBox(height: 8),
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
                        onRemove: () => setState(() => _tagIds.remove(tag.id)),
                      ),
                  ],
                ),
            ],
          ),
          _EditorSection(
            title: l.content,
            children: [
              _EditorInput(
                label: l.notes,
                controller: _notes,
                hint: l.notesHint,
                style: R9Type.body,
                minLines: 2,
                maxLines: 6,
              ),
            ],
          ),
          _EditorSection(
            title: l.attachments,
            action: R9Button(
              label: l.add,
              small: true,
              onPressed: _addAttachment,
            ),
            children: [
              const SizedBox(height: 4),
              _attachmentRows(
                context,
                ref,
                l,
                _attachments,
                onRemove: (draft) => setState(() => _attachments.remove(draft)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            l.metaLine(
              l.dateAndClock(_todo.createdAt),
              l.dateAndClock(_todo.updatedAt),
            ),
            style: R9Type.micro.copyWith(color: ds.faint),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Future<void> _pickDueDate() async {
    // The product's own due picker (month grid + date-only/with-time), not a
    // Material DatePicker followed by a second dialog (SPEC §12.4).
    final now = DateTime.now();
    final value = await showR9DuePicker(
      context,
      initial: R9DueValue(_due, _dueHasTime),
      base: DateTime(now.year, now.month, now.day),
    );
    if (value == null || !mounted) return;
    setState(() {
      final date = value.date;
      if (date == null) {
        _due = null;
        _dueHasTime = false;
        return;
      }
      _due = value.hasTime
          ? DateTime(
              date.year,
              date.month,
              date.day,
              _due?.hour ?? 9,
              _due?.minute ?? 0,
            )
          : DateTime(date.year, date.month, date.day);
      _dueHasTime = value.hasTime;
    });
  }

  Future<void> _pickDueTime() async {
    final now = DateTime.now();
    final initial = _due ?? DateTime(now.year, now.month, now.day, 9);
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (picked == null || !mounted) return;
    setState(() {
      final day = _due ?? now;
      _due = DateTime(day.year, day.month, day.day, picked.hour, picked.minute);
      _dueHasTime = true;
    });
  }

  void _setDueHasTime(bool value) {
    setState(() {
      _dueHasTime = value;
      final due = _due;
      if (due == null) return;
      if (value) {
        _due = DateTime(
          due.year,
          due.month,
          due.day,
          due.hour == 0 && due.minute == 0 ? 9 : due.hour,
          due.minute,
        );
      } else {
        _due = DateTime(due.year, due.month, due.day);
      }
    });
  }

  Future<void> _pickRepeat() async {
    final l = R9EditorStrings.of(context);
    final anchor = _ruleAnchor;
    if (anchor == null) {
      _showSnack(context, l.recurrenceNeedsDate);
      return;
    }
    final result = await showR9RepeatEditor(
      context,
      initial: _repeat,
      anchor: anchor,
      dateOnly: _ruleDateOnly,
      lockUnsupported: false,
    );
    if (result == null || !mounted) return;
    setState(() => _repeat = result.draft);
  }

  void _explainLockedRepeat() {
    final l = R9EditorStrings.of(context);
    _showSnack(
      context,
      _unknownLegacy ? l.legacyRecurrenceLocked : l.unsupportedRepeatRule,
    );
  }

  Future<void> _pickReminders(DateTime? anchor) async {
    final result = await showR9ReminderEditor(
      context,
      initial: _reminders,
      anchor: anchor,
    );
    if (result == null || !mounted) return;
    setState(() => _reminders = result);
  }

  Future<void> _pickCalendar() async {
    final picked = await showR9CalendarPicker(
      context,
      ref,
      selected: _calendarId,
    );
    if (picked == null || !mounted) return;
    setState(() => _calendarId = picked);
  }

  Future<void> _pickTags() async {
    final picked = await showR9TagEditor(context, ref, initial: _tagIds);
    if (picked == null || !mounted) return;
    setState(() => _tagIds = picked);
  }

  Future<void> _addAttachment() async {
    final l = R9EditorStrings.of(context);
    try {
      final draft = await r9PickAttachmentDraft();
      if (draft == null || !mounted) return;
      setState(() => _attachments.add(draft));
    } catch (error) {
      debugPrint('r9 todo editor: file pick failed: $error');
      if (mounted) _showSnack(context, l.filePickFailed);
    }
  }

  Future<void> _save() async {
    if (_saving || _loading) return;
    final l = R9EditorStrings.of(context);
    final title = _title.text.trim();
    if (title.isEmpty) {
      _showSnack(context, l.titleRequired);
      return;
    }
    final start = _todo.startDate;
    if (start != null && _due != null && start.isAfter(_due!)) {
      _showSnack(context, l.startAfterDue);
      return;
    }
    if (!_unknownLegacy && _hasRule && _ruleAnchor == null) {
      _showSnack(context, l.recurrenceNeedsDate);
      return;
    }
    // Guard before the first await: the calendar read is asynchronous, and two
    // quick taps used to both pass the check and create two writes.
    setState(() => _saving = true);
    final stagedFiles = <String?>[];
    final uploaded = <({int id, List<int>? bytes})>[];
    final removedAttachments = <AttachmentResidue?>[];
    try {
      final calendars = await ref.read(calendarsProvider.future);
      if (!mounted) return;
      if (!calendars.any((calendar) => calendar.id == _calendarId)) {
        _showSnack(context, l.noCalendar);
        return;
      }
      final initialCompleted = _todo.status == 'COMPLETED';
      final targetCompleted = _status == 'COMPLETED';
      final completing = targetCompleted != initialCompleted;
      // A recurring completion must name its instance. Resolve that choice
      // before the transaction: a picker inside a write would hold it open.
      String? completionOccurrence;
      if (completing &&
          targetCompleted &&
          r9TodoRecurring(_todo) &&
          _todo.status != 'COMPLETED') {
        final selected = await showR9OccurrencePicker(
          context,
          ref,
          todo: _todo,
        );
        if (selected == null || !mounted) {
          return;
        }
        completionOccurrence = selected.occurrenceId;
      }

      final repeatChanged = !_sameRepeat(_initialRepeat, _repeat);
      final recurrenceSpec = _unknownLegacy
          ? null
          : _buildSpec(l, preserveRule: !repeatChanged);
      if (!_unknownLegacy && _hasRule && recurrenceSpec == null) {
        return;
      }
      final due = _unknownLegacy
          ? null
          : dueValueFor(_due, withTime: _dueHasTime);
      final notes = _notes.text.trim();
      final rawRule = _unknownLegacy
          ? null
          : !repeatChanged || _repeat.isUnsupported
          ? (_todo.recurrenceRule ?? _todo.rrule)
          : (_repeat.isNone ? null : recurrenceSpec?.rule.canonical);
      final newAttachmentBytes = await _resolveNewAttachmentBytes();
      final db = ref.read(databaseProvider);
      // One transaction owns the completion, the row and every association.
      // A failed write leaves the stored record untouched instead of a
      // completed status over an unedited form.
      await RecordScope.run(db, (tx) async {
        if (completing) {
          await ref.read(toggleTodoProvider)(
            id: _todo.id,
            isCompleted: targetCompleted,
            occurrenceId: targetCompleted ? completionOccurrence : null,
          );
        }
        await ref.read(updateTodoProvider)(
          _todo.id,
          TodosCompanion(
            summary: Value(title),
            description: Value(notes.isEmpty ? null : notes),
            calendarId: Value(_calendarId),
            priority: Value(_priority),
            status: targetCompleted ? const Value.absent() : Value(_status),
            dueDate: _unknownLegacy ? const Value.absent() : Value(due),
            dueHasTime: _unknownLegacy
                ? const Value.absent()
                : Value(dueKindFor(due, withTime: _dueHasTime)),
            rrule: _unknownLegacy ? const Value.absent() : Value(rawRule),
            updatedAt: Value(DateTime.now()),
          ),
          recurrenceSpec: recurrenceSpec,
          replaceRecurrence: !_unknownLegacy,
        );
        await _saveTags();
        await _saveReminders();
        await _saveAttachments(
          tx,
          newAttachmentBytes,
          stagedFiles,
          uploaded,
          removedAttachments,
        );
      });
      await ref.read(uploadAttachmentsProvider)(uploaded);
    } catch (error) {
      await ref.read(discardStagedFilesProvider)(stagedFiles);
      debugPrint('r9 todo editor: save failed: $error');
      if (mounted) _showSnack(context, l.saveFailed);
      return;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    // Committed. A failed local cleanup is not a failed save: reporting it as
    // one made the user retry an edit that had already landed.
    final discardResidue = ref.read(discardAttachmentResidueProvider);
    for (final residue in removedAttachments) {
      try {
        await discardResidue(residue);
      } catch (error) {
        debugPrint('r9 todo editor: attachment cleanup failed: $error');
      }
    }
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  Future<void> _saveTags() async {
    final removed = _initialTagIds.difference(_tagIds);
    final added = _tagIds.difference(_initialTagIds);
    for (final tagId in removed) {
      await ref.read(removeTagFromTodoProvider)(todoId: _todo.id, tagId: tagId);
    }
    for (final tagId in added) {
      await ref.read(addTagToTodoProvider)(todoId: _todo.id, tagId: tagId);
    }
  }

  Future<void> _saveReminders() async {
    final initialById = {for (final row in _initialReminders) row.id: row};
    final keptIds = {
      for (final draft in _reminders)
        if (draft.id != null) draft.id!,
    };
    for (final row in _initialReminders) {
      if (!keptIds.contains(row.id)) {
        await ref.read(deleteReminderProvider)(row.id);
      }
    }
    for (final draft in _reminders) {
      final id = draft.id;
      if (id == null) {
        await ref.read(createReminderProvider)(
          parentType: 'todo',
          parentId: _todo.id,
          triggerTime: draft.triggerTime,
        );
        continue;
      }
      final before = initialById[id];
      if (before != null &&
          before.triggerTime.millisecondsSinceEpoch !=
              draft.triggerTime.millisecondsSinceEpoch) {
        await ref.read(updateReminderProvider)(id, draft.triggerTime);
      }
    }
  }

  /// Resolves attachments added in this session before the transaction opens,
  /// so a missing source file fails the save while the form is still intact.
  Future<List<List<int>>> _resolveNewAttachmentBytes() async {
    final stage = ref.read(stageAttachmentProvider);
    final out = <List<int>>[];
    for (final draft in _attachments) {
      if (draft.id != null) continue;
      out.add(
        await stage(
          bytes: draft.bytes,
          sourcePath: draft.sourcePath,
          fileName: draft.fileName,
        ),
      );
    }
    return out;
  }

  Future<void> _saveAttachments(
    RecordScope tx,
    List<List<int>> newBytes,
    List<String?> stagedFiles,
    List<({int id, List<int>? bytes})> uploaded,
    List<AttachmentResidue?> removed,
  ) async {
    final deleteRow = ref.read(deleteAttachmentRowProvider);
    for (final row in _initialAttachments) {
      final kept = _attachments.any((draft) => draft.id == row.id);
      // The row leaves inside the transaction; its file and blob are not
      // database writes, so the caller cleans them up after commit.
      if (!kept) removed.add(await deleteRow(tx, row.id));
    }
    var index = 0;
    for (final draft in _attachments) {
      if (draft.id != null) continue;
      final data = newBytes[index++];
      final stage = await ref.read(insertAttachmentRowProvider)(
        tx,
        parentType: 'todo',
        parentId: _todo.id,
        fileName: draft.fileName,
        mimeType: draft.mimeType,
        data: data,
        onFileWritten: stagedFiles.add,
      );
      uploaded.add((id: stage.id, bytes: data));
    }
  }
}
