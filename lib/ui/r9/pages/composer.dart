import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/providers/events_provider.dart';
import '../../../domain/providers/todos_provider.dart';
import '../../../l10n/r9_strings.dart';
import '../data.dart';
import '../format.dart';
import '../primitives.dart';
import '../state.dart';
import '../tokens.dart';

class R9ComposerOverlay extends ConsumerStatefulWidget {
  const R9ComposerOverlay({
    super.key,
    required this.request,
    required this.onClose,
  });

  final R9ComposerRequest request;
  final VoidCallback onClose;

  @override
  ConsumerState<R9ComposerOverlay> createState() => _R9ComposerOverlayState();
}

class _R9ComposerOverlayState extends ConsumerState<R9ComposerOverlay> {
  late final TextEditingController _title;
  late final TextEditingController _notes;
  late bool _isEvent;
  late DateTime _day;
  late DateTime _start;
  late int _duration;
  late bool _hasTime;
  late bool _allDay;
  late int _priority;
  int? _calendarId;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final request = widget.request;
    _isEvent = request.isEvent;
    final now = DateTime.now();
    final roundedMinute = now.minute < 30 ? 30 : 0;
    final roundedHour = now.minute < 30 ? now.hour : now.hour + 1;
    _day = r9Day(request.date ?? now);
    _start =
        request.start ??
        DateTime(
          _day.year,
          _day.month,
          _day.day,
          roundedHour.clamp(0, 23),
          roundedMinute,
        );
    _duration = request.start != null && request.end != null
        ? request.end!.difference(request.start!).inMinutes.clamp(15, 480)
        : 60;
    _hasTime = request.start != null;
    _allDay = request.allDay;
    _priority = request.priority;
    _title = TextEditingController(text: request.summary ?? '');
    _notes = TextEditingController(text: request.notes ?? '');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final calendars = ref.read(r9CalendarsProvider);
      final selected = _calendarId;
      if (selected == null && calendars.isNotEmpty) {
        var preferred = calendars.values.first;
        for (final calendar in calendars.values) {
          if (calendar.isDefault) {
            preferred = calendar;
            break;
          }
        }
        setState(() => _calendarId = preferred.id);
      }
    });
  }

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  DateTime get _end => _start.add(Duration(minutes: _duration));

  Future<void> _submit() async {
    final summary = _title.text.trim();
    if (summary.isEmpty || _submitting) return;
    setState(() => _submitting = true);
    try {
      if (_isEvent) {
        final calendarId = _calendarId;
        if (calendarId == null) return;
        await ref.read(createEventProvider)(
          calendarId: calendarId,
          summary: summary,
          startDt: _allDay ? _day : _start,
          endDt: _allDay
              ? _day.add(const Duration(hours: 23, minutes: 59))
              : _end,
          isAllDay: _allDay,
          description: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
        );
      } else {
        final calendarId = _calendarId;
        if (calendarId == null) return;
        await ref.read(createTodoProvider)(
          calendarId: calendarId,
          summary: summary,
          priority: _priority,
          status: 'NEEDS-ACTION',
          dueDate: _hasTime ? _start : _day,
          dueHasTime: _hasTime,
          description: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
        );
      }
      if (mounted) {
        widget.onClose();
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(r9s.added(summary))));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    final desktop = context.r9Desktop;
    final calendars = ref.watch(r9CalendarsProvider);
    final selectedCalendar = _calendarId == null
        ? null
        : calendars[_calendarId];

    final card = Container(
      constraints: BoxConstraints(
        maxWidth: desktop ? 680 : double.infinity,
        maxHeight: MediaQuery.sizeOf(context).height * 0.9,
      ),
      padding: EdgeInsets.fromLTRB(20, 14, 20, 16),
      decoration: BoxDecoration(
        color: ds.surface,
        borderRadius: desktop
            ? BorderRadius.circular(R9Size.r6)
            : const BorderRadius.vertical(top: Radius.circular(R9Size.r7)),
        border: Border.all(color: ds.line),
        boxShadow: R9Shadows.two(context),
      ),
      child: Shortcuts(
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.escape): DismissIntent(),
          SingleActivator(LogicalKeyboardKey.enter, control: true):
              _SubmitIntent(),
          SingleActivator(LogicalKeyboardKey.enter, meta: true):
              _SubmitIntent(),
        },
        child: Actions(
          actions: {
            DismissIntent: CallbackAction<DismissIntent>(
              onInvoke: (_) {
                widget.onClose();
                return null;
              },
            ),
            _SubmitIntent: CallbackAction<_SubmitIntent>(
              onInvoke: (_) {
                _submit();
                return null;
              },
            ),
          },
          child: Focus(
            autofocus: true,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      R9Segmented<bool>(
                        value: _isEvent,
                        onChanged: (value) => setState(() => _isEvent = value),
                        options: [
                          R9SegmentedOption(false, r9s.todo),
                          R9SegmentedOption(true, r9s.event),
                        ],
                      ),
                      const Spacer(),
                      R9IconButton(
                        icon: Icons.close,
                        iconSize: 16,
                        onPressed: widget.onClose,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _title,
                    autofocus: true,
                    maxLines: 2,
                    minLines: 1,
                    style: R9Type.sectionTitle.copyWith(
                      fontSize: 20,
                      color: ds.ink,
                    ),
                    decoration: InputDecoration.collapsed(
                      hintText: _isEvent ? r9s.eventTitle : r9s.todoTitle,
                      hintStyle: R9Type.sectionTitle.copyWith(
                        fontSize: 20,
                        color: ds.faint,
                      ),
                      border: InputBorder.none,
                    ),
                    onSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      PopupMenuButton<int>(
                        tooltip: r9s.chooseCalendar,
                        onSelected: (id) => setState(() => _calendarId = id),
                        itemBuilder: (context) => [
                          for (final calendar in calendars.values)
                            PopupMenuItem(
                              value: calendar.id,
                              height: 40,
                              child: Row(
                                children: [
                                  R9Dot(
                                    color: r9CalendarColor(
                                      calendars,
                                      calendar.id,
                                      context,
                                    ),
                                    size: 7,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(calendar.name),
                                ],
                              ),
                            ),
                        ],
                        child: R9Chip(
                          label: selectedCalendar?.name ?? r9s.calendar,
                          leading: R9Dot(
                            color: r9CalendarColor(
                              calendars,
                              _calendarId,
                              context,
                            ),
                            size: 6,
                          ),
                        ),
                      ),
                      R9Chip(
                        label: '${r9Md(_day)} ${r9WeekdayShort(_day)}',
                        icon: Icons.calendar_today_outlined,
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _day,
                            firstDate: DateTime(2000),
                            lastDate: DateTime(2100),
                            locale: Localizations.localeOf(context),
                          );
                          if (picked != null) {
                            setState(() {
                              _day = r9Day(picked);
                              _start = DateTime(
                                _day.year,
                                _day.month,
                                _day.day,
                                _start.hour,
                                _start.minute,
                              );
                            });
                          }
                        },
                      ),
                      if (_isEvent)
                        R9Chip(
                          label: _allDay ? r9s.allDay : r9Clock(_start),
                          icon: Icons.schedule,
                          selected: !_allDay,
                          onTap: _allDay
                              ? null
                              : () async {
                                  final picked = await showTimePicker(
                                    context: context,
                                    initialTime: TimeOfDay.fromDateTime(_start),
                                  );
                                  if (picked != null) {
                                    setState(() {
                                      _start = DateTime(
                                        _day.year,
                                        _day.month,
                                        _day.day,
                                        picked.hour,
                                        picked.minute,
                                      );
                                    });
                                  }
                                },
                        )
                      else
                        R9Chip(
                          label: _hasTime ? r9Clock(_start) : r9s.noTime,
                          icon: Icons.schedule,
                          selected: _hasTime,
                          onTap: () async {
                            if (!_hasTime) {
                              setState(() => _hasTime = true);
                              return;
                            }
                            final picked = await showTimePicker(
                              context: context,
                              initialTime: TimeOfDay.fromDateTime(_start),
                            );
                            if (picked != null) {
                              setState(() {
                                _start = DateTime(
                                  _day.year,
                                  _day.month,
                                  _day.day,
                                  picked.hour,
                                  picked.minute,
                                );
                              });
                            }
                          },
                        ),
                      if (_isEvent)
                        R9Chip(
                          label: _allDay
                              ? r9s.allDay
                              : r9s.minutes(_duration),
                          icon: Icons.timelapse,
                          selected: _allDay,
                          onTap: () => setState(() => _allDay = !_allDay),
                        ),
                      if (!_isEvent)
                        PopupMenuButton<int>(
                          tooltip: r9s.priority,
                          onSelected: (value) =>
                              setState(() => _priority = value),
                          itemBuilder: (context) => [
                            PopupMenuItem(
                              value: 0,
                              height: 40,
                              child: Text(r9s.noPriority),
                            ),
                            PopupMenuItem(
                              value: 1,
                              height: 40,
                              child: Text(r9s.low),
                            ),
                            PopupMenuItem(
                              value: 2,
                              height: 40,
                              child: Text(r9s.medium),
                            ),
                            PopupMenuItem(
                              value: 3,
                              height: 40,
                              child: Text(r9s.high),
                            ),
                          ],
                          child: R9Chip(
                            label: _priority == 0
                                ? r9s.priority
                                : r9PriorityLabel(_priority),
                            icon: Icons.flag_outlined,
                            selected: _priority > 0,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _notes,
                    maxLines: 4,
                    minLines: 1,
                    style: R9Type.body.copyWith(color: ds.ink2),
                    decoration: InputDecoration.collapsed(
                      hintText: r9s.notes,
                      hintStyle: R9Type.body.copyWith(color: ds.faint),
                      border: InputBorder.none,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Text(
                        r9s.submitHint,
                        style: R9Type.micro.copyWith(color: ds.faint),
                      ),
                      const Spacer(),
                      R9Button(
                        label: r9s.cancel,
                        variant: R9ButtonVariant.ghost,
                        onPressed: widget.onClose,
                      ),
                      const SizedBox(width: 8),
                      R9Button(
                        label: _submitting ? r9s.adding : r9s.add,
                        variant: R9ButtonVariant.primary,
                        onPressed: _submitting ? null : _submit,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            onTap: widget.onClose,
            child: Container(color: ds.scrim),
          ),
        ),
        Align(
          alignment: desktop ? Alignment.center : Alignment.bottomCenter,
          child: Padding(
            padding: EdgeInsets.only(
              left: desktop ? 24 : 0,
              right: desktop ? 24 : 0,
              bottom: MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: card,
          ),
        ),
      ],
    );
  }
}

class _SubmitIntent extends Intent {
  const _SubmitIntent();
}
