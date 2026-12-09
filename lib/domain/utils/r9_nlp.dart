/// Natural-language hints for the R9 composer.
///
/// Ported from the frozen prototype's `parseNLP` (composer.js). The contract is
/// deliberately narrow: this never writes anything. It turns a title such as
/// 「明天下午三点交周报」 into a *suggestion* the composer offers as a chip, and
/// the user decides whether to apply it.
///
/// Two rules from the prototype are load-bearing and must survive a port:
///  * every phrase resolves against one explicit [base] day, never the system
///    clock read in the middle of a parse;
///  * an impossible date or clock ("2 月 31 日", "25:00") is reported as an
///    error and never clamped or wrapped into a real value.
library;

/// One parse result. [date] and [hour]/[minute] are null when the text did not
/// name them; [dateError]/[timeError] carry the reason a phrase was rejected.
class R9NlpResult {
  const R9NlpResult({
    this.date,
    this.hour,
    this.minute,
    this.remindMinutesList = const [],
    this.reminderErrors = const [],
    this.dateError,
    this.timeError,
  });

  final DateTime? date;
  final int? hour;
  final int? minute;

  /// Every lead time the sentence names, in the order it names them and with
  /// duplicates collapsed. One sentence may ask for several reminders
  /// (§11.1 / §18.2): 「提前一天和提前一小时提醒我」 is two rules, not one.
  final List<int> remindMinutesList;

  /// Lead phrases that were recognised but cannot be used (zero, negative or
  /// absurd). They are surfaced to the user instead of being dropped quietly.
  final List<String> reminderErrors;

  /// The first lead, kept for callers that only ever offered one reminder.
  int? get remindMinutes =>
      remindMinutesList.isEmpty ? null : remindMinutesList.first;

  final String? dateError;
  final String? timeError;

  bool get hasDate => date != null;
  bool get hasTime => hour != null;
  bool get isUsable =>
      (hasDate || hasTime) && dateError == null && timeError == null;
}

bool _isRealDate(int year, int month, int day) {
  if (month < 1 || month > 12 || day < 1) return false;
  final probe = DateTime(year, month, day);
  return probe.year == year && probe.month == month && probe.day == day;
}

DateTime _addDays(DateTime day, int days) =>
    DateTime(day.year, day.month, day.day + days);

int _mondayIndex(DateTime day) => (day.weekday + 6) % 7;

// ── Sentence patterns shared with the AI proposal engine ────────────────────
//
// These are *language-parsing* patterns, not user-facing copy: they recognise
// Chinese phrasing in whatever the user typed. They live beside `parseR9Nlp`
// so the two readers of the same sentence stay in one file.

/// Words that make a sentence read as an event rather than a to-do.
final RegExp r9EventPhrase = RegExp(r'日程|会议|评审|约|活动|聚会|班|会');

/// A leading object-type prefix ("创建待办：…") that is not part of the title.
final RegExp r9TypePrefixPhrase = RegExp(
  r'^(创建|新建|安排|添加)?\s*(待办|日程|任务)\s*[:：]?\s*',
);

/// A date phrase that is not part of the title.
final RegExp r9DatePhrase = RegExp(
  r'(今天|明天|后天|大后天|周末|下周[一二三四五六日天]?|周[一二三四五六日天]|\d+月\d+[日号]|\d+[日号])',
);

/// A clock phrase that is not part of the title.
final RegExp r9ClockPhrase = RegExp(
  r'(上午|下午|晚上|中午|早上|傍晚)?\s*[\d一二两三四五六七八九十]+\s*(?:[:：点时]\s*(?:半|[\d一二两三四五六七八九十]*)?|点)',
);

/// Everything from a reminder clause onward is a hint, not a title.
final RegExp r9ReminderTailPhrase = RegExp(r'提醒我?.*$');

/// The words that make a lead phrase a reminder instruction. Parsing lives in
/// this file (see the allowlist reason in the raw-text guard).
final RegExp r9ReminderCuePhrase = RegExp(
  r'提醒|\bremind\b',
  caseSensitive: false,
);

/// Sentence punctuation becomes whitespace in a title.
final RegExp r9PunctuationPhrase = RegExp(r'[，,。；;]');

/// A leading preposition/verb ("给/为/帮 …").
final RegExp r9LeadPreposition = RegExp(r'^(给|为|帮)\s*');

/// A trailing hint word ("提前/记得/到时").
final RegExp r9TailNoise = RegExp(r'(提前|记得|到时)\s*$');

/// A place phrase ("在会议室 A" / "医院").
final RegExp r9LocationPhrase = RegExp(
  r'(?:在\s*)?((?:会议室|办公室|医院|家)(?:\s?[A-Za-z0-9]+)?)',
);

/// English date phrase ("today", "tomorrow", "next Monday", "Dec 10").
final RegExp r9DatePhraseEn = RegExp(
  r'\b(day after tomorrow|tomorrow|today|next\s+(?:mon|tue|wed|thu|fri|sat|sun)[a-z]*|'
  r'(?:jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)[a-z]*\.?\s+\d{1,2}(?:st|nd|rd|th)?)\b',
  caseSensitive: false,
);

/// English clock phrase ("at 3pm", "15:30", "9 am").
final RegExp r9ClockPhraseEn = RegExp(
  r'\b(?:at\s+)?\d{1,2}(?::\d{2})?\s*(?:am|pm)\b|\b(?:at\s+)?\d{1,2}:\d{2}\b',
  caseSensitive: false,
);

/// English reminder clause ("remind me 15 minutes before").
final RegExp r9ReminderPhraseEn = RegExp(
  r'\b(?:and\s+)?remind(?:\s+me)?\b.*$',
  caseSensitive: false,
);

const _weekdayNames = <String, int>{
  '一': 1,
  '二': 2,
  '三': 3,
  '四': 4,
  '五': 5,
  '六': 6,
  '日': 7,
  '天': 7,
};

const _cnDigits = <String, int>{
  '一': 1,
  '二': 2,
  '两': 2,
  '三': 3,
  '四': 4,
  '五': 5,
  '六': 6,
  '七': 7,
  '八': 8,
  '九': 9,
  '十': 10,
};

int _cnNumber(String raw) {
  if (RegExp(r'^\d+$').hasMatch(raw)) return int.parse(raw);
  if (raw.length == 1) return _cnDigits[raw] ?? 0;
  if (raw.length == 2 && raw[0] == '十') return 10 + (_cnDigits[raw[1]] ?? 0);
  if (raw.length == 2 && raw[1] == '十') return (_cnDigits[raw[0]] ?? 0) * 10;
  if (raw.length == 3 && raw[1] == '十') {
    return (_cnDigits[raw[0]] ?? 0) * 10 + (_cnDigits[raw[2]] ?? 0);
  }
  return 0;
}

/// The largest accepted lead time. A year is already far beyond any useful
/// reminder; anything above it is a typo and is reported, not clamped.
const int r9MaxReminderLeadMinutes = 366 * 24 * 60;

/// One recognised duration phrase. [minutes] is null when the phrase was
/// recognised but unusable; [error] carries the phrase to show the user.
class _R9LeadToken {
  const _R9LeadToken({
    required this.start,
    required this.end,
    required this.minutes,
    this.error,
  });

  final int start;
  final int end;
  final int? minutes;
  final String? error;
}

int? _leadUnitMinutes(String unit) => switch (unit) {
  '天' || '日' || 'day' || 'days' => 1440,
  '小时' || '钟头' || 'hour' || 'hours' || 'hr' || 'hrs' => 60,
  _ => 1,
};

int _englishAmount(String raw) => switch (raw.toLowerCase()) {
  'a' || 'an' || 'one' => 1,
  _ => int.parse(raw),
};

/// Scans every duration phrase that reads as a reminder lead.
///
/// A duration is a lead when it carries an explicit marker (提前 / …前 /
/// before / prior), when it follows 「提醒」/「remind」, or when it is joined to
/// an accepted lead by a connector (和/、/and/…). Plain durations elsewhere
/// ("write the paper for 2 hours") stay in the title.
List<_R9LeadToken> _scanReminderLeads(
  String source, {
  bool allowBareSuffix = false,
}) {
  final tokens = <_R9LeadToken>[];
  final lowered = source.toLowerCase();

  final chinese = RegExp(
    r'(提前\s*)?(\d{1,4}|[一二两三四五六七八九十百]{1,4})\s*'
    r'(分钟|分|小时|钟头|天|日)\s*(之前|以前|前)?',
  );
  for (final match in chinese.allMatches(source)) {
    final prefix = source.substring(0, match.start);
    // 「N 天前」 is a lead in a reminder sentence, but a past date elsewhere
    // ("整理 3 天前的报告"). Only the reminder context may claim it.
    final explicit =
        match.group(1) != null || (match.group(4) != null && allowBareSuffix);
    final afterRemind = prefix.contains('提醒');
    final connector = RegExp(r'(和|与|以及|及|、|,|，)\s*$').hasMatch(prefix);
    final chained = connector && tokens.isNotEmpty;
    if (!explicit && !afterRemind && !chained) continue;
    final amount = _cnNumber(match.group(2)!);
    final minutes = amount * _leadUnitMinutes(match.group(3)!)!;
    tokens.add(
      amount <= 0 || minutes > r9MaxReminderLeadMinutes
          ? _R9LeadToken(
              start: match.start,
              end: match.end,
              minutes: null,
              error: match.group(0)!.trim(),
            )
          : _R9LeadToken(start: match.start, end: match.end, minutes: minutes),
    );
  }

  final english = RegExp(
    r'\b(\d{1,4}|a|an|one)\s*(minutes?|mins?|hours?|hrs?|days?)\b\s*(before|prior)?',
    caseSensitive: false,
  );
  for (final match in english.allMatches(source)) {
    final prefix = lowered.substring(0, match.start);
    final explicit = match.group(3) != null;
    final afterRemind = RegExp(r'remind(?:\s+me)?\b').hasMatch(prefix);
    final connector = RegExp(r'(and|,|&)\s*$').hasMatch(prefix);
    final chained = connector && tokens.isNotEmpty;
    if (!explicit && !afterRemind && !chained) continue;
    final amount = _englishAmount(match.group(1)!);
    final minutes = amount * _leadUnitMinutes(match.group(2)!.toLowerCase())!;
    tokens.add(
      amount <= 0 || minutes > r9MaxReminderLeadMinutes
          ? _R9LeadToken(
              start: match.start,
              end: match.end,
              minutes: null,
              error: match.group(0)!.trim(),
            )
          : _R9LeadToken(start: match.start, end: match.end, minutes: minutes),
    );
  }

  tokens.sort((a, b) => a.start.compareTo(b.start));
  return tokens;
}

/// Removes the reminder lead phrases from a title while leaving unrelated
/// durations alone. Runs after the reminder tail has been cut, so it works on
/// the explicit 「提前…和提前…」 / 「…前」 / 「… before」 forms.
String stripR9ReminderLeads(String text, {bool allowBareSuffix = false}) {
  final tokens = _scanReminderLeads(text, allowBareSuffix: allowBareSuffix);
  if (tokens.isEmpty) return text;
  var out = text;
  for (final token in tokens.reversed) {
    // A chained phrase's connector belongs to the lead, not to the title.
    var start = token.start;
    final before = out.substring(0, start);
    final connector = RegExp(r'(和|与|以及|及|、|,|，|and|&)\s*$').firstMatch(before);
    if (connector != null) start = connector.start;
    out = out.replaceRange(start, token.end, ' ');
  }
  return out.replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// Parses [text] against [base]. [forEvent] only affects which kind of object
/// the suggestion is for; the fields are the same.
R9NlpResult? parseR9Nlp(
  String text, {
  required DateTime base,
  bool forEvent = false,
}) {
  final source = text.trim();
  if (source.isEmpty) return null;

  DateTime? date;
  String? dateError;
  int? hour;
  int? minute;
  String? timeError;

  // Relative days.
  const relative = <(String, int)>[
    ('大后天', 3),
    ('后天', 2),
    ('明天', 1),
    ('明日', 1),
    ('今天', 0),
    ('今日', 0),
  ];
  for (final (word, offset) in relative) {
    if (source.contains(word)) {
      date = _addDays(base, offset);
      break;
    }
  }

  // Explicit year-month-day.
  if (date == null) {
    final match = RegExp(
      r'(\d{1,4})\s*年\s*(\d{1,2})\s*月\s*(\d{1,2})\s*[日号]?',
    ).firstMatch(source);
    if (match != null) {
      final year = int.parse(match.group(1)!);
      final month = int.parse(match.group(2)!);
      final day = int.parse(match.group(3)!);
      if (_isRealDate(year, month, day)) {
        date = DateTime(year, month, day);
      } else {
        dateError = match.group(0)!.trim();
      }
    }
  }

  // Month-day without a year: roll forward to next year when already passed.
  if (date == null && dateError == null) {
    final match = RegExp(
      r'(\d{1,2})\s*月\s*(\d{1,2})\s*[日号]',
    ).firstMatch(source);
    if (match != null) {
      final month = int.parse(match.group(1)!);
      final day = int.parse(match.group(2)!);
      final candidate = DateTime(base.year, month, day);
      if (!_isRealDate(base.year, month, day)) {
        dateError = match.group(0)!.trim();
      } else if (candidate.isBefore(
        DateTime(base.year, base.month, base.day),
      )) {
        if (_isRealDate(base.year + 1, month, day)) {
          date = DateTime(base.year + 1, month, day);
        } else {
          dateError = match.group(0)!.trim();
        }
      } else {
        date = candidate;
      }
    }
  }

  // Bare day-of-month: this month if still ahead, else the next real month.
  if (date == null && dateError == null) {
    final match = RegExp(r'(\d{1,2})\s*[日号]').firstMatch(source);
    if (match != null) {
      final day = int.parse(match.group(1)!);
      final thisMonth = DateTime(base.year, base.month, day);
      if (!_isRealDate(base.year, base.month, day)) {
        dateError = match.group(0)!.trim();
      } else if (thisMonth.isBefore(
        DateTime(base.year, base.month, base.day),
      )) {
        for (var step = 1; step <= 12; step++) {
          final probe = DateTime(base.year, base.month + step, day);
          if (_isRealDate(probe.year, probe.month, day)) {
            date = DateTime(probe.year, probe.month, day);
            break;
          }
        }
        if (date == null) dateError = match.group(0)!.trim();
      } else {
        date = thisMonth;
      }
    }
  }

  // Weekday phrases.
  if (date == null && dateError == null) {
    final match = RegExp(r'(下下|下)?周([一二三四五六日天])').firstMatch(source);
    if (match != null) {
      final target = _weekdayNames[match.group(2)]!;
      final prefix = match.group(1);
      if (prefix != null) {
        final weeks = prefix == '下下' ? 2 : 1;
        final nextMonday = _addDays(base, weeks * 7 - _mondayIndex(base));
        date = _addDays(nextMonday, target - 1);
      } else {
        var delta = (target - base.weekday + 7) % 7;
        if (delta == 0) delta = 7;
        date = _addDays(base, delta);
      }
    } else if (source.contains('周末')) {
      final saturday = _addDays(base, (6 - base.weekday + 7) % 7);
      final nextWeekend = RegExp(r'下+周末').hasMatch(source);
      date = nextWeekend ? _addDays(saturday, 7) : saturday;
    } else if (RegExp(r'下+周').hasMatch(source)) {
      date = _addDays(base, 7 - _mondayIndex(base));
    }
  }

  // English fallbacks, so the same affordance works in the English UI.
  if (date == null && dateError == null) {
    final lower = source.toLowerCase();
    final englishRelative = <(RegExp, int)>[
      (RegExp(r'\bday after tomorrow\b'), 2),
      (RegExp(r'\btomorrow\b'), 1),
      (RegExp(r'\btoday\b'), 0),
    ];
    for (final (pattern, offset) in englishRelative) {
      if (pattern.hasMatch(lower)) {
        date = _addDays(base, offset);
        break;
      }
    }
  }

  // Clock reading: 「下午三点半」「15:30」「9 点」.
  final clock = RegExp(
    r'(上午|下午|晚上|中午|早上|傍晚|夜里)?\s*'
    r'(\d{1,2}|[一二两三四五六七八九十]{1,3})'
    r'(?:\s*[:：]\s*(\d{1,2})|\s*点(?:\s*(半|[\d一二两三四五六七八九十]{1,2}))?)',
  ).firstMatch(source);
  if (clock != null) {
    var h = _cnNumber(clock.group(2)!);
    final rawMinute = clock.group(3);
    final pointMinute = clock.group(4);
    final m = rawMinute != null
        ? int.parse(rawMinute)
        : pointMinute == '半'
        ? 30
        : pointMinute != null
        ? _cnNumber(pointMinute)
        : 0;
    final ampm = clock.group(1);
    const afternoon = {'下午', '晚上', '傍晚', '夜里'};
    if (afternoon.contains(ampm) && h < 12) h += 12;
    if (h < 0 || h > 23 || m < 0 || m > 59) {
      timeError = clock.group(0)!.trim();
    } else {
      hour = h;
      minute = m;
    }
  } else {
    // 3pm / 15:30 / 9am
    final english = RegExp(
      r'\b(\d{1,2})(?::(\d{2}))?\s*(am|pm)\b',
    ).firstMatch(source.toLowerCase());
    if (english != null) {
      var h = int.parse(english.group(1)!);
      final m = english.group(2) == null ? 0 : int.parse(english.group(2)!);
      final suffix = english.group(3);
      if (suffix == 'pm' && h < 12) h += 12;
      if (suffix == 'am' && h == 12) h = 0;
      if (h <= 23 && m <= 59) {
        hour = h;
        minute = m;
      }
    }
  }

  // Reminder lead times are hints, not dates. One sentence may name several
  // (「提前一天和提前一小时」); they are kept in order with duplicates folded.
  final hasReminderCue = r9ReminderCuePhrase.hasMatch(source);
  final leadTokens = _scanReminderLeads(
    source,
    allowBareSuffix: hasReminderCue,
  );
  final leadList = <int>[];
  final leadErrors = <String>[];
  final seenLeads = <int>{};
  for (final token in leadTokens) {
    final minutes = token.minutes;
    if (minutes == null) {
      leadErrors.add(token.error!);
    } else if (seenLeads.add(minutes)) {
      leadList.add(minutes);
    }
  }
  // "remind me" with no duration keeps the prototype's 15-minute default;
  // an explicit but unusable phrase is reported instead of defaulted.
  if (leadList.isEmpty &&
      leadErrors.isEmpty &&
      RegExp(r'\bremind(?:\s+me)?\b', caseSensitive: false).hasMatch(source)) {
    leadList.add(15);
  }

  if (date == null && hour == null) {
    // A reminder-only sentence keeps its intent but has no date to suggest.
    return leadList.isEmpty &&
            leadErrors.isEmpty &&
            dateError == null &&
            timeError == null
        ? null
        : R9NlpResult(
            remindMinutesList: leadList,
            reminderErrors: leadErrors,
            dateError: dateError,
            timeError: timeError,
          );
  }

  // A time with no day means today; a day with no time is a date-only hint.
  if (date == null && hour != null) {
    date = DateTime(base.year, base.month, base.day);
  }

  return R9NlpResult(
    date: date,
    hour: hour,
    minute: minute,
    remindMinutesList: leadList,
    reminderErrors: leadErrors,
    dateError: dateError,
    timeError: timeError,
  );
}
