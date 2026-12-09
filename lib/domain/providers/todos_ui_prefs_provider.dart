import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _sixThingsKey = 'six_things_mode';
const _hideCompletedKey = 'hide_completed';
const _showCalendarNameKey = 'todo_show_calendar';
const _showDueKey = 'todo_show_due';

/// Six Things is a toggle the user flips and expects to see immediately.
///
/// It used to be a FutureProvider that the setter invalidated, so every tap
/// went back to `loading` and the list flashed to the full length before
/// collapsing again. The preference is now held in state: the tap updates it
/// first, persistence follows.
class SixThingsModeNotifier extends Notifier<bool> {
  @override
  bool build() {
    Future.microtask(_load);
    return false;
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getBool(_sixThingsKey);
      if (stored != null) state = stored;
    } catch (error) {
      debugPrint('six things preference: $error');
    }
  }

  Future<void> setEnabled(bool enabled) async {
    state = enabled;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_sixThingsKey, enabled);
    } catch (error) {
      debugPrint('six things preference: $error');
    }
  }
}

final sixThingsModeProvider = NotifierProvider<SixThingsModeNotifier, bool>(
  SixThingsModeNotifier.new,
);

final hideCompletedProvider = FutureProvider<bool>((ref) async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getBool(_hideCompletedKey) ?? false;
});

final setHideCompletedProvider = Provider<Future<void> Function(bool)>((ref) {
  return (bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_hideCompletedKey, enabled);
    ref.invalidate(hideCompletedProvider);
  };
});

/// Settings · 待办 has two list-detail switches: whether a row prints its
/// calendar name and whether it prints its deadline. Both default on — the
/// prototype's `todoPref.meta` / `todoPref.due` — and both are display-only.
class TodoListDetailNotifier extends Notifier<bool> {
  TodoListDetailNotifier(this._key, this._default);

  final String _key;
  final bool _default;

  @override
  bool build() {
    Future.microtask(_load);
    return _default;
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getBool(_key);
      if (stored != null) state = stored;
    } catch (error) {
      debugPrint('todo list detail preference: $error');
    }
  }

  Future<void> set(bool value) async {
    state = value;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_key, value);
    } catch (error) {
      debugPrint('todo list detail preference: $error');
    }
  }
}

/// Whether the to-do list prints each row's calendar name.
final todoShowCalendarProvider =
    NotifierProvider<TodoListDetailNotifier, bool>(
      () => TodoListDetailNotifier(_showCalendarNameKey, true),
    );

/// Whether the to-do list prints each row's deadline.
final todoShowDueProvider = NotifierProvider<TodoListDetailNotifier, bool>(
  () => TodoListDetailNotifier(_showDueKey, true),
);
