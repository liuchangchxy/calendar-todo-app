part of '../editors.dart';

class _EventEditorSheet extends ConsumerStatefulWidget {
  const _EventEditorSheet({required this.event, this.occurrenceStart});

  final CalendaEventAdapter event;
  final DateTime? occurrenceStart;

  @override
  ConsumerState<_EventEditorSheet> createState() => _EventEditorSheetState();
}

class _EventEditorSheetState extends ConsumerState<_EventEditorSheet> {
  late final TextEditingController _title;
  late final TextEditingController _notes;
  late final TextEditingController _location;
  late int _calendarId;
  late DateTime _start;
  late DateTime _end;
  late bool _allDay;
  late R9RepeatDraft _repeat;
  late final R9RepeatDraft _initialRepeat;
  late bool _repeatUnsupported;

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

  CalendaEventAdapter get _event => widget.event;

  @override
  void initState() {
    super.initState();
    final event = widget.event;
    _title = TextEditingController(text: event.title);
    _notes = TextEditingController(text: event.description ?? '');
    _location = TextEditingController(text: event.location ?? '');
    _calendarId = event.calendarId;
    _start = event.seriesStart;
    _end = event.seriesEnd;
    _allDay = event.isAllDay;
    _repeat = R9RepeatDraft.fromRule(
      event.rrule,
      fallbackStart: event.seriesStart,
    );
    _initialRepeat = _repeat;
    _repeatUnsupported = _repeat.isUnsupported;
    _loadAssociations();
  }

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    _location.dispose();
    super.dispose();
  }

  Future<void> _loadAssociations() async {
    try {
      final tags = await ref.read(eventTagsProvider(_event.drifId).future);
      final reminders = await ref.read(
        eventRemindersProvider(_event.drifId).future,
      );
      final attachments = await ref.read(
        eventAttachmentsProvider(_event.drifId).future,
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
      debugPrint('r9 event editor: association load failed: $error');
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

  DateTime get _inclusiveEnd {
    if (!_allDay || !_end.isAfter(_start)) return _start;
    final lastMoment = _end.subtract(const Duration(minutes: 1));
    return DateTime(lastMoment.year, lastMoment.month, lastMoment.day);
  }

  DateTime get _displayStart => _allDay ? _start : _start;
  DateTime get _displayEnd => _allDay ? _inclusiveEnd : _end;

  String get _previewRule {
    if (_repeatUnsupported) return _event.rrule ?? '';
    final raw = _repeat.toRrule(
      valueType: _allDay
          ? RecurrenceValueType.date
          : RecurrenceValueType.dateTime,
      anchor: _start,
    );
    return raw ?? '';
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
        title: l.editorEventTitle,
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
    if (_title.text.trim() != _event.title.trim()) return true;
    if (_notes.text.trim() != (_event.description ?? '').trim()) return true;
    if (_location.text.trim() != (_event.location ?? '').trim()) return true;
    if (_calendarId != _event.calendarId) return true;
    if (_allDay != _event.isAllDay) return true;
    if (_start.millisecondsSinceEpoch !=
        _event.seriesStart.millisecondsSinceEpoch) {
      return true;
    }
    if (_end.millisecondsSinceEpoch !=
        _event.seriesEnd.millisecondsSinceEpoch) {
      return true;
    }
    if (!_repeatUnsupported && !_sameRepeat(_initialRepeat, _repeat)) {
      return true;
    }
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
        type: 'event',
      );
      if (!mounted) return;
      final filled = <String>[];
      final startUntouched =
          _start.millisecondsSinceEpoch ==
          _event.seriesStart.millisecondsSinceEpoch;
      final endUntouched =
          _end.millisecondsSinceEpoch ==
          _event.seriesEnd.millisecondsSinceEpoch;
      final rawStart = result['start'];
      final rawEnd = result['end'];
      setState(() {
        if (rawStart is String && startUntouched) {
          final parsed = DateTime.tryParse(rawStart);
          if (parsed != null) {
            _start = parsed;
            filled.add(l.start);
          }
        }
        if (rawEnd is String && endUntouched) {
          final parsed = DateTime.tryParse(rawEnd);
          if (parsed != null) {
            _end = parsed;
            filled.add(l.end);
          }
        }
        if (result['is_all_day'] == true && !_allDay) {
          _setAllDay(true);
          filled.add(l.allDay);
        }
        final description = result['description'];
        if (description is String &&
            description.trim().isNotEmpty &&
            _notes.text.trim().isEmpty) {
          _notes.text = description.trim();
          filled.add(l.notes);
        }
        final location = result['location'];
        if (location is String &&
            location.trim().isNotEmpty &&
            _location.text.trim().isEmpty) {
          _location.text = location.trim();
          filled.add(l.location);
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
      debugPrint('r9 event editor: ai parse failed: $error');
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
    final anchor = _allDay ? null : _start;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _EditorInput(
            label: l.titleLabel,
            controller: _title,
            hint: l.titleHintEvent,
            style: R9Type.sectionTitle.copyWith(fontSize: 19),
            maxLines: 2,
            autofocus: false,
          ),
          _EditorSection(
            title: l.timeSection,
            children: [
              Container(
                constraints: const BoxConstraints(minHeight: 48),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: ds.lineSoft)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.wb_sunny_outlined, size: 14, color: ds.muted),
                    const SizedBox(width: 7),
                    Text(
                      l.allDay,
                      style: R9Type.fieldLabel.copyWith(color: ds.muted),
                    ),
                    const Spacer(),
                    R9Switch(value: _allDay, onChanged: _setAllDay),
                  ],
                ),
              ),
              _EditorField(
                label: l.startDate,
                value:
                    '${l.monthDay(_displayStart)} ${l.weekday(_displayStart)}',
                icon: R9Icons.event,
                onTap: _pickTimeRange,
              ),
              _EditorField(
                label: l.endDate,
                value: '${l.monthDay(_displayEnd)} ${l.weekday(_displayEnd)}',
                icon: R9Icons.event,
                onTap: _pickTimeRange,
              ),
              if (!_allDay) ...[
                _EditorField(
                  label: l.startTime,
                  value: l.clock(_start),
                  icon: R9Icons.event,
                  onTap: _pickTimeRange,
                ),
                _EditorField(
                  label: l.endTime,
                  value: l.clock(_end),
                  icon: R9Icons.event,
                  onTap: _pickTimeRange,
                ),
              ],
              const SizedBox(height: 4),
              Text(
                l.timeRange(_start, _end, allDay: _allDay),
                style: R9Type.meta.copyWith(color: ds.muted),
              ),
              const SizedBox(height: 8),
              _EditorField(
                label: l.repeat,
                value: _repeatUnsupported
                    ? l.repeats
                    : l.repeatSummary(
                        _previewRule.isEmpty ? null : _previewRule,
                      ),
                icon: R9Icons.repeat,
                onTap: _repeatUnsupported ? null : _pickRepeat,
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
              _EditorInput(
                label: l.location,
                controller: _location,
                hint: l.noLocation,
                style: R9Type.body,
                maxLines: 2,
              ),
              const SizedBox(height: 6),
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
          if (widget.occurrenceStart != null)
            _EditorNote(l.eventOccurrenceNote)
          else if ((_event.rrule ?? '').isNotEmpty)
            _EditorNote(l.eventSeriesNote),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  /// One picker for the whole time range: date, start/end clock, all-day and
  /// the end day. SPEC §12.4 rules out a DatePicker followed by a TimePicker.
  Future<void> _pickTimeRange() async {
    final value = await showR9EventTimePicker(
      context,
      start: _start,
      end: _end,
      allDay: _allDay,
      base: DateTime.now(),
    );
    if (value == null || !mounted) return;
    setState(() {
      _allDay = value.allDay;
      _start = value.start;
      _end = value.end;
    });
  }

  void _setAllDay(bool value) {
    if (value == _allDay) return;
    setState(() {
      _allDay = value;
      if (value) {
        final startDay = DateTime(_start.year, _start.month, _start.day);
        final endDay = DateTime(_end.year, _end.month, _end.day);
        _start = startDay;
        _end = endDay.isAfter(startDay)
            ? endDay
            : startDay.add(const Duration(days: 1));
      } else {
        _start = DateTime(_start.year, _start.month, _start.day, 9);
        _end = _start.add(const Duration(hours: 1));
      }
    });
  }

  Future<void> _pickRepeat() async {
    final result = await showR9RepeatEditor(
      context,
      initial: _repeat,
      anchor: _start,
      dateOnly: _allDay,
      lockUnsupported: false,
    );
    if (result == null || !mounted) return;
    setState(() => _repeat = result.draft);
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
      debugPrint('r9 event editor: file pick failed: $error');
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
    final normalizedStart = _allDay
        ? DateTime(_start.year, _start.month, _start.day)
        : _start;
    var normalizedEnd = _allDay
        ? DateTime(_end.year, _end.month, _end.day)
        : _end;
    if (!normalizedEnd.isAfter(normalizedStart)) {
      normalizedEnd = _allDay
          ? normalizedStart.add(const Duration(days: 1))
          : normalizedStart.add(const Duration(hours: 1));
    }
    // Take the guard before the first await: two quick taps must not both get
    // past the check while the calendar list is still loading and write twice.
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
      final repeatChanged = !_sameRepeat(_initialRepeat, _repeat);
      // An untouched rule is written back verbatim; rebuilding it would
      // rewrite a specific UNTIL and drop parts the editor never expressed.
      final rawRule = _repeatUnsupported || !repeatChanged
          ? _event.rrule
          : _repeat.toRrule(
              valueType: _allDay
                  ? RecurrenceValueType.date
                  : RecurrenceValueType.dateTime,
              anchor: normalizedStart,
            );
      final notes = _notes.text.trim();
      final location = _location.text.trim();
      final newAttachmentBytes = await _resolveNewAttachmentBytes();
      final db = ref.read(databaseProvider);
      // One transaction owns the series row and every association, so a
      // failed write cannot leave tags or reminders attached to an edit that
      // never landed.
      await RecordScope.run(db, (tx) async {
        await ref.read(updateEventProvider)(
          _event.drifId,
          EventsCompanion(
            summary: Value(title),
            description: Value(notes.isEmpty ? null : notes),
            location: Value(location.isEmpty ? null : location),
            calendarId: Value(_calendarId),
            startDt: Value(normalizedStart),
            endDt: Value(normalizedEnd),
            isAllDay: Value(_allDay),
            rrule: Value(rawRule),
            updatedAt: Value(DateTime.now()),
          ),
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
      debugPrint('r9 event editor: save failed: $error');
      if (mounted) _showSnack(context, l.saveFailed);
      return;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    // The row is committed. Cleanup of the attachments that left the form is
    // local bookkeeping: a failed file/ blob deletion must not be reported as
    // "not saved" and make the user retry (and duplicate) a saved edit.
    final discardResidue = ref.read(discardAttachmentResidueProvider);
    for (final residue in removedAttachments) {
      try {
        await discardResidue(residue);
      } catch (error) {
        debugPrint('r9 event editor: attachment cleanup failed: $error');
      }
    }
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  Future<void> _saveTags() async {
    final removed = _initialTagIds.difference(_tagIds);
    final added = _tagIds.difference(_initialTagIds);
    for (final tagId in removed) {
      await ref.read(removeTagFromEventProvider)(
        eventId: _event.drifId,
        tagId: tagId,
      );
    }
    for (final tagId in added) {
      await ref.read(addTagToEventProvider)(
        eventId: _event.drifId,
        tagId: tagId,
      );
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
          parentType: 'event',
          parentId: _event.drifId,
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

  /// Resolves attachments added in this session before the transaction opens.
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
      if (!kept) removed.add(await deleteRow(tx, row.id));
    }
    var index = 0;
    for (final draft in _attachments) {
      if (draft.id != null) continue;
      final data = newBytes[index++];
      final stage = await ref.read(insertAttachmentRowProvider)(
        tx,
        parentType: 'event',
        parentId: _event.drifId,
        fileName: draft.fileName,
        mimeType: draft.mimeType,
        data: data,
        onFileWritten: stagedFiles.add,
      );
      uploaded.add((id: stage.id, bytes: data));
    }
  }
}
