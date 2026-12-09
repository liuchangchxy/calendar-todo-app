/// R9.1 §5.5 / §23: a deadline either names a calendar day or a moment in one.
///
/// The stored `dueDate` alone cannot say which: a date-only deadline and one
/// set to exactly midnight are both `00:00` on the same day. The row therefore
/// carries `dueHasTime`, and these two helpers are the only place that decides
/// what a deadline means — so the display sites cannot drift apart again.
library;

/// Whether [due] carries a clock time.
///
/// [explicit] is the row's `dueHasTime`. Legacy rows (null) fall back to the
/// old midnight test, which is what every build before this column wrote.
bool dueHasClock(DateTime? due, {bool? explicit}) {
  if (due == null) return false;
  if (explicit != null) return explicit;
  return due.hour != 0 || due.minute != 0;
}

/// The value to store in `dueHasTime` for a deadline the user just wrote.
///
/// A cleared deadline has no kind at all, so the column goes back to null.
bool? dueKindFor(DateTime? due, {required bool withTime}) {
  if (due == null) return null;
  return withTime;
}

/// Normalises a deadline for storage: a date-only deadline keeps no clock.
DateTime? dueValueFor(DateTime? due, {required bool withTime}) {
  if (due == null) return null;
  if (withTime) return due;
  return DateTime(due.year, due.month, due.day);
}
