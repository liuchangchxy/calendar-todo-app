import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/domain/providers/database_provider.dart';

class SearchResults {
  final List<Event> events;
  final List<Todo> todos;
  final bool hasMoreEvents;
  final bool hasMoreTodos;

  /// The query this answer belongs to. The page uses it for the scroll key so
  /// returning from Detail keeps its offset while a new query starts at the
  /// top (§14.5).
  final String query;

  /// True while the next page is being appended.
  final bool loadingMore;

  SearchResults(
    this.events,
    this.todos, {
    this.hasMoreEvents = false,
    this.hasMoreTodos = false,
    this.query = '',
    this.loadingMore = false,
  });

  bool get isEmpty => events.isEmpty && todos.isEmpty;
  bool get hasMore => hasMoreEvents || hasMoreTodos;

  SearchResults copyWith({
    List<Event>? events,
    List<Todo>? todos,
    bool? hasMoreEvents,
    bool? hasMoreTodos,
    String? query,
    bool? loadingMore,
  }) => SearchResults(
    events ?? this.events,
    todos ?? this.todos,
    hasMoreEvents: hasMoreEvents ?? this.hasMoreEvents,
    hasMoreTodos: hasMoreTodos ?? this.hasMoreTodos,
    query: query ?? this.query,
    loadingMore: loadingMore ?? this.loadingMore,
  );
}

const int kSearchPageSize = 50;

/// §14.4: one debounce layer only, ~150ms, owned by the search surface.
///
/// It deliberately lives in the page rather than in a provider: a
/// FutureProvider is not cancellable, so a delay there could not stop a
// superseded query from running, and every non-UI caller would pay it too.
const Duration kSearchDebounce = Duration(milliseconds: 150);

final searchResultsProvider = FutureProvider.autoDispose
    .family<SearchResults, String>((ref, query) async {
      if (query.trim().isEmpty) return SearchResults([], []);
      var disposed = false;
      ref.onDispose(() => disposed = true);
      // Direct execution without double debouncing: SearchPage already debounces user input.
      if (disposed) return SearchResults([], []);
      if (ref.state.hasError && ref.state.error != null) {
        return SearchResults([], []);
      }
      final db = ref.read(databaseProvider);
      final events = await db.eventsDao.searchEvents(
        query.trim(),
        limit: kSearchPageSize + 1,
      );
      final todos = await db.todosDao.searchTodos(
        query.trim(),
        limit: kSearchPageSize + 1,
      );
      final hasMoreEvents = events.length > kSearchPageSize;
      final hasMoreTodos = todos.length > kSearchPageSize;
      return SearchResults(
        hasMoreEvents ? events.sublist(0, kSearchPageSize) : events,
        hasMoreTodos ? todos.sublist(0, kSearchPageSize) : todos,
        hasMoreEvents: hasMoreEvents,
        hasMoreTodos: hasMoreTodos,
        query: query.trim(),
      );
    });

/// One query's live result set.
///
/// §14.4: "load more" appends a page, so it asks the database for the offset
/// it does not already have instead of re-reading pages 1..N. The first page
/// still comes from [searchResultsProvider], which is what tests and any
/// caller-level override already speak.
///
/// §14.5: returning from Detail refreshes every already-loaded row in one
/// query each, so an edit made in Detail is visible without collapsing the
/// list back to the first page or losing the scroll position.
class SearchSession extends StateNotifier<AsyncValue<SearchResults>> {
  SearchSession(this._ref, this.query) : super(const AsyncValue.loading()) {
    _loadFirstPage();
  }

  final Ref _ref;
  final String query;

  Future<void> _loadFirstPage() async {
    try {
      final results = await _ref.read(searchResultsProvider(query).future);
      if (!mounted) return;
      state = AsyncValue.data(results);
    } catch (error, stack) {
      if (!mounted) return;
      state = AsyncValue.error(error, stack);
    }
  }

  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (current == null || current.loadingMore || !current.hasMore) return;
    state = AsyncValue.data(current.copyWith(loadingMore: true));
    try {
      final db = _ref.read(databaseProvider);
      final events = current.hasMoreEvents
          ? await db.eventsDao.searchEvents(
              query,
              limit: kSearchPageSize + 1,
              offset: current.events.length,
            )
          : const <Event>[];
      final todos = current.hasMoreTodos
          ? await db.todosDao.searchTodos(
              query,
              limit: kSearchPageSize + 1,
              offset: current.todos.length,
            )
          : const <Todo>[];
      if (!mounted) return;
      final hasMoreEvents = events.length > kSearchPageSize;
      final hasMoreTodos = todos.length > kSearchPageSize;
      // Offset paging over a list that changed between pages can repeat a
      // row; identity keeps the appended page from showing it twice.
      final eventIds = {for (final event in current.events) event.id};
      final todoIds = {for (final todo in current.todos) todo.id};
      state = AsyncValue.data(
        SearchResults(
          [
            ...current.events,
            ...events
                .take(kSearchPageSize)
                .where((event) => eventIds.add(event.id)),
          ],
          [
            ...current.todos,
            ...todos
                .take(kSearchPageSize)
                .where((todo) => todoIds.add(todo.id)),
          ],
          hasMoreEvents: hasMoreEvents,
          hasMoreTodos: hasMoreTodos,
          query: current.query,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      // Keep the rows already read; only the append failed.
      state = AsyncValue.data(current.copyWith(loadingMore: false));
    }
  }

  /// Re-reads the rows this session has loaded, so a Detail edit is reflected
  /// without dropping back to page 1.
  Future<void> refreshLoaded() async {
    final current = state.valueOrNull;
    if (current == null) return;
    try {
      final db = _ref.read(databaseProvider);
      final eventLimit = current.events.length;
      final todoLimit = current.todos.length;
      final events = eventLimit == 0
          ? const <Event>[]
          : await db.eventsDao.searchEvents(query, limit: eventLimit + 1);
      final todos = todoLimit == 0
          ? const <Todo>[]
          : await db.todosDao.searchTodos(query, limit: todoLimit + 1);
      if (!mounted) return;
      state = AsyncValue.data(
        SearchResults(
          events.length > eventLimit ? events.sublist(0, eventLimit) : events,
          todos.length > todoLimit ? todos.sublist(0, todoLimit) : todos,
          hasMoreEvents: events.length > eventLimit,
          hasMoreTodos: todos.length > todoLimit,
          query: current.query,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      // The previously loaded answer is still the best thing on screen.
      state = AsyncValue.data(current);
    }
  }
}

final searchSessionProvider = StateNotifierProvider.autoDispose
    .family<SearchSession, AsyncValue<SearchResults>, String>((ref, query) {
      return SearchSession(ref, query.trim());
    });
