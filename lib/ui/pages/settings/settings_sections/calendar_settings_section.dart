import 'package:flutter/material.dart';

import 'package:dayspark/ui/pages/calendar/calendars_page.dart';

/// Settings · 日历 (R9.1 §15.5).
///
/// The section is the calendar list: create, rename, colour, set default and
/// delete all happen here. A "Manage calendars ›" row that opened another page
/// was the fake entry the spec forbids.
class CalendarSettingsSection extends StatelessWidget {
  const CalendarSettingsSection({super.key});

  @override
  Widget build(BuildContext context) {
    return const CalendarsManager(shrinkWrap: true);
  }
}
