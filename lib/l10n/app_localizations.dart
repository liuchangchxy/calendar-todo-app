import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('zh')
  ];

  /// No description provided for @preview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get preview;

  /// No description provided for @legacyRepeatFrom.
  ///
  /// In en, this message translates to:
  /// **'Repeat starts'**
  String get legacyRepeatFrom;

  /// No description provided for @legacyRecurrencePreview.
  ///
  /// In en, this message translates to:
  /// **'Next occurrences (preview)'**
  String get legacyRecurrencePreview;

  /// No description provided for @selectTodoOccurrence.
  ///
  /// In en, this message translates to:
  /// **'Select occurrence'**
  String get selectTodoOccurrence;

  /// No description provided for @earlierThirtyDays.
  ///
  /// In en, this message translates to:
  /// **'Earlier 30 days'**
  String get earlierThirtyDays;

  /// No description provided for @newerOccurrences.
  ///
  /// In en, this message translates to:
  /// **'Newer'**
  String get newerOccurrences;

  /// No description provided for @legacyRecurrenceRequiresConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Confirm this recurrence before scheduling an occurrence.'**
  String get legacyRecurrenceRequiresConfirmation;

  /// No description provided for @unsupportedRecurrence.
  ///
  /// In en, this message translates to:
  /// **'This recurrence rule cannot be expanded for scheduling.'**
  String get unsupportedRecurrence;

  /// No description provided for @unsupportedLegacyRecurrence.
  ///
  /// In en, this message translates to:
  /// **'This imported recurrence rule uses unsupported or invalid syntax and cannot be scheduled.'**
  String get unsupportedLegacyRecurrence;

  /// No description provided for @noOccurrencesAvailable.
  ///
  /// In en, this message translates to:
  /// **'No occurrences are available in the next 90 days.'**
  String get noOccurrencesAvailable;

  /// No description provided for @occurrenceWindowHint.
  ///
  /// In en, this message translates to:
  /// **'Showing matches only within the next 90 days. The series may continue outside this window.'**
  String get occurrenceWindowHint;

  /// No description provided for @orphanTaskAllocation.
  ///
  /// In en, this message translates to:
  /// **'Its recurring occurrence no longer exists. The scheduled time is retained.'**
  String get orphanTaskAllocation;

  /// No description provided for @confirmLegacyRecurrenceTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm repeating task'**
  String get confirmLegacyRecurrenceTitle;

  /// No description provided for @confirmLegacyRecurrenceBody.
  ///
  /// In en, this message translates to:
  /// **'This repeating task was imported before the app recorded which day it repeats from. Pick that day once; the app will work the rest out.'**
  String get confirmLegacyRecurrenceBody;

  /// No description provided for @legacyAnchorEvidence.
  ///
  /// In en, this message translates to:
  /// **'Stored date and time'**
  String get legacyAnchorEvidence;

  /// No description provided for @dateOnly.
  ///
  /// In en, this message translates to:
  /// **'Date only'**
  String get dateOnly;

  /// No description provided for @dateAndTime.
  ///
  /// In en, this message translates to:
  /// **'Date and time'**
  String get dateAndTime;

  /// No description provided for @recurrenceRule.
  ///
  /// In en, this message translates to:
  /// **'Repeat rule'**
  String get recurrenceRule;

  /// No description provided for @recurrenceZoneBelongsToSeries.
  ///
  /// In en, this message translates to:
  /// **'This time zone belongs to the whole series.'**
  String get recurrenceZoneBelongsToSeries;

  /// No description provided for @recurrenceAnchor.
  ///
  /// In en, this message translates to:
  /// **'Series anchor'**
  String get recurrenceAnchor;

  /// No description provided for @recurrenceEditAllocationWarning.
  ///
  /// In en, this message translates to:
  /// **'Changing the repeat rule, anchor, or time zone will not move existing scheduled time blocks. Some may no longer match this series.'**
  String get recurrenceEditAllocationWarning;

  /// No description provided for @recurrenceTimezoneHorizonError.
  ///
  /// In en, this message translates to:
  /// **'The current time-zone data cannot calculate this date range yet.'**
  String get recurrenceTimezoneHorizonError;

  /// No description provided for @recurrenceOccurrenceLimitError.
  ///
  /// In en, this message translates to:
  /// **'There are more matching occurrences than this selector can show. Narrow the date range.'**
  String get recurrenceOccurrenceLimitError;

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'DaySpark'**
  String get appName;

  /// No description provided for @calendarUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Calendar unavailable. Please choose another calendar.'**
  String get calendarUnavailable;

  /// No description provided for @loadMore.
  ///
  /// In en, this message translates to:
  /// **'Load More'**
  String get loadMore;

  /// No description provided for @allCalendars.
  ///
  /// In en, this message translates to:
  /// **'All Calendars'**
  String get allCalendars;

  /// No description provided for @targetCalendar.
  ///
  /// In en, this message translates to:
  /// **'Target Calendar'**
  String get targetCalendar;

  /// No description provided for @manageCalendars.
  ///
  /// In en, this message translates to:
  /// **'Manage Calendars'**
  String get manageCalendars;

  /// No description provided for @myCalendars.
  ///
  /// In en, this message translates to:
  /// **'My Calendars'**
  String get myCalendars;

  /// No description provided for @allTags.
  ///
  /// In en, this message translates to:
  /// **'All Tags'**
  String get allTags;

  /// No description provided for @categoryCount.
  ///
  /// In en, this message translates to:
  /// **'{count} total'**
  String categoryCount(int count);

  /// No description provided for @newCalendar.
  ///
  /// In en, this message translates to:
  /// **'New Calendar'**
  String get newCalendar;

  /// No description provided for @navigationError.
  ///
  /// In en, this message translates to:
  /// **'Navigation Error'**
  String get navigationError;

  /// No description provided for @pageNotFound.
  ///
  /// In en, this message translates to:
  /// **'Page not found or failed to load: {uri}'**
  String pageNotFound(String uri);

  /// No description provided for @returnToHome.
  ///
  /// In en, this message translates to:
  /// **'Return to Home'**
  String get returnToHome;

  /// No description provided for @eventNotFound.
  ///
  /// In en, this message translates to:
  /// **'Event Not Found'**
  String get eventNotFound;

  /// No description provided for @missingEventParam.
  ///
  /// In en, this message translates to:
  /// **'This link did not carry an event. Open it from the calendar instead.'**
  String get missingEventParam;

  /// No description provided for @todoNotFound.
  ///
  /// In en, this message translates to:
  /// **'Task Not Found'**
  String get todoNotFound;

  /// No description provided for @missingTodoParam.
  ///
  /// In en, this message translates to:
  /// **'This link did not carry a task. Open it from a list instead.'**
  String get missingTodoParam;

  /// No description provided for @editCalendar.
  ///
  /// In en, this message translates to:
  /// **'Edit Calendar'**
  String get editCalendar;

  /// No description provided for @deleteCalendar.
  ///
  /// In en, this message translates to:
  /// **'Delete Calendar'**
  String get deleteCalendar;

  /// No description provided for @calendarName.
  ///
  /// In en, this message translates to:
  /// **'Calendar Name'**
  String get calendarName;

  /// No description provided for @cannotDeleteOnlyCalendar.
  ///
  /// In en, this message translates to:
  /// **'Cannot delete the only calendar'**
  String get cannotDeleteOnlyCalendar;

  /// No description provided for @calendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get calendar;

  /// No description provided for @calendarsShown.
  ///
  /// In en, this message translates to:
  /// **'Calendars shown'**
  String get calendarsShown;

  /// No description provided for @allCalendarsShown.
  ///
  /// In en, this message translates to:
  /// **'All calendars'**
  String get allCalendarsShown;

  /// No description provided for @todos.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get todos;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @searchTasksAndEvents.
  ///
  /// In en, this message translates to:
  /// **'Search tasks and events'**
  String get searchTasksAndEvents;

  /// No description provided for @newEvent.
  ///
  /// In en, this message translates to:
  /// **'New Event'**
  String get newEvent;

  /// No description provided for @newTodo.
  ///
  /// In en, this message translates to:
  /// **'New Task'**
  String get newTodo;

  /// No description provided for @newItem.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get newItem;

  /// No description provided for @editEvent.
  ///
  /// In en, this message translates to:
  /// **'Edit Event'**
  String get editEvent;

  /// No description provided for @editTodo.
  ///
  /// In en, this message translates to:
  /// **'Edit Task'**
  String get editTodo;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @title.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get title;

  /// No description provided for @description.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get description;

  /// No description provided for @location.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get location;

  /// No description provided for @locationHint.
  ///
  /// In en, this message translates to:
  /// **'Add location'**
  String get locationHint;

  /// No description provided for @startDate.
  ///
  /// In en, this message translates to:
  /// **'Repeat starts'**
  String get startDate;

  /// No description provided for @startAfterDeadline.
  ///
  /// In en, this message translates to:
  /// **'Starts at has to come before the deadline.'**
  String get startAfterDeadline;

  /// No description provided for @endDate.
  ///
  /// In en, this message translates to:
  /// **'Ends at'**
  String get endDate;

  /// No description provided for @dueDate.
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get dueDate;

  /// No description provided for @dueTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get dueTime;

  /// No description provided for @allDay.
  ///
  /// In en, this message translates to:
  /// **'All day'**
  String get allDay;

  /// No description provided for @plannedShort.
  ///
  /// In en, this message translates to:
  /// **'Planned'**
  String get plannedShort;

  /// No description provided for @overdueDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day late} other{{count} days late}}'**
  String overdueDays(int count);

  /// No description provided for @dayItemCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String dayItemCount(int count);

  /// No description provided for @deadlineLane.
  ///
  /// In en, this message translates to:
  /// **'Due (no time block) · {count}'**
  String deadlineLane(int count);

  /// No description provided for @noPlansDay.
  ///
  /// In en, this message translates to:
  /// **'Nothing planned'**
  String get noPlansDay;

  /// No description provided for @priority.
  ///
  /// In en, this message translates to:
  /// **'Priority'**
  String get priority;

  /// No description provided for @priorityNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get priorityNone;

  /// No description provided for @priorityLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get priorityLow;

  /// No description provided for @priorityMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get priorityMedium;

  /// No description provided for @priorityHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get priorityHigh;

  /// No description provided for @tags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get tags;

  /// No description provided for @tagRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed tag “{name}”'**
  String tagRemoved(String name);

  /// No description provided for @manageTags.
  ///
  /// In en, this message translates to:
  /// **'Manage Tags'**
  String get manageTags;

  /// No description provided for @createTag.
  ///
  /// In en, this message translates to:
  /// **'Create Tag'**
  String get createTag;

  /// No description provided for @deleteTag.
  ///
  /// In en, this message translates to:
  /// **'Delete Tag'**
  String get deleteTag;

  /// No description provided for @tagName.
  ///
  /// In en, this message translates to:
  /// **'Tag name'**
  String get tagName;

  /// No description provided for @noTags.
  ///
  /// In en, this message translates to:
  /// **'No tags yet'**
  String get noTags;

  /// No description provided for @recurringOccurrenceSeriesNotice.
  ///
  /// In en, this message translates to:
  /// **'You are viewing one occurrence. Completion and scheduling apply to this one only; title, deadline, calendar, priority, tags, notes, reminders and repeat belong to the series.'**
  String get recurringOccurrenceSeriesNotice;

  /// No description provided for @recurringOccurrenceScopeShort.
  ///
  /// In en, this message translates to:
  /// **'This occurrence'**
  String get recurringOccurrenceScopeShort;

  /// No description provided for @recurringEventOccurrenceNotice.
  ///
  /// In en, this message translates to:
  /// **'This occurrence is read-only. Switch to the series to change its title, time, calendar, tags or reminders.'**
  String get recurringEventOccurrenceNotice;

  /// No description provided for @dayView.
  ///
  /// In en, this message translates to:
  /// **'Day view'**
  String get dayView;

  /// No description provided for @agendaEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Nothing planned for this day. Clicking a date only updates this summary; open Day view or double-click a cell for the time grid.'**
  String get agendaEmptyHint;

  /// No description provided for @plannedExecution.
  ///
  /// In en, this message translates to:
  /// **'Planned'**
  String get plannedExecution;

  /// No description provided for @dueMarkerMeta.
  ///
  /// In en, this message translates to:
  /// **'Deadline · does not occupy the timeline'**
  String get dueMarkerMeta;

  /// No description provided for @planningTitle.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get planningTitle;

  /// No description provided for @planningEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Everything is scheduled'**
  String get planningEmptyTitle;

  /// No description provided for @planningEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Unscheduled tasks land here; drag one onto a time slot.'**
  String get planningEmptyHint;

  /// No description provided for @planningOpen.
  ///
  /// In en, this message translates to:
  /// **'Show planning'**
  String get planningOpen;

  /// No description provided for @modeAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get modeAll;

  /// No description provided for @modeDue.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get modeDue;

  /// No description provided for @addTag.
  ///
  /// In en, this message translates to:
  /// **'Add tag'**
  String get addTag;

  /// No description provided for @editTags.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get editTags;

  /// No description provided for @noTagsYet.
  ///
  /// In en, this message translates to:
  /// **'No tags yet'**
  String get noTagsYet;

  /// No description provided for @eventSeriesAction.
  ///
  /// In en, this message translates to:
  /// **'Edit series'**
  String get eventSeriesAction;

  /// No description provided for @openInCalendar.
  ///
  /// In en, this message translates to:
  /// **'Open in calendar'**
  String get openInCalendar;

  /// No description provided for @recurringOccurrenceScope.
  ///
  /// In en, this message translates to:
  /// **'Changes here apply to this occurrence only. Switch to the series for the rest.'**
  String get recurringOccurrenceScope;

  /// No description provided for @recurringViewSeries.
  ///
  /// In en, this message translates to:
  /// **'View series'**
  String get recurringViewSeries;

  /// No description provided for @notConfigured.
  ///
  /// In en, this message translates to:
  /// **'Not configured'**
  String get notConfigured;

  /// No description provided for @aiConfig.
  ///
  /// In en, this message translates to:
  /// **'AI Configuration'**
  String get aiConfig;

  /// No description provided for @aiEnable.
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get aiEnable;

  /// No description provided for @aiAssistant.
  ///
  /// In en, this message translates to:
  /// **'AI Assistant'**
  String get aiAssistant;

  /// No description provided for @openAssistant.
  ///
  /// In en, this message translates to:
  /// **'Open assistant'**
  String get openAssistant;

  /// No description provided for @apiKey.
  ///
  /// In en, this message translates to:
  /// **'API Key'**
  String get apiKey;

  /// No description provided for @baseUrl.
  ///
  /// In en, this message translates to:
  /// **'Base URL'**
  String get baseUrl;

  /// No description provided for @model.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get model;

  /// No description provided for @manualModel.
  ///
  /// In en, this message translates to:
  /// **'Manual model'**
  String get manualModel;

  /// No description provided for @aiHint.
  ///
  /// In en, this message translates to:
  /// **'Ask me to create events or tasks'**
  String get aiHint;

  /// No description provided for @aiExample.
  ///
  /// In en, this message translates to:
  /// **'e.g. \"Meeting with John tomorrow 3pm\"'**
  String get aiExample;

  /// No description provided for @aiNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'AI is not configured'**
  String get aiNotConfigured;

  /// No description provided for @aiGoToSettings.
  ///
  /// In en, this message translates to:
  /// **'Go to Settings > AI to configure your API key'**
  String get aiGoToSettings;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get appearance;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System Default'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @noPendingTodos.
  ///
  /// In en, this message translates to:
  /// **'No pending tasks'**
  String get noPendingTodos;

  /// No description provided for @tapToCreate.
  ///
  /// In en, this message translates to:
  /// **'Tap + to create one'**
  String get tapToCreate;

  /// No description provided for @noResults.
  ///
  /// In en, this message translates to:
  /// **'No results'**
  String get noResults;

  /// No description provided for @enterTitle.
  ///
  /// In en, this message translates to:
  /// **'Please enter a title'**
  String get enterTitle;

  /// No description provided for @noCalendar.
  ///
  /// In en, this message translates to:
  /// **'No calendar available. Add one in Settings.'**
  String get noCalendar;

  /// No description provided for @confirmDelete.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete?'**
  String get confirmDelete;

  /// No description provided for @clearChat.
  ///
  /// In en, this message translates to:
  /// **'Clear chat'**
  String get clearChat;

  /// No description provided for @typeMessage.
  ///
  /// In en, this message translates to:
  /// **'Type a message...'**
  String get typeMessage;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @day.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get day;

  /// No description provided for @week.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get week;

  /// No description provided for @month.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get month;

  /// No description provided for @overdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get overdue;

  /// No description provided for @tomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get tomorrow;

  /// No description provided for @notSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get notSet;

  /// No description provided for @events.
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get events;

  /// No description provided for @upcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get upcoming;

  /// No description provided for @quickAdd.
  ///
  /// In en, this message translates to:
  /// **'Quick add'**
  String get quickAdd;

  /// No description provided for @notSynced.
  ///
  /// In en, this message translates to:
  /// **'Not synced'**
  String get notSynced;

  /// No description provided for @completedLabel.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get completedLabel;

  /// No description provided for @nextOpening.
  ///
  /// In en, this message translates to:
  /// **'Next opening'**
  String get nextOpening;

  /// No description provided for @todayStillOpen.
  ///
  /// In en, this message translates to:
  /// **'{count} still open today'**
  String todayStillOpen(int count);

  /// No description provided for @durationHours.
  ///
  /// In en, this message translates to:
  /// **'{hours} h'**
  String durationHours(int hours);

  /// No description provided for @durationMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String durationMinutes(int minutes);

  /// No description provided for @durationHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String durationHoursMinutes(int hours, int minutes);

  /// No description provided for @freeFor.
  ///
  /// In en, this message translates to:
  /// **'Free {duration}'**
  String freeFor(String duration);

  /// No description provided for @timelineTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s timeline'**
  String get timelineTitle;

  /// No description provided for @scheduledLabel.
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get scheduledLabel;

  /// No description provided for @freeLabel.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get freeLabel;

  /// No description provided for @remainingMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min left'**
  String remainingMinutes(int minutes);

  /// No description provided for @eventsAndFree.
  ///
  /// In en, this message translates to:
  /// **'{count} events'**
  String eventsAndFree(int count);

  /// No description provided for @nextUp.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get nextUp;

  /// No description provided for @syncedAt.
  ///
  /// In en, this message translates to:
  /// **'Synced {time}'**
  String syncedAt(String time);

  /// No description provided for @meLabel.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get meLabel;

  /// No description provided for @aiShort.
  ///
  /// In en, this message translates to:
  /// **'AI'**
  String get aiShort;

  /// No description provided for @aiSetup.
  ///
  /// In en, this message translates to:
  /// **'Set up AI'**
  String get aiSetup;

  /// No description provided for @accentLabel.
  ///
  /// In en, this message translates to:
  /// **'Accent'**
  String get accentLabel;

  /// No description provided for @defaultCalendarLabel.
  ///
  /// In en, this message translates to:
  /// **'Default Calendar'**
  String get defaultCalendarLabel;

  /// No description provided for @completedTodosLabel.
  ///
  /// In en, this message translates to:
  /// **'Completed todos'**
  String get completedTodosLabel;

  /// No description provided for @shown.
  ///
  /// In en, this message translates to:
  /// **'Shown'**
  String get shown;

  /// No description provided for @hidden.
  ///
  /// In en, this message translates to:
  /// **'Hidden'**
  String get hidden;

  /// No description provided for @todayEventsHeader.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Events'**
  String get todayEventsHeader;

  /// No description provided for @widgetNoPlans.
  ///
  /// In en, this message translates to:
  /// **'No plans for today'**
  String get widgetNoPlans;

  /// No description provided for @widgetTodos.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get widgetTodos;

  /// No description provided for @widgetAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get widgetAll;

  /// No description provided for @widgetNoTodos.
  ///
  /// In en, this message translates to:
  /// **'No tasks'**
  String get widgetNoTodos;

  /// No description provided for @widgetAllTodosDone.
  ///
  /// In en, this message translates to:
  /// **'Today\'s tasks are done'**
  String get widgetAllTodosDone;

  /// No description provided for @widgetAllPlansDone.
  ///
  /// In en, this message translates to:
  /// **'Today\'s plans are done'**
  String get widgetAllPlansDone;

  /// No description provided for @widgetLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get widgetLater;

  /// No description provided for @widgetDueToday.
  ///
  /// In en, this message translates to:
  /// **'To do today'**
  String get widgetDueToday;

  /// No description provided for @widgetCompletedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} completed'**
  String widgetCompletedCount(int count);

  /// No description provided for @widgetMoreCount.
  ///
  /// In en, this message translates to:
  /// **'{count} more'**
  String widgetMoreCount(int count);

  /// No description provided for @widgetOverdueCount.
  ///
  /// In en, this message translates to:
  /// **'{count} overdue'**
  String widgetOverdueCount(int count);

  /// No description provided for @widgetSelectedDayEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing on this day'**
  String get widgetSelectedDayEmpty;

  /// No description provided for @widgetCompletedCountTemplate.
  ///
  /// In en, this message translates to:
  /// **'%n completed'**
  String get widgetCompletedCountTemplate;

  /// No description provided for @widgetMoreCountTemplate.
  ///
  /// In en, this message translates to:
  /// **'%n more'**
  String get widgetMoreCountTemplate;

  /// No description provided for @widgetOverdueCountTemplate.
  ///
  /// In en, this message translates to:
  /// **'%n overdue'**
  String get widgetOverdueCountTemplate;

  /// No description provided for @widgetBackToMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get widgetBackToMonth;

  /// No description provided for @widgetOpenToUpdate.
  ///
  /// In en, this message translates to:
  /// **'Open DaySpark to update'**
  String get widgetOpenToUpdate;

  /// No description provided for @widgetStale.
  ///
  /// In en, this message translates to:
  /// **'Data needs updating'**
  String get widgetStale;

  /// No description provided for @widgetAddTodo.
  ///
  /// In en, this message translates to:
  /// **'+ Task'**
  String get widgetAddTodo;

  /// No description provided for @widgetAddEvent.
  ///
  /// In en, this message translates to:
  /// **'+ Event'**
  String get widgetAddEvent;

  /// No description provided for @widgetQuickAddHint.
  ///
  /// In en, this message translates to:
  /// **'Add a task'**
  String get widgetQuickAddHint;

  /// No description provided for @widgetSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Save failed. Please try again.'**
  String get widgetSaveFailed;

  /// No description provided for @eventCreated.
  ///
  /// In en, this message translates to:
  /// **'Event created'**
  String get eventCreated;

  /// No description provided for @todoCreated.
  ///
  /// In en, this message translates to:
  /// **'Task created'**
  String get todoCreated;

  /// No description provided for @importExport.
  ///
  /// In en, this message translates to:
  /// **'Import / Export'**
  String get importExport;

  /// No description provided for @export.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get export;

  /// No description provided for @fullBackup.
  ///
  /// In en, this message translates to:
  /// **'DaySpark backup'**
  String get fullBackup;

  /// No description provided for @fullBackupDesc.
  ///
  /// In en, this message translates to:
  /// **'Includes all data and attachment files'**
  String get fullBackupDesc;

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restore;

  /// No description provided for @dataTaskImportDesc.
  ///
  /// In en, this message translates to:
  /// **'Bring events and tasks in from another calendar app.'**
  String get dataTaskImportDesc;

  /// No description provided for @dataTaskExportDesc.
  ///
  /// In en, this message translates to:
  /// **'Write every calendar to one .ics file for other apps.'**
  String get dataTaskExportDesc;

  /// No description provided for @dataTaskBackupDesc.
  ///
  /// In en, this message translates to:
  /// **'One file with all data and attachment files, for migration or safekeeping.'**
  String get dataTaskBackupDesc;

  /// No description provided for @dataTaskRestoreDesc.
  ///
  /// In en, this message translates to:
  /// **'Validate a DaySpark backup, review its summary, then restore it here.'**
  String get dataTaskRestoreDesc;

  /// No description provided for @restoreBackup.
  ///
  /// In en, this message translates to:
  /// **'Restore DaySpark backup'**
  String get restoreBackup;

  /// No description provided for @restoreInvalidFile.
  ///
  /// In en, this message translates to:
  /// **'That file isn\'t a valid DaySpark backup'**
  String get restoreInvalidFile;

  /// No description provided for @backupExportedAt.
  ///
  /// In en, this message translates to:
  /// **'Exported {date}'**
  String backupExportedAt(String date);

  /// No description provided for @restoreOlderPackageNote.
  ///
  /// In en, this message translates to:
  /// **'This package predates planning and occurrence state: its scheduled blocks and per-occurrence completions will not be restored.'**
  String get restoreOlderPackageNote;

  /// No description provided for @duplicates.
  ///
  /// In en, this message translates to:
  /// **'Duplicates'**
  String get duplicates;

  /// No description provided for @failedRows.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get failedRows;

  /// No description provided for @importDuplicatesNote.
  ///
  /// In en, this message translates to:
  /// **'Duplicates already on this device are skipped, not imported twice.'**
  String get importDuplicatesNote;

  /// No description provided for @importedRows.
  ///
  /// In en, this message translates to:
  /// **'Imported'**
  String get importedRows;

  /// No description provided for @recurringInstances.
  ///
  /// In en, this message translates to:
  /// **'Recurring instances'**
  String get recurringInstances;

  /// No description provided for @backupRestored.
  ///
  /// In en, this message translates to:
  /// **'Backup restored'**
  String get backupRestored;

  /// No description provided for @restoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Restore failed'**
  String get restoreFailed;

  /// No description provided for @import.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get import;

  /// No description provided for @advancedFeatures.
  ///
  /// In en, this message translates to:
  /// **'Advanced Features'**
  String get advancedFeatures;

  /// No description provided for @attachments.
  ///
  /// In en, this message translates to:
  /// **'Attachments'**
  String get attachments;

  /// No description provided for @calendarData.
  ///
  /// In en, this message translates to:
  /// **'Import or export calendar .ics files'**
  String get calendarData;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @exportedTo.
  ///
  /// In en, this message translates to:
  /// **'Exported to {path}'**
  String exportedTo(String path);

  /// No description provided for @exportFailed.
  ///
  /// In en, this message translates to:
  /// **'Export failed'**
  String get exportFailed;

  /// No description provided for @noCalendarToImport.
  ///
  /// In en, this message translates to:
  /// **'No calendar found to import into'**
  String get noCalendarToImport;

  /// No description provided for @importFailed.
  ///
  /// In en, this message translates to:
  /// **'Import failed'**
  String get importFailed;

  /// No description provided for @importedResult.
  ///
  /// In en, this message translates to:
  /// **'Imported {events} event(s) and {todos} task(s)'**
  String importedResult(int events, int todos);

  /// No description provided for @importedResultWithFailed.
  ///
  /// In en, this message translates to:
  /// **'Imported {events} event(s) and {todos} task(s) ({failed} failed)'**
  String importedResultWithFailed(int events, int todos, int failed);

  /// No description provided for @importExportDesc.
  ///
  /// In en, this message translates to:
  /// **'Export calendar events and tasks to .ics, or import from a .ics file.'**
  String get importExportDesc;

  /// No description provided for @error.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get error;

  /// No description provided for @endBeforeStart.
  ///
  /// In en, this message translates to:
  /// **'End time must be after start time'**
  String get endBeforeStart;

  /// No description provided for @aiNotConfiguredHint.
  ///
  /// In en, this message translates to:
  /// **'AI is off. Turn it on and add your own API key.'**
  String get aiNotConfiguredHint;

  /// No description provided for @aiError.
  ///
  /// In en, this message translates to:
  /// **'The assistant couldn\'t finish that'**
  String get aiError;

  /// No description provided for @aiFilled.
  ///
  /// In en, this message translates to:
  /// **'Filled in: {fields}'**
  String aiFilled(String fields);

  /// No description provided for @deleteEventConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{title}\"?'**
  String deleteEventConfirm(String title);

  /// No description provided for @deleteRecurringEventConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete the whole recurring series \"{title}\" and every occurrence in it?'**
  String deleteRecurringEventConfirm(String title);

  /// No description provided for @recurringSeriesNotice.
  ///
  /// In en, this message translates to:
  /// **'This event repeats. Saving changes the whole series, and the times below are the series start rather than the occurrence you tapped. Editing a single occurrence is not supported yet.'**
  String get recurringSeriesNotice;

  /// No description provided for @allDayDragDisabled.
  ///
  /// In en, this message translates to:
  /// **'All-day events cannot be moved by drag'**
  String get allDayDragDisabled;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @noTimeSlots.
  ///
  /// In en, this message translates to:
  /// **'No time slot suggestions available'**
  String get noTimeSlots;

  /// No description provided for @suggestedTimeSlots.
  ///
  /// In en, this message translates to:
  /// **'Suggested Time Slots'**
  String get suggestedTimeSlots;

  /// No description provided for @setAsDue.
  ///
  /// In en, this message translates to:
  /// **'Set as due'**
  String get setAsDue;

  /// No description provided for @scheduleTime.
  ///
  /// In en, this message translates to:
  /// **'Schedule time'**
  String get scheduleTime;

  /// No description provided for @setAsEventTime.
  ///
  /// In en, this message translates to:
  /// **'Set as event time'**
  String get setAsEventTime;

  /// No description provided for @ignoreSuggestion.
  ///
  /// In en, this message translates to:
  /// **'Ignore'**
  String get ignoreSuggestion;

  /// No description provided for @timeSlotConflict.
  ///
  /// In en, this message translates to:
  /// **'The selected time slot is now occupied or no longer available. Please select another slot.'**
  String get timeSlotConflict;

  /// No description provided for @schedulingFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t schedule that'**
  String get schedulingFailed;

  /// No description provided for @noSubtaskSuggestions.
  ///
  /// In en, this message translates to:
  /// **'No subtask suggestions available'**
  String get noSubtaskSuggestions;

  /// No description provided for @taskBreakdown.
  ///
  /// In en, this message translates to:
  /// **'Task Breakdown'**
  String get taskBreakdown;

  /// No description provided for @todoCreatedShort.
  ///
  /// In en, this message translates to:
  /// **'Task created'**
  String get todoCreatedShort;

  /// No description provided for @failedCreateTodo.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t create the task'**
  String get failedCreateTodo;

  /// No description provided for @breakdownFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t break that down'**
  String get breakdownFailed;

  /// No description provided for @eventCreatedShort.
  ///
  /// In en, this message translates to:
  /// **'Event created'**
  String get eventCreatedShort;

  /// No description provided for @failedAction.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t do that'**
  String get failedAction;

  /// No description provided for @modify.
  ///
  /// In en, this message translates to:
  /// **'Modify'**
  String get modify;

  /// No description provided for @apply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get apply;

  /// No description provided for @aiProposalInheritedCalendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar inherited from Default Calendar. Tap to change.'**
  String get aiProposalInheritedCalendar;

  /// No description provided for @noAttachments.
  ///
  /// In en, this message translates to:
  /// **'No attachments'**
  String get noAttachments;

  /// No description provided for @openTask.
  ///
  /// In en, this message translates to:
  /// **'Not completed'**
  String get openTask;

  /// No description provided for @completed.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get completed;

  /// No description provided for @dayAfterTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Day after'**
  String get dayAfterTomorrow;

  /// No description provided for @nextWeek.
  ///
  /// In en, this message translates to:
  /// **'Next week'**
  String get nextWeek;

  /// No description provided for @thisWeekend.
  ///
  /// In en, this message translates to:
  /// **'This weekend'**
  String get thisWeekend;

  /// No description provided for @nextDaySuffix.
  ///
  /// In en, this message translates to:
  /// **'Next day'**
  String get nextDaySuffix;

  /// No description provided for @existingThatDay.
  ///
  /// In en, this message translates to:
  /// **'Already that day'**
  String get existingThatDay;

  /// No description provided for @timeLabel.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get timeLabel;

  /// No description provided for @custom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get custom;

  /// No description provided for @allTasks.
  ///
  /// In en, this message translates to:
  /// **'All Tasks'**
  String get allTasks;

  /// No description provided for @noDueDate.
  ///
  /// In en, this message translates to:
  /// **'No due date'**
  String get noDueDate;

  /// No description provided for @moveToToday.
  ///
  /// In en, this message translates to:
  /// **'Move to today'**
  String get moveToToday;

  /// No description provided for @moveToTodayPrompt.
  ///
  /// In en, this message translates to:
  /// **'You have {count} overdue task(s). Move due dates to today?'**
  String moveToTodayPrompt(int count);

  /// No description provided for @movedToToday.
  ///
  /// In en, this message translates to:
  /// **'Moved {count} task(s) to today'**
  String movedToToday(int count);

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @pendingTodos.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get pendingTodos;

  /// No description provided for @goToToday.
  ///
  /// In en, this message translates to:
  /// **'Return to Today'**
  String get goToToday;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @defaultTab.
  ///
  /// In en, this message translates to:
  /// **'Startup view'**
  String get defaultTab;

  /// No description provided for @inbox.
  ///
  /// In en, this message translates to:
  /// **'Unplanned'**
  String get inbox;

  /// No description provided for @trash.
  ///
  /// In en, this message translates to:
  /// **'Trash'**
  String get trash;

  /// No description provided for @emptyTrash.
  ///
  /// In en, this message translates to:
  /// **'Empty Trash'**
  String get emptyTrash;

  /// No description provided for @restoreTodo.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restoreTodo;

  /// No description provided for @permanentDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete Permanently'**
  String get permanentDelete;

  /// No description provided for @trashEmpty.
  ///
  /// In en, this message translates to:
  /// **'Trash is empty'**
  String get trashEmpty;

  /// No description provided for @moveToTrash.
  ///
  /// In en, this message translates to:
  /// **'Move to Trash'**
  String get moveToTrash;

  /// No description provided for @confirmPermanentDelete.
  ///
  /// In en, this message translates to:
  /// **'Permanently delete? This cannot be undone.'**
  String get confirmPermanentDelete;

  /// No description provided for @confirmEmptyTrash.
  ///
  /// In en, this message translates to:
  /// **'Permanently delete all items in trash?'**
  String get confirmEmptyTrash;

  /// No description provided for @yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// No description provided for @noDate.
  ///
  /// In en, this message translates to:
  /// **'No date'**
  String get noDate;

  /// No description provided for @dateLabel.
  ///
  /// In en, this message translates to:
  /// **'{month}/{day}'**
  String dateLabel(int month, int day);

  /// No description provided for @pageDateSpaced.
  ///
  /// In en, this message translates to:
  /// **'{month}/{day}'**
  String pageDateSpaced(String month, String day);

  /// No description provided for @openUpdatePage.
  ///
  /// In en, this message translates to:
  /// **'View release'**
  String get openUpdatePage;

  /// No description provided for @checkUpdate.
  ///
  /// In en, this message translates to:
  /// **'Check for Updates'**
  String get checkUpdate;

  /// No description provided for @upToDate.
  ///
  /// In en, this message translates to:
  /// **'Already up to date'**
  String get upToDate;

  /// No description provided for @newVersionAvailable.
  ///
  /// In en, this message translates to:
  /// **'New version available: {version}'**
  String newVersionAvailable(String version);

  /// No description provided for @currentVersion.
  ///
  /// In en, this message translates to:
  /// **'Current version'**
  String get currentVersion;

  /// No description provided for @starOnGithub.
  ///
  /// In en, this message translates to:
  /// **'Star on GitHub'**
  String get starOnGithub;

  /// No description provided for @reportIssue.
  ///
  /// In en, this message translates to:
  /// **'Report an Issue'**
  String get reportIssue;

  /// No description provided for @aiProvider.
  ///
  /// In en, this message translates to:
  /// **'Provider'**
  String get aiProvider;

  /// No description provided for @customProvider.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get customProvider;

  /// No description provided for @detectModels.
  ///
  /// In en, this message translates to:
  /// **'Detect Models'**
  String get detectModels;

  /// No description provided for @detectingModels.
  ///
  /// In en, this message translates to:
  /// **'Detecting...'**
  String get detectingModels;

  /// No description provided for @noModelsFound.
  ///
  /// In en, this message translates to:
  /// **'No models found'**
  String get noModelsFound;

  /// No description provided for @modelDetectFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t reach that provider. Check the URL and API key.'**
  String get modelDetectFailed;

  /// No description provided for @selectModel.
  ///
  /// In en, this message translates to:
  /// **'Select Model'**
  String get selectModel;

  /// No description provided for @data.
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get data;

  /// No description provided for @tutorial.
  ///
  /// In en, this message translates to:
  /// **'Tutorial'**
  String get tutorial;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @deleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted'**
  String get deleted;

  /// No description provided for @deletedOn.
  ///
  /// In en, this message translates to:
  /// **'Deleted on {date}'**
  String deletedOn(String date);

  /// No description provided for @snoozedFor.
  ///
  /// In en, this message translates to:
  /// **'Snoozed for {duration}'**
  String snoozedFor(String duration);

  /// No description provided for @markComplete.
  ///
  /// In en, this message translates to:
  /// **'Mark Complete'**
  String get markComplete;

  /// No description provided for @snooze.
  ///
  /// In en, this message translates to:
  /// **'Snooze'**
  String get snooze;

  /// No description provided for @themeColor.
  ///
  /// In en, this message translates to:
  /// **'Theme Color'**
  String get themeColor;

  /// No description provided for @resetColor.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get resetColor;

  /// No description provided for @colorRed.
  ///
  /// In en, this message translates to:
  /// **'Red'**
  String get colorRed;

  /// No description provided for @colorAmber.
  ///
  /// In en, this message translates to:
  /// **'Amber'**
  String get colorAmber;

  /// No description provided for @colorGreen.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get colorGreen;

  /// No description provided for @colorBlue.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get colorBlue;

  /// No description provided for @colorPurple.
  ///
  /// In en, this message translates to:
  /// **'Purple'**
  String get colorPurple;

  /// No description provided for @colorPink.
  ///
  /// In en, this message translates to:
  /// **'Pink'**
  String get colorPink;

  /// No description provided for @colorGray.
  ///
  /// In en, this message translates to:
  /// **'Gray'**
  String get colorGray;

  /// No description provided for @colorTeal.
  ///
  /// In en, this message translates to:
  /// **'Teal'**
  String get colorTeal;

  /// No description provided for @colorOrange.
  ///
  /// In en, this message translates to:
  /// **'Orange'**
  String get colorOrange;

  /// No description provided for @colorIndigo.
  ///
  /// In en, this message translates to:
  /// **'Indigo'**
  String get colorIndigo;

  /// No description provided for @feedback.
  ///
  /// In en, this message translates to:
  /// **'Feedback'**
  String get feedback;

  /// No description provided for @feedbackHint.
  ///
  /// In en, this message translates to:
  /// **'Describe your feedback or bug report...'**
  String get feedbackHint;

  /// No description provided for @feedbackSubmit.
  ///
  /// In en, this message translates to:
  /// **'Submit Feedback'**
  String get feedbackSubmit;

  /// No description provided for @feedbackCopied.
  ///
  /// In en, this message translates to:
  /// **'Feedback copied to clipboard'**
  String get feedbackCopied;

  /// No description provided for @whatsNew.
  ///
  /// In en, this message translates to:
  /// **'What\'s New'**
  String get whatsNew;

  /// No description provided for @changelogDismiss.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get changelogDismiss;

  /// No description provided for @addEventShort.
  ///
  /// In en, this message translates to:
  /// **'Add Event'**
  String get addEventShort;

  /// No description provided for @addTodoShort.
  ///
  /// In en, this message translates to:
  /// **'Add Task'**
  String get addTodoShort;

  /// No description provided for @schedule.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get schedule;

  /// No description provided for @breakDown.
  ///
  /// In en, this message translates to:
  /// **'Break Down'**
  String get breakDown;

  /// No description provided for @eventReminder.
  ///
  /// In en, this message translates to:
  /// **'Event Reminder'**
  String get eventReminder;

  /// No description provided for @todoReminder.
  ///
  /// In en, this message translates to:
  /// **'Task Reminder'**
  String get todoReminder;

  /// No description provided for @snoozedReminder.
  ///
  /// In en, this message translates to:
  /// **'Snoozed reminder'**
  String get snoozedReminder;

  /// No description provided for @eventStartingSoon.
  ///
  /// In en, this message translates to:
  /// **'Event starting soon'**
  String get eventStartingSoon;

  /// No description provided for @taskDueSoon.
  ///
  /// In en, this message translates to:
  /// **'Task due soon'**
  String get taskDueSoon;

  /// No description provided for @addAttachment.
  ///
  /// In en, this message translates to:
  /// **'Add attachment'**
  String get addAttachment;

  /// No description provided for @openAttachment.
  ///
  /// In en, this message translates to:
  /// **'Open attachment'**
  String get openAttachment;

  /// No description provided for @attachmentLocalOnly.
  ///
  /// In en, this message translates to:
  /// **'Not uploaded'**
  String get attachmentLocalOnly;

  /// No description provided for @attachmentUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This attachment is not available on this device yet'**
  String get attachmentUnavailable;

  /// No description provided for @attachmentReady.
  ///
  /// In en, this message translates to:
  /// **'Attachment saved: {name}'**
  String attachmentReady(String name);

  /// No description provided for @attachmentFailed.
  ///
  /// In en, this message translates to:
  /// **'Attachment action failed'**
  String get attachmentFailed;

  /// No description provided for @editTag.
  ///
  /// In en, this message translates to:
  /// **'Edit Tag'**
  String get editTag;

  /// No description provided for @thirdPartyLicenses.
  ///
  /// In en, this message translates to:
  /// **'Third-Party Licenses'**
  String get thirdPartyLicenses;

  /// No description provided for @security.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get security;

  /// No description provided for @recurringDragDisabled.
  ///
  /// In en, this message translates to:
  /// **'Recurring events cannot be moved by drag'**
  String get recurringDragDisabled;

  /// No description provided for @eventMoved.
  ///
  /// In en, this message translates to:
  /// **'Event moved'**
  String get eventMoved;

  /// No description provided for @notificationPermission.
  ///
  /// In en, this message translates to:
  /// **'Notification permission'**
  String get notificationPermission;

  /// No description provided for @notificationPermissionDesc.
  ///
  /// In en, this message translates to:
  /// **'Allow DaySpark to send reminder notifications'**
  String get notificationPermissionDesc;

  /// No description provided for @notificationPermissionAsked.
  ///
  /// In en, this message translates to:
  /// **'Requested — change it in System Settings if nothing appears'**
  String get notificationPermissionAsked;

  /// No description provided for @systemAlarm.
  ///
  /// In en, this message translates to:
  /// **'System Alarm'**
  String get systemAlarm;

  /// No description provided for @systemAlarmDesc.
  ///
  /// In en, this message translates to:
  /// **'Play alarm sound for reminders'**
  String get systemAlarmDesc;

  /// No description provided for @exactAlarmTitle.
  ///
  /// In en, this message translates to:
  /// **'Exact alarm permission'**
  String get exactAlarmTitle;

  /// No description provided for @exactAlarmDesc.
  ///
  /// In en, this message translates to:
  /// **'Grant it so reminders fire at the exact time'**
  String get exactAlarmDesc;

  /// No description provided for @keyboardInput.
  ///
  /// In en, this message translates to:
  /// **'Keyboard input'**
  String get keyboardInput;

  /// No description provided for @timeHint.
  ///
  /// In en, this message translates to:
  /// **'HH:mm'**
  String get timeHint;

  /// No description provided for @aiParse.
  ///
  /// In en, this message translates to:
  /// **'AI parse'**
  String get aiParse;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'Follow System'**
  String get languageSystem;

  /// No description provided for @languageZh.
  ///
  /// In en, this message translates to:
  /// **'Chinese'**
  String get languageZh;

  /// No description provided for @languageEn.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEn;

  /// No description provided for @reminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get reminders;

  /// No description provided for @reminderBeforeMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count} min before'**
  String reminderBeforeMinutes(int count);

  /// No description provided for @reminderBeforeHours.
  ///
  /// In en, this message translates to:
  /// **'{count} hr before'**
  String reminderBeforeHours(int count);

  /// No description provided for @reminderBeforeDays.
  ///
  /// In en, this message translates to:
  /// **'{count} day before'**
  String reminderBeforeDays(int count);

  /// No description provided for @reminderRemoved.
  ///
  /// In en, this message translates to:
  /// **'Reminder removed'**
  String get reminderRemoved;

  /// No description provided for @addReminder.
  ///
  /// In en, this message translates to:
  /// **'Add Reminder'**
  String get addReminder;

  /// No description provided for @noReminders.
  ///
  /// In en, this message translates to:
  /// **'No reminders set'**
  String get noReminders;

  /// No description provided for @reminderTriggerTime.
  ///
  /// In en, this message translates to:
  /// **'Reminder Time'**
  String get reminderTriggerTime;

  /// No description provided for @reminder.
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get reminder;

  /// No description provided for @subtasks.
  ///
  /// In en, this message translates to:
  /// **'Subtasks'**
  String get subtasks;

  /// No description provided for @addSubtask.
  ///
  /// In en, this message translates to:
  /// **'Add subtask'**
  String get addSubtask;

  /// No description provided for @noSubtasks.
  ///
  /// In en, this message translates to:
  /// **'No subtasks'**
  String get noSubtasks;

  /// No description provided for @nMore.
  ///
  /// In en, this message translates to:
  /// **'+{count} more'**
  String nMore(int count);

  /// No description provided for @subtaskHint.
  ///
  /// In en, this message translates to:
  /// **'Subtask text'**
  String get subtaskHint;

  /// No description provided for @rateLimited.
  ///
  /// In en, this message translates to:
  /// **'Rate limited. Visit github.com/{repo}/releases to check manually.'**
  String rateLimited(String repo);

  /// No description provided for @connectionTimedOut.
  ///
  /// In en, this message translates to:
  /// **'Connection timed out. Check your network.'**
  String get connectionTimedOut;

  /// No description provided for @updateCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Update check failed. Visit github.com/{repo}/releases.'**
  String updateCheckFailed(String repo);

  /// No description provided for @gitHub.
  ///
  /// In en, this message translates to:
  /// **'GitHub'**
  String get gitHub;

  /// No description provided for @openTodoDetails.
  ///
  /// In en, this message translates to:
  /// **'Open task details'**
  String get openTodoDetails;

  /// No description provided for @highPriority.
  ///
  /// In en, this message translates to:
  /// **'High priority'**
  String get highPriority;

  /// No description provided for @mediumPriority.
  ///
  /// In en, this message translates to:
  /// **'Medium priority'**
  String get mediumPriority;

  /// No description provided for @markIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Mark incomplete'**
  String get markIncomplete;

  /// No description provided for @tagWith.
  ///
  /// In en, this message translates to:
  /// **'Tag: {name}'**
  String tagWith(String name);

  /// No description provided for @openEventDetails.
  ///
  /// In en, this message translates to:
  /// **'Open event details'**
  String get openEventDetails;

  /// No description provided for @previousPeriod.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get previousPeriod;

  /// No description provided for @nextPeriod.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get nextPeriod;

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Sync'**
  String get account;

  /// No description provided for @serverUrl.
  ///
  /// In en, this message translates to:
  /// **'Sync server'**
  String get serverUrl;

  /// No description provided for @serverUrlInvalid.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid http(s) URL'**
  String get serverUrlInvalid;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @emailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email'**
  String get emailInvalid;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @passwordRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter a password'**
  String get passwordRequired;

  /// No description provided for @passwordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 8 characters'**
  String get passwordTooShort;

  /// No description provided for @login.
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get login;

  /// No description provided for @register.
  ///
  /// In en, this message translates to:
  /// **'Register'**
  String get register;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get logout;

  /// No description provided for @emailAlreadyRegistered.
  ///
  /// In en, this message translates to:
  /// **'Email already registered'**
  String get emailAlreadyRegistered;

  /// No description provided for @invalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'Invalid email or password'**
  String get invalidCredentials;

  /// No description provided for @authFailed.
  ///
  /// In en, this message translates to:
  /// **'Sign-in failed. Check the server address and try again.'**
  String get authFailed;

  /// No description provided for @syncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get syncNow;

  /// No description provided for @syncTooltip.
  ///
  /// In en, this message translates to:
  /// **'Sync'**
  String get syncTooltip;

  /// No description provided for @syncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing...'**
  String get syncing;

  /// No description provided for @syncPulling.
  ///
  /// In en, this message translates to:
  /// **'Pulling...'**
  String get syncPulling;

  /// No description provided for @syncPhaseIdle.
  ///
  /// In en, this message translates to:
  /// **'Idle'**
  String get syncPhaseIdle;

  /// No description provided for @syncPhaseError.
  ///
  /// In en, this message translates to:
  /// **'Sync error'**
  String get syncPhaseError;

  /// No description provided for @signInAgain.
  ///
  /// In en, this message translates to:
  /// **'Sign in again'**
  String get signInAgain;

  /// No description provided for @reauthBody.
  ///
  /// In en, this message translates to:
  /// **'Your changes are saved on this device. Sign in again to keep syncing.'**
  String get reauthBody;

  /// No description provided for @synced.
  ///
  /// In en, this message translates to:
  /// **'Synced'**
  String get synced;

  /// No description provided for @accountSignedIn.
  ///
  /// In en, this message translates to:
  /// **'Signed in'**
  String get accountSignedIn;

  /// No description provided for @syncStatusLabel.
  ///
  /// In en, this message translates to:
  /// **'Sync status'**
  String get syncStatusLabel;

  /// No description provided for @offlineShort.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get offlineShort;

  /// No description provided for @syncOfflinePending.
  ///
  /// In en, this message translates to:
  /// **'Offline — changes saved locally'**
  String get syncOfflinePending;

  /// No description provided for @syncActionRequired.
  ///
  /// In en, this message translates to:
  /// **'Action required — sign in again'**
  String get syncActionRequired;

  /// No description provided for @syncActionRejected.
  ///
  /// In en, this message translates to:
  /// **'Action required'**
  String get syncActionRejected;

  /// No description provided for @lastSyncLabel.
  ///
  /// In en, this message translates to:
  /// **'Last Sync'**
  String get lastSyncLabel;

  /// No description provided for @neverSynced.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get neverSynced;

  /// No description provided for @lastSync.
  ///
  /// In en, this message translates to:
  /// **'Last sync: {time}'**
  String lastSync(String time);

  /// No description provided for @syncRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected: {codes}'**
  String syncRejected(String codes);

  /// No description provided for @justNow.
  ///
  /// In en, this message translates to:
  /// **'just now'**
  String get justNow;

  /// No description provided for @minutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{minutes}m ago'**
  String minutesAgo(int minutes);

  /// No description provided for @hoursAgo.
  ///
  /// In en, this message translates to:
  /// **'{hours}h ago'**
  String hoursAgo(int hours);

  /// No description provided for @sixThings.
  ///
  /// In en, this message translates to:
  /// **'Six Things'**
  String get sixThings;

  /// No description provided for @sixThingsDesc.
  ///
  /// In en, this message translates to:
  /// **'Cap today\'s list at six items with a More fold'**
  String get sixThingsDesc;

  /// No description provided for @moreItems.
  ///
  /// In en, this message translates to:
  /// **'More ({count})'**
  String moreItems(int count);

  /// No description provided for @collapseList.
  ///
  /// In en, this message translates to:
  /// **'Collapse'**
  String get collapseList;

  /// No description provided for @hideCompleted.
  ///
  /// In en, this message translates to:
  /// **'Hide completed'**
  String get hideCompleted;

  /// No description provided for @hideCompletedDesc.
  ///
  /// In en, this message translates to:
  /// **'Hide completed items from task lists'**
  String get hideCompletedDesc;

  /// No description provided for @advancedSettings.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get advancedSettings;

  /// No description provided for @emptySlotSemantics.
  ///
  /// In en, this message translates to:
  /// **'Empty time slot, activate to create an event'**
  String get emptySlotSemantics;

  /// No description provided for @emptyCalendarHint.
  ///
  /// In en, this message translates to:
  /// **'Tap an empty slot to create your first event'**
  String get emptyCalendarHint;

  /// No description provided for @holidayRestBadge.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get holidayRestBadge;

  /// No description provided for @holidayWorkBadge.
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get holidayWorkBadge;

  /// No description provided for @termLiChun.
  ///
  /// In en, this message translates to:
  /// **'Spring Begins'**
  String get termLiChun;

  /// No description provided for @termYuShui.
  ///
  /// In en, this message translates to:
  /// **'Rain Water'**
  String get termYuShui;

  /// No description provided for @termJingZhe.
  ///
  /// In en, this message translates to:
  /// **'Insects Waken'**
  String get termJingZhe;

  /// No description provided for @termChunFen.
  ///
  /// In en, this message translates to:
  /// **'Spring Equinox'**
  String get termChunFen;

  /// No description provided for @termQingMing.
  ///
  /// In en, this message translates to:
  /// **'Clear and Bright'**
  String get termQingMing;

  /// No description provided for @termGuYu.
  ///
  /// In en, this message translates to:
  /// **'Grain Rain'**
  String get termGuYu;

  /// No description provided for @termLiXia.
  ///
  /// In en, this message translates to:
  /// **'Summer Begins'**
  String get termLiXia;

  /// No description provided for @termXiaoMan.
  ///
  /// In en, this message translates to:
  /// **'Grain Full'**
  String get termXiaoMan;

  /// No description provided for @termMangZhong.
  ///
  /// In en, this message translates to:
  /// **'Grain in Ear'**
  String get termMangZhong;

  /// No description provided for @termXiaZhi.
  ///
  /// In en, this message translates to:
  /// **'Summer Solstice'**
  String get termXiaZhi;

  /// No description provided for @termXiaoShu.
  ///
  /// In en, this message translates to:
  /// **'Minor Heat'**
  String get termXiaoShu;

  /// No description provided for @termDaShu.
  ///
  /// In en, this message translates to:
  /// **'Major Heat'**
  String get termDaShu;

  /// No description provided for @termLiQiu.
  ///
  /// In en, this message translates to:
  /// **'Autumn Begins'**
  String get termLiQiu;

  /// No description provided for @termChuShu.
  ///
  /// In en, this message translates to:
  /// **'End of Heat'**
  String get termChuShu;

  /// No description provided for @termBaiLu.
  ///
  /// In en, this message translates to:
  /// **'White Dew'**
  String get termBaiLu;

  /// No description provided for @termQiuFen.
  ///
  /// In en, this message translates to:
  /// **'Autumn Equinox'**
  String get termQiuFen;

  /// No description provided for @termHanLu.
  ///
  /// In en, this message translates to:
  /// **'Cold Dew'**
  String get termHanLu;

  /// No description provided for @termShuangJiang.
  ///
  /// In en, this message translates to:
  /// **'Frost Descent'**
  String get termShuangJiang;

  /// No description provided for @termLiDong.
  ///
  /// In en, this message translates to:
  /// **'Winter Begins'**
  String get termLiDong;

  /// No description provided for @termXiaoXue.
  ///
  /// In en, this message translates to:
  /// **'Minor Snow'**
  String get termXiaoXue;

  /// No description provided for @termDaXue.
  ///
  /// In en, this message translates to:
  /// **'Major Snow'**
  String get termDaXue;

  /// No description provided for @termDongZhi.
  ///
  /// In en, this message translates to:
  /// **'Winter Solstice'**
  String get termDongZhi;

  /// No description provided for @termXiaoHan.
  ///
  /// In en, this message translates to:
  /// **'Minor Cold'**
  String get termXiaoHan;

  /// No description provided for @termDaHan.
  ///
  /// In en, this message translates to:
  /// **'Major Cold'**
  String get termDaHan;

  /// Search your calendar
  ///
  /// In en, this message translates to:
  /// **'Search your calendar'**
  String get searchEmptyTitle;

  /// Find events and todos by title or notes.
  ///
  /// In en, this message translates to:
  /// **'Find events and tasks by title, notes, location, tag or calendar.'**
  String get searchEmptyHint;

  /// From Unplanned
  ///
  /// In en, this message translates to:
  /// **'From Unplanned'**
  String get searchSuggestions;

  /// Deleted events and todos wait here until you remove them.
  ///
  /// In en, this message translates to:
  /// **'Deleted events and tasks wait here until you remove them.'**
  String get trashEmptyHint;

  /// Back to todos
  ///
  /// In en, this message translates to:
  /// **'Back to Tasks'**
  String get trashEmptyAction;

  /// Connect an AI provider
  ///
  /// In en, this message translates to:
  /// **'Connect an AI provider'**
  String get aichatNoKeyTitle;

  /// DaySpark uses your own API key. Add one in Settings → AI assistant, then come back.
  ///
  /// In en, this message translates to:
  /// **'DaySpark uses your own API key. Add one in Settings → AI assistant, then come back.'**
  String get aichatNoKeyHint;

  /// Open AI settings
  ///
  /// In en, this message translates to:
  /// **'Open AI settings'**
  String get aichatSetupKey;

  /// Create a tag
  ///
  /// In en, this message translates to:
  /// **'Create a tag'**
  String get tagsEmptyAction;

  /// Tags group your todos so you can filter by area.
  ///
  /// In en, this message translates to:
  /// **'Tags group your tasks so you can filter by area.'**
  String get tagEmptyHint;

  /// No description provided for @connectedDevices.
  ///
  /// In en, this message translates to:
  /// **'Connected devices'**
  String get connectedDevices;

  /// No description provided for @devicesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No devices have reported in yet.'**
  String get devicesEmpty;

  /// No description provided for @deviceUnknownName.
  ///
  /// In en, this message translates to:
  /// **'Unnamed device'**
  String get deviceUnknownName;

  /// No description provided for @deviceLastSeen.
  ///
  /// In en, this message translates to:
  /// **'Last active {time}'**
  String deviceLastSeen(String time);

  /// No description provided for @devicesLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the device list'**
  String get devicesLoadFailed;

  /// No description provided for @taskAllocations.
  ///
  /// In en, this message translates to:
  /// **'Scheduled time'**
  String get taskAllocations;

  /// No description provided for @addTaskAllocation.
  ///
  /// In en, this message translates to:
  /// **'Schedule time'**
  String get addTaskAllocation;

  /// No description provided for @noTaskAllocations.
  ///
  /// In en, this message translates to:
  /// **'No scheduled time'**
  String get noTaskAllocations;

  /// No description provided for @cancelTaskAllocation.
  ///
  /// In en, this message translates to:
  /// **'Cancel schedule'**
  String get cancelTaskAllocation;

  /// No description provided for @cancelledTaskAllocation.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get cancelledTaskAllocation;

  /// No description provided for @scheduleTodo.
  ///
  /// In en, this message translates to:
  /// **'Schedule Task'**
  String get scheduleTodo;

  /// No description provided for @scheduleTodoDesc.
  ///
  /// In en, this message translates to:
  /// **'Give an existing task a time here'**
  String get scheduleTodoDesc;

  /// No description provided for @createEventOption.
  ///
  /// In en, this message translates to:
  /// **'New Event'**
  String get createEventOption;

  /// No description provided for @createEventDesc.
  ///
  /// In en, this message translates to:
  /// **'Add an event at this time'**
  String get createEventDesc;

  /// No description provided for @selectTodoToSchedule.
  ///
  /// In en, this message translates to:
  /// **'Select a Task to Schedule'**
  String get selectTodoToSchedule;

  /// No description provided for @noSchedulableTodos.
  ///
  /// In en, this message translates to:
  /// **'No pending tasks available to schedule'**
  String get noSchedulableTodos;

  /// No description provided for @action.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get action;

  /// No description provided for @scheduledSection.
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get scheduledSection;

  /// No description provided for @dueTodaySection.
  ///
  /// In en, this message translates to:
  /// **'Due today'**
  String get dueTodaySection;

  /// No description provided for @unplannedInbox.
  ///
  /// In en, this message translates to:
  /// **'Unplanned'**
  String get unplannedInbox;

  /// No description provided for @unplannedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} unplanned'**
  String unplannedCount(int count);

  /// No description provided for @unplannedWeakCount.
  ///
  /// In en, this message translates to:
  /// **'{count} unplanned todos left'**
  String unplannedWeakCount(int count);

  /// No description provided for @unplannedWeakGoToday.
  ///
  /// In en, this message translates to:
  /// **'Pick one for today'**
  String get unplannedWeakGoToday;

  /// No description provided for @unplannedWeakGo.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get unplannedWeakGo;

  /// No description provided for @todayTimeline.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Schedule'**
  String get todayTimeline;

  /// No description provided for @emptyActionHint.
  ///
  /// In en, this message translates to:
  /// **'No events, scheduled tasks, or deadlines for today.'**
  String get emptyActionHint;

  /// No description provided for @scheduledTodoSuccess.
  ///
  /// In en, this message translates to:
  /// **'Scheduled: {summary}'**
  String scheduledTodoSuccess(String summary);

  /// No description provided for @deadlinePrefix.
  ///
  /// In en, this message translates to:
  /// **'Deadline: {date}'**
  String deadlinePrefix(String date);

  /// No description provided for @deadlineToday.
  ///
  /// In en, this message translates to:
  /// **'Due today'**
  String get deadlineToday;

  /// No description provided for @eventLabel.
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get eventLabel;

  /// No description provided for @completedTodaySection.
  ///
  /// In en, this message translates to:
  /// **'Completed Today'**
  String get completedTodaySection;

  /// No description provided for @recurringNeedConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Recurring tasks need confirmation'**
  String get recurringNeedConfirmation;

  /// No description provided for @recurringNeedConfirmationCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 recurring task needs confirmation} other{{count} recurring tasks need confirmation}}'**
  String recurringNeedConfirmationCount(int count);

  /// No description provided for @earlierMissed.
  ///
  /// In en, this message translates to:
  /// **'Earlier missed…'**
  String get earlierMissed;

  /// No description provided for @earlierHistory.
  ///
  /// In en, this message translates to:
  /// **'Earlier history…'**
  String get earlierHistory;

  /// No description provided for @todayTasks.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Tasks'**
  String get todayTasks;

  /// No description provided for @missed.
  ///
  /// In en, this message translates to:
  /// **'Missed'**
  String get missed;

  /// No description provided for @missedTimes.
  ///
  /// In en, this message translates to:
  /// **'Missed {count} times'**
  String missedTimes(int count);

  /// No description provided for @missedOccurrences.
  ///
  /// In en, this message translates to:
  /// **'Missed {count}'**
  String missedOccurrences(int count);

  /// No description provided for @recurringTask.
  ///
  /// In en, this message translates to:
  /// **'Recurring'**
  String get recurringTask;

  /// No description provided for @actionNow.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get actionNow;

  /// No description provided for @actionDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get actionDetails;

  /// No description provided for @calendarDeadlineLane.
  ///
  /// In en, this message translates to:
  /// **'Deadlines'**
  String get calendarDeadlineLane;

  /// No description provided for @calendarLegendEvent.
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get calendarLegendEvent;

  /// No description provided for @calendarLegendAllocation.
  ///
  /// In en, this message translates to:
  /// **'Scheduled time'**
  String get calendarLegendAllocation;

  /// No description provided for @actionAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get actionAll;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @todoDetails.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get todoDetails;

  /// No description provided for @eventDetails.
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get eventDetails;

  /// No description provided for @deadline.
  ///
  /// In en, this message translates to:
  /// **'Deadline'**
  String get deadline;

  /// No description provided for @deadlineTime.
  ///
  /// In en, this message translates to:
  /// **'Deadline time'**
  String get deadlineTime;

  /// No description provided for @executionSchedule.
  ///
  /// In en, this message translates to:
  /// **'Planned time'**
  String get executionSchedule;

  /// No description provided for @addExecution.
  ///
  /// In en, this message translates to:
  /// **'Add execution time'**
  String get addExecution;

  /// No description provided for @notScheduled.
  ///
  /// In en, this message translates to:
  /// **'Not scheduled'**
  String get notScheduled;

  /// No description provided for @execution.
  ///
  /// In en, this message translates to:
  /// **'Execution'**
  String get execution;

  /// No description provided for @repeat.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get repeat;

  /// No description provided for @repeatOn.
  ///
  /// In en, this message translates to:
  /// **'Repeating'**
  String get repeatOn;

  /// No description provided for @repeatAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Repeat options'**
  String get repeatAdvanced;

  /// No description provided for @seriesTimeZoneShort.
  ///
  /// In en, this message translates to:
  /// **'Time zone for all repeats'**
  String get seriesTimeZoneShort;

  /// No description provided for @startsAtHint.
  ///
  /// In en, this message translates to:
  /// **'Earliest day this can be done'**
  String get startsAtHint;

  /// No description provided for @noDeadline.
  ///
  /// In en, this message translates to:
  /// **'No deadline'**
  String get noDeadline;

  /// No description provided for @setDeadline.
  ///
  /// In en, this message translates to:
  /// **'Set deadline'**
  String get setDeadline;

  /// No description provided for @scheduleNow.
  ///
  /// In en, this message translates to:
  /// **'Schedule now'**
  String get scheduleNow;

  /// No description provided for @actionNothingNow.
  ///
  /// In en, this message translates to:
  /// **'Nothing needs you right now'**
  String get actionNothingNow;

  /// No description provided for @actionNothingNowHint.
  ///
  /// In en, this message translates to:
  /// **'Upcoming events and deadlines will show up here on the day.'**
  String get actionNothingNowHint;

  /// No description provided for @actionEmptyDay.
  ///
  /// In en, this message translates to:
  /// **'Nothing scheduled yet'**
  String get actionEmptyDay;

  /// No description provided for @nowNothingRunning.
  ///
  /// In en, this message translates to:
  /// **'Nothing running right now'**
  String get nowNothingRunning;

  /// No description provided for @recurringNeedsRepair.
  ///
  /// In en, this message translates to:
  /// **'Some repeating tasks need a one-time fix'**
  String get recurringNeedsRepair;

  /// No description provided for @recurringNeedsRepairHint.
  ///
  /// In en, this message translates to:
  /// **'These were imported without a time zone. Open one to confirm when it repeats.'**
  String get recurringNeedsRepairHint;

  /// No description provided for @recurringBroken.
  ///
  /// In en, this message translates to:
  /// **'A repeating task cannot be calculated'**
  String get recurringBroken;

  /// No description provided for @recurringBrokenHint.
  ///
  /// In en, this message translates to:
  /// **'Its repeat rule is no longer valid. Open it to set a new one.'**
  String get recurringBrokenHint;

  /// No description provided for @untilTime.
  ///
  /// In en, this message translates to:
  /// **'until {time}'**
  String untilTime(String time);

  /// No description provided for @laterToday.
  ///
  /// In en, this message translates to:
  /// **'Next up'**
  String get laterToday;

  /// No description provided for @nothingScheduled.
  ///
  /// In en, this message translates to:
  /// **'Nothing scheduled'**
  String get nothingScheduled;

  /// No description provided for @minutesShort.
  ///
  /// In en, this message translates to:
  /// **'{count} min'**
  String minutesShort(Object count);

  /// No description provided for @hoursShort.
  ///
  /// In en, this message translates to:
  /// **'{count} h'**
  String hoursShort(Object count);

  /// No description provided for @repeatNever.
  ///
  /// In en, this message translates to:
  /// **'Does not repeat'**
  String get repeatNever;

  /// No description provided for @repeatDaily.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get repeatDaily;

  /// No description provided for @repeatWeekly.
  ///
  /// In en, this message translates to:
  /// **'Every week'**
  String get repeatWeekly;

  /// No description provided for @repeatMonthly.
  ///
  /// In en, this message translates to:
  /// **'Every month'**
  String get repeatMonthly;

  /// No description provided for @repeatYearly.
  ///
  /// In en, this message translates to:
  /// **'Every year'**
  String get repeatYearly;

  /// No description provided for @repeatCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom repeat…'**
  String get repeatCustom;

  /// No description provided for @repeatEndsNever.
  ///
  /// In en, this message translates to:
  /// **'No end date'**
  String get repeatEndsNever;

  /// No description provided for @repeatEndsOn.
  ///
  /// In en, this message translates to:
  /// **'Ends on {date}'**
  String repeatEndsOn(Object date);

  /// No description provided for @repeatEndsAfter.
  ///
  /// In en, this message translates to:
  /// **'Ends after {count} times'**
  String repeatEndsAfter(Object count);

  /// No description provided for @repeatEveryN.
  ///
  /// In en, this message translates to:
  /// **'Every {count} {unit}'**
  String repeatEveryN(Object count, Object unit);

  /// No description provided for @repeatEveryNDays.
  ///
  /// In en, this message translates to:
  /// **'Every {count} days'**
  String repeatEveryNDays(Object count);

  /// No description provided for @repeatEveryNWeeks.
  ///
  /// In en, this message translates to:
  /// **'Every {count} weeks'**
  String repeatEveryNWeeks(Object count);

  /// No description provided for @repeatEveryNMonths.
  ///
  /// In en, this message translates to:
  /// **'Every {count} months'**
  String repeatEveryNMonths(Object count);

  /// No description provided for @repeatEveryNYears.
  ///
  /// In en, this message translates to:
  /// **'Every {count} years'**
  String repeatEveryNYears(Object count);

  /// No description provided for @eventDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get eventDuration;

  /// No description provided for @durationAllDay.
  ///
  /// In en, this message translates to:
  /// **'All day'**
  String get durationAllDay;

  /// No description provided for @executionBlock.
  ///
  /// In en, this message translates to:
  /// **'Block'**
  String get executionBlock;

  /// No description provided for @executionWhen.
  ///
  /// In en, this message translates to:
  /// **'When'**
  String get executionWhen;

  /// No description provided for @startTime.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get startTime;

  /// No description provided for @endTime.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get endTime;

  /// No description provided for @repeatNeedsDate.
  ///
  /// In en, this message translates to:
  /// **'Give it a date first, then it can repeat.'**
  String get repeatNeedsDate;

  /// No description provided for @recurringSeriesNoticeShort.
  ///
  /// In en, this message translates to:
  /// **'This repeats. Edits apply to every occurrence.'**
  String get recurringSeriesNoticeShort;

  /// No description provided for @actionFailedRetry.
  ///
  /// In en, this message translates to:
  /// **'That didn\'t work. Please try again.'**
  String get actionFailedRetry;

  /// No description provided for @discardChanges.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get discardChanges;

  /// No description provided for @discardChangesBody.
  ///
  /// In en, this message translates to:
  /// **'Your edits to this item haven\'t been saved.'**
  String get discardChangesBody;

  /// No description provided for @keepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get keepEditing;

  /// No description provided for @discard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discard;

  /// No description provided for @clearDeadline.
  ///
  /// In en, this message translates to:
  /// **'Clear deadline'**
  String get clearDeadline;

  /// No description provided for @cancelSchedule.
  ///
  /// In en, this message translates to:
  /// **'Cancel scheduled time'**
  String get cancelSchedule;

  /// No description provided for @removeReminder.
  ///
  /// In en, this message translates to:
  /// **'Remove reminder'**
  String get removeReminder;

  /// No description provided for @removeAttachment.
  ///
  /// In en, this message translates to:
  /// **'Remove attachment'**
  String get removeAttachment;

  /// No description provided for @removeSubtask.
  ///
  /// In en, this message translates to:
  /// **'Remove subtask'**
  String get removeSubtask;

  /// No description provided for @duration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get duration;

  /// No description provided for @lengthLabel.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get lengthLabel;

  /// No description provided for @searchFailed.
  ///
  /// In en, this message translates to:
  /// **'Search failed. Please try again.'**
  String get searchFailed;

  /// No description provided for @scheduledTimeLower.
  ///
  /// In en, this message translates to:
  /// **'Planned time'**
  String get scheduledTimeLower;

  /// No description provided for @executionRow.
  ///
  /// In en, this message translates to:
  /// **'Planned time'**
  String get executionRow;

  /// No description provided for @deadlineRow.
  ///
  /// In en, this message translates to:
  /// **'Deadline'**
  String get deadlineRow;

  /// No description provided for @remindOnTime.
  ///
  /// In en, this message translates to:
  /// **'On time'**
  String get remindOnTime;

  /// No description provided for @remindMinutesBefore.
  ///
  /// In en, this message translates to:
  /// **'{count} min before'**
  String remindMinutesBefore(int count);

  /// No description provided for @remindHoursBefore.
  ///
  /// In en, this message translates to:
  /// **'{count} h before'**
  String remindHoursBefore(int count);

  /// No description provided for @remindDaysBefore.
  ///
  /// In en, this message translates to:
  /// **'{count} day(s) before'**
  String remindDaysBefore(int count);

  /// No description provided for @remindCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom time'**
  String get remindCustom;

  /// No description provided for @reminderNeedsAnchor.
  ///
  /// In en, this message translates to:
  /// **'Set a deadline or start time first, then reminders can be relative to it.'**
  String get reminderNeedsAnchor;

  /// No description provided for @actionEarlierToday.
  ///
  /// In en, this message translates to:
  /// **'Earlier today'**
  String get actionEarlierToday;

  /// No description provided for @createTodoAndSchedule.
  ///
  /// In en, this message translates to:
  /// **'New & schedule'**
  String get createTodoAndSchedule;

  /// No description provided for @calendarHasContents.
  ///
  /// In en, this message translates to:
  /// **'This calendar holds {events} events and {todos} tasks.'**
  String calendarHasContents(int events, int todos);

  /// No description provided for @moveContentsTo.
  ///
  /// In en, this message translates to:
  /// **'Move them to'**
  String get moveContentsTo;

  /// No description provided for @deleteCalendarAndContents.
  ///
  /// In en, this message translates to:
  /// **'Delete them with the calendar'**
  String get deleteCalendarAndContents;

  /// No description provided for @importTo.
  ///
  /// In en, this message translates to:
  /// **'Import into'**
  String get importTo;

  /// No description provided for @nothingToExport.
  ///
  /// In en, this message translates to:
  /// **'Nothing to export yet'**
  String get nothingToExport;

  /// No description provided for @exportAllCalendars.
  ///
  /// In en, this message translates to:
  /// **'Export all calendars'**
  String get exportAllCalendars;

  /// No description provided for @accountLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your account.'**
  String get accountLoadFailed;

  /// No description provided for @copyFeedback.
  ///
  /// In en, this message translates to:
  /// **'Copy feedback'**
  String get copyFeedback;

  /// No description provided for @submitOnGitHub.
  ///
  /// In en, this message translates to:
  /// **'Submit on GitHub'**
  String get submitOnGitHub;

  /// No description provided for @clearChatAction.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearChatAction;

  /// No description provided for @clearChatConfirm.
  ///
  /// In en, this message translates to:
  /// **'Clear this conversation? It can\'t be restored.'**
  String get clearChatConfirm;

  /// No description provided for @couldNotOpenLink.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open that link.'**
  String get couldNotOpenLink;

  /// No description provided for @invalidTimeRange.
  ///
  /// In en, this message translates to:
  /// **'The end has to come after the start.'**
  String get invalidTimeRange;

  /// No description provided for @deleteThisOccurrence.
  ///
  /// In en, this message translates to:
  /// **'This occurrence only'**
  String get deleteThisOccurrence;

  /// No description provided for @deleteWholeSeries.
  ///
  /// In en, this message translates to:
  /// **'The whole series'**
  String get deleteWholeSeries;

  /// No description provided for @deleteScopeTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete which?'**
  String get deleteScopeTitle;

  /// No description provided for @editOccurrenceNotice.
  ///
  /// In en, this message translates to:
  /// **'You\'re editing one occurrence of a repeating event.'**
  String get editOccurrenceNotice;

  /// No description provided for @repeatUntil.
  ///
  /// In en, this message translates to:
  /// **'until {date}'**
  String repeatUntil(String date);

  /// No description provided for @repeatEveryNWeekdays.
  ///
  /// In en, this message translates to:
  /// **'Every {interval} weeks on {days}'**
  String repeatEveryNWeekdays(String days, int interval);

  /// No description provided for @repeatOnDays.
  ///
  /// In en, this message translates to:
  /// **'Every week on {days}'**
  String repeatOnDays(String days);

  /// No description provided for @repeatMonthlyOnDay.
  ///
  /// In en, this message translates to:
  /// **'Every month on day {day}'**
  String repeatMonthlyOnDay(int day);

  /// No description provided for @goneFromHere.
  ///
  /// In en, this message translates to:
  /// **'This item is no longer here.'**
  String get goneFromHere;

  /// No description provided for @createTodoAndScheduleDesc.
  ///
  /// In en, this message translates to:
  /// **'Start a task and place it in this slot'**
  String get createTodoAndScheduleDesc;

  /// No description provided for @tagNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Tag name is required.'**
  String get tagNameRequired;

  /// No description provided for @tagNameTooLong.
  ///
  /// In en, this message translates to:
  /// **'Tag names can be at most {count} characters.'**
  String tagNameTooLong(int count);

  /// No description provided for @tagDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Remove the tag \"{name}\"? It will be removed from every task that uses it.'**
  String tagDeleteBody(String name);

  /// No description provided for @tagDuplicate.
  ///
  /// In en, this message translates to:
  /// **'A tag with that name already exists.'**
  String get tagDuplicate;

  /// No description provided for @calendarNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Calendar name is required.'**
  String get calendarNameRequired;

  /// No description provided for @signOutConfirm.
  ///
  /// In en, this message translates to:
  /// **'Log out?'**
  String get signOutConfirm;

  /// No description provided for @signOutBody.
  ///
  /// In en, this message translates to:
  /// **'Your data stays on this device. Syncing stops until you log in again.'**
  String get signOutBody;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get signOut;

  /// No description provided for @newTodoAction.
  ///
  /// In en, this message translates to:
  /// **'+ Task'**
  String get newTodoAction;

  /// No description provided for @newEventAction.
  ///
  /// In en, this message translates to:
  /// **'+ Event'**
  String get newEventAction;

  /// No description provided for @syncExplanation.
  ///
  /// In en, this message translates to:
  /// **'Sync calendars and tasks across your devices through your self-hosted DaySpark Sync Server.'**
  String get syncExplanation;

  /// No description provided for @calendarField.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get calendarField;

  /// No description provided for @calendarExplanation.
  ///
  /// In en, this message translates to:
  /// **'Calendars group and color events and tasks. To place a task on the timeline, use Planned time.'**
  String get calendarExplanation;

  /// No description provided for @sectionTask.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get sectionTask;

  /// No description provided for @sectionTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get sectionTime;

  /// No description provided for @sectionReminder.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get sectionReminder;

  /// No description provided for @sectionOrganize.
  ///
  /// In en, this message translates to:
  /// **'Organize'**
  String get sectionOrganize;

  /// No description provided for @sectionContent.
  ///
  /// In en, this message translates to:
  /// **'Content'**
  String get sectionContent;

  /// No description provided for @dataExchange.
  ///
  /// In en, this message translates to:
  /// **'Calendar data exchange'**
  String get dataExchange;

  /// No description provided for @daysparkBackup.
  ///
  /// In en, this message translates to:
  /// **'DaySpark backup'**
  String get daysparkBackup;

  /// No description provided for @importIcs.
  ///
  /// In en, this message translates to:
  /// **'Import .ics'**
  String get importIcs;

  /// No description provided for @exportIcs.
  ///
  /// In en, this message translates to:
  /// **'Export .ics'**
  String get exportIcs;

  /// No description provided for @displayOptions.
  ///
  /// In en, this message translates to:
  /// **'Display'**
  String get displayOptions;

  /// No description provided for @aiConfigured.
  ///
  /// In en, this message translates to:
  /// **'Configured'**
  String get aiConfigured;

  /// No description provided for @aiNotConfiguredShort.
  ///
  /// In en, this message translates to:
  /// **'Not configured'**
  String get aiNotConfiguredShort;

  /// No description provided for @defaultCalendarName.
  ///
  /// In en, this message translates to:
  /// **'Personal'**
  String get defaultCalendarName;

  /// No description provided for @quickAddTodo.
  ///
  /// In en, this message translates to:
  /// **'Add task'**
  String get quickAddTodo;

  /// No description provided for @quickCreateHint.
  ///
  /// In en, this message translates to:
  /// **'Task title'**
  String get quickCreateHint;

  /// No description provided for @moreOptions.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get moreOptions;

  /// No description provided for @lessOptions.
  ///
  /// In en, this message translates to:
  /// **'Less'**
  String get lessOptions;

  /// No description provided for @addTime.
  ///
  /// In en, this message translates to:
  /// **'Add time'**
  String get addTime;

  /// No description provided for @remindNone.
  ///
  /// In en, this message translates to:
  /// **'No reminder'**
  String get remindNone;

  /// No description provided for @notes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get notes;

  /// No description provided for @notesHint.
  ///
  /// In en, this message translates to:
  /// **'Add notes'**
  String get notesHint;

  /// No description provided for @openFullForm.
  ///
  /// In en, this message translates to:
  /// **'Open full form'**
  String get openFullForm;

  /// No description provided for @moreSection.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get moreSection;

  /// No description provided for @inProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get inProgress;

  /// No description provided for @executingPlan.
  ///
  /// In en, this message translates to:
  /// **'Executing'**
  String get executingPlan;

  /// No description provided for @createCalendarFromPicker.
  ///
  /// In en, this message translates to:
  /// **'+ New calendar'**
  String get createCalendarFromPicker;

  /// No description provided for @byDate.
  ///
  /// In en, this message translates to:
  /// **'By date'**
  String get byDate;

  /// No description provided for @showCompleted.
  ///
  /// In en, this message translates to:
  /// **'Show completed'**
  String get showCompleted;

  /// No description provided for @filterAndDisplay.
  ///
  /// In en, this message translates to:
  /// **'Filter & display'**
  String get filterAndDisplay;

  /// No description provided for @clearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearFilters;

  /// No description provided for @allLabel.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get allLabel;

  /// No description provided for @unplannedViewEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No unplanned tasks'**
  String get unplannedViewEmptyTitle;

  /// No description provided for @unplannedViewEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Every task has a planned time. Switch to All Tasks to see everything.'**
  String get unplannedViewEmptyHint;

  /// No description provided for @todosSwitchMode.
  ///
  /// In en, this message translates to:
  /// **'Switch view'**
  String get todosSwitchMode;

  /// No description provided for @todosEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No tasks here'**
  String get todosEmptyTitle;

  /// No description provided for @todosEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Write down what you need to do, no need to decide when yet.'**
  String get todosEmptyHint;

  /// No description provided for @noPlannedExecution.
  ///
  /// In en, this message translates to:
  /// **'Not scheduled'**
  String get noPlannedExecution;

  /// No description provided for @unplannedRailHint.
  ///
  /// In en, this message translates to:
  /// **'Tasks without a planned time. Schedule one to give it a place in the day.'**
  String get unplannedRailHint;

  /// No description provided for @unplannedRailEmpty.
  ///
  /// In en, this message translates to:
  /// **'Everything is scheduled.'**
  String get unplannedRailEmpty;

  /// No description provided for @allScheduled.
  ///
  /// In en, this message translates to:
  /// **'everything scheduled'**
  String get allScheduled;

  /// No description provided for @selectTodoPaneTitle.
  ///
  /// In en, this message translates to:
  /// **'Select a task'**
  String get selectTodoPaneTitle;

  /// No description provided for @selectTodoPaneHint.
  ///
  /// In en, this message translates to:
  /// **'Choose a task on the left, or add one above.'**
  String get selectTodoPaneHint;

  /// No description provided for @filterCountLabel.
  ///
  /// In en, this message translates to:
  /// **'{count} filters'**
  String filterCountLabel(int count);

  /// No description provided for @todoAllContext.
  ///
  /// In en, this message translates to:
  /// **'{count} unfinished'**
  String todoAllContext(int count);

  /// No description provided for @calendarTags.
  ///
  /// In en, this message translates to:
  /// **'Calendar & tags'**
  String get calendarTags;

  /// No description provided for @other.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get other;

  /// No description provided for @capturePlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Capture · Enter files it unplanned'**
  String get capturePlaceholder;

  /// No description provided for @defaultCalendarBadge.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get defaultCalendarBadge;

  /// No description provided for @setDefaultCalendar.
  ///
  /// In en, this message translates to:
  /// **'Set as default calendar'**
  String get setDefaultCalendar;

  /// No description provided for @languageChinese.
  ///
  /// In en, this message translates to:
  /// **'Chinese'**
  String get languageChinese;

  /// No description provided for @notificationsPlatformDefault.
  ///
  /// In en, this message translates to:
  /// **'This platform uses the system notification settings; there are no extra in-app options.'**
  String get notificationsPlatformDefault;

  /// No description provided for @general.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get general;

  /// No description provided for @appearanceLabel.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearanceLabel;

  /// No description provided for @meTab.
  ///
  /// In en, this message translates to:
  /// **'Me'**
  String get meTab;

  /// No description provided for @accountAndServices.
  ///
  /// In en, this message translates to:
  /// **'Account & services'**
  String get accountAndServices;

  /// No description provided for @manageGroup.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get manageGroup;

  /// No description provided for @preferencesGroup.
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get preferencesGroup;

  /// No description provided for @dataAndAppGroup.
  ///
  /// In en, this message translates to:
  /// **'Data & app'**
  String get dataAndAppGroup;

  /// No description provided for @accountAndSync.
  ///
  /// In en, this message translates to:
  /// **'Account & Sync'**
  String get accountAndSync;

  /// No description provided for @composerBarHint.
  ///
  /// In en, this message translates to:
  /// **'Jot something down…'**
  String get composerBarHint;

  /// No description provided for @captureHintEnter.
  ///
  /// In en, this message translates to:
  /// **'⏎ Unplanned'**
  String get captureHintEnter;

  /// No description provided for @captureHintSubmit.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get captureHintSubmit;

  /// No description provided for @captureAddedToast.
  ///
  /// In en, this message translates to:
  /// **'Added to Unplanned · keep typing'**
  String get captureAddedToast;

  /// No description provided for @justAddedLabel.
  ///
  /// In en, this message translates to:
  /// **'Just added'**
  String get justAddedLabel;

  /// No description provided for @groupCountItems.
  ///
  /// In en, this message translates to:
  /// **'{count} items'**
  String groupCountItems(int count);

  /// No description provided for @expandRemaining.
  ///
  /// In en, this message translates to:
  /// **'{count} more · Show all'**
  String expandRemaining(int count);

  /// No description provided for @collapseLabel.
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get collapseLabel;

  /// No description provided for @sectionNow.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get sectionNow;

  /// No description provided for @sectionUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get sectionUpcoming;

  /// No description provided for @sectionDueToday.
  ///
  /// In en, this message translates to:
  /// **'Due today'**
  String get sectionDueToday;

  /// No description provided for @sectionOverdueLabel.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get sectionOverdueLabel;

  /// No description provided for @todayDueCount.
  ///
  /// In en, this message translates to:
  /// **'{count} due today'**
  String todayDueCount(int count);

  /// No description provided for @todayOverdueCount.
  ///
  /// In en, this message translates to:
  /// **'{count} overdue'**
  String todayOverdueCount(int count);

  /// No description provided for @activeNow.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get activeNow;

  /// No description provided for @startingNext.
  ///
  /// In en, this message translates to:
  /// **'Next up'**
  String get startingNext;

  /// No description provided for @nowClock.
  ///
  /// In en, this message translates to:
  /// **'Now {time}'**
  String nowClock(String time);

  /// No description provided for @planLabel.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get planLabel;

  /// No description provided for @scheduleAction.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get scheduleAction;

  /// No description provided for @noExecutionSlot.
  ///
  /// In en, this message translates to:
  /// **'No execution slot'**
  String get noExecutionSlot;

  /// No description provided for @plannedRangeLabel.
  ///
  /// In en, this message translates to:
  /// **'Planned {range}'**
  String plannedRangeLabel(String range);

  /// No description provided for @scheduledAtLabel.
  ///
  /// In en, this message translates to:
  /// **'Scheduled {when}'**
  String scheduledAtLabel(String when);

  /// No description provided for @plannedShortRangeLabel.
  ///
  /// In en, this message translates to:
  /// **'Plan {range}'**
  String plannedShortRangeLabel(String range);

  /// No description provided for @dueValueLabel.
  ///
  /// In en, this message translates to:
  /// **'Due {value}'**
  String dueValueLabel(String value);

  /// No description provided for @dueValueSuffix.
  ///
  /// In en, this message translates to:
  /// **'Due {value}'**
  String dueValueSuffix(String value);

  /// No description provided for @dueTodayTimeLabel.
  ///
  /// In en, this message translates to:
  /// **'Due today {time}'**
  String dueTodayTimeLabel(String time);

  /// No description provided for @allDayLabel.
  ///
  /// In en, this message translates to:
  /// **'All day'**
  String get allDayLabel;

  /// No description provided for @emptyTodayTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing scheduled today'**
  String get emptyTodayTitle;

  /// No description provided for @todayNeedsAttention.
  ///
  /// In en, this message translates to:
  /// **'Needs attention'**
  String get todayNeedsAttention;

  /// No description provided for @todaySchedule.
  ///
  /// In en, this message translates to:
  /// **'Today\'s time'**
  String get todaySchedule;

  /// No description provided for @nowEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'A blank stretch is part of the day.'**
  String get nowEmptyHint;

  /// No description provided for @emptyTodayHint.
  ///
  /// In en, this message translates to:
  /// **'Write it down anytime — Enter files it under Unplanned'**
  String get emptyTodayHint;

  /// No description provided for @emptyUnplannedTitle.
  ///
  /// In en, this message translates to:
  /// **'Unplanned is empty'**
  String get emptyUnplannedTitle;

  /// No description provided for @emptyUnplannedHint.
  ///
  /// In en, this message translates to:
  /// **'Capture one — Enter puts it here'**
  String get emptyUnplannedHint;

  /// No description provided for @emptyDateTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing is due this day'**
  String get emptyDateTitle;

  /// No description provided for @emptyDateHint.
  ///
  /// In en, this message translates to:
  /// **'Pick another day, or create a todo with a due date below'**
  String get emptyDateHint;

  /// No description provided for @allDueTodaySection.
  ///
  /// In en, this message translates to:
  /// **'Due today'**
  String get allDueTodaySection;

  /// No description provided for @allPastDueSection.
  ///
  /// In en, this message translates to:
  /// **'Past due'**
  String get allPastDueSection;

  /// No description provided for @allLaterSection.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get allLaterSection;

  /// No description provided for @allUnplannedNoDueSection.
  ///
  /// In en, this message translates to:
  /// **'No deadline'**
  String get allUnplannedNoDueSection;

  /// No description provided for @allCompletedSection.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get allCompletedSection;

  /// No description provided for @withDueUnplannedSection.
  ///
  /// In en, this message translates to:
  /// **'With a deadline · unplanned'**
  String get withDueUnplannedSection;

  /// No description provided for @noDueSection.
  ///
  /// In en, this message translates to:
  /// **'No deadline'**
  String get noDueSection;

  /// No description provided for @datePlannedSection.
  ///
  /// In en, this message translates to:
  /// **'Planned'**
  String get datePlannedSection;

  /// No description provided for @dateDueSection.
  ///
  /// In en, this message translates to:
  /// **'Deadline'**
  String get dateDueSection;

  /// No description provided for @dateEventsSection.
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get dateEventsSection;

  /// No description provided for @todoUnplannedContext.
  ///
  /// In en, this message translates to:
  /// **'{count} items · {withDue} with a deadline'**
  String todoUnplannedContext(int count, int withDue);

  /// No description provided for @todoAllSummary.
  ///
  /// In en, this message translates to:
  /// **'{count} items · {active} active'**
  String todoAllSummary(int count, int active);

  /// No description provided for @byDateTitle.
  ///
  /// In en, this message translates to:
  /// **'By date'**
  String get byDateTitle;

  /// No description provided for @byDateContext.
  ///
  /// In en, this message translates to:
  /// **'Todos · shares its date with Calendar'**
  String get byDateContext;

  /// No description provided for @planThisDay.
  ///
  /// In en, this message translates to:
  /// **'Plan this day'**
  String get planThisDay;

  /// No description provided for @planToDate.
  ///
  /// In en, this message translates to:
  /// **'Plan to {date}'**
  String planToDate(String date);

  /// No description provided for @inDaysCount.
  ///
  /// In en, this message translates to:
  /// **'In {count} days'**
  String inDaysCount(int count);

  /// No description provided for @daysAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day ago} other{{count} days ago}}'**
  String daysAgo(int count);

  /// No description provided for @yearMonthTitle.
  ///
  /// In en, this message translates to:
  /// **'{year} / {month}'**
  String yearMonthTitle(String year, String month);

  /// No description provided for @yearLabel.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get yearLabel;

  /// No description provided for @composerKindLabel.
  ///
  /// In en, this message translates to:
  /// **'Object type: task or event'**
  String get composerKindLabel;

  /// No description provided for @composerNeedTitle.
  ///
  /// In en, this message translates to:
  /// **'Write a title first'**
  String get composerNeedTitle;

  /// No description provided for @composerPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'What needs doing?'**
  String get composerPlaceholder;

  /// No description provided for @saveToUnplanned.
  ///
  /// In en, this message translates to:
  /// **'Save to Unplanned'**
  String get saveToUnplanned;

  /// No description provided for @savePlannedTo.
  ///
  /// In en, this message translates to:
  /// **'Plan for {date}'**
  String savePlannedTo(String date);

  /// No description provided for @saveWithDueDate.
  ///
  /// In en, this message translates to:
  /// **'Save (due {date})'**
  String saveWithDueDate(String date);

  /// No description provided for @composerHintAlloc.
  ///
  /// In en, this message translates to:
  /// **'This is a planned execution, not a deadline. Set the deadline separately.'**
  String get composerHintAlloc;

  /// No description provided for @composerEventEnterHint.
  ///
  /// In en, this message translates to:
  /// **'Enter creates the event'**
  String get composerEventEnterHint;

  /// No description provided for @composerTodoEnterHint.
  ///
  /// In en, this message translates to:
  /// **'Enter creates the task · fill the rest later'**
  String get composerTodoEnterHint;

  /// No description provided for @composerCreateTodo.
  ///
  /// In en, this message translates to:
  /// **'Create task'**
  String get composerCreateTodo;

  /// No description provided for @composerCreateEvent.
  ///
  /// In en, this message translates to:
  /// **'Create event'**
  String get composerCreateEvent;

  /// No description provided for @composerNoPriority.
  ///
  /// In en, this message translates to:
  /// **'No priority'**
  String get composerNoPriority;

  /// No description provided for @composerHintDue.
  ///
  /// In en, this message translates to:
  /// **'A deadline is the latest finish; a planned execution is when you chose to do it.'**
  String get composerHintDue;

  /// No description provided for @composerNoSlot.
  ///
  /// In en, this message translates to:
  /// **'No slot chosen'**
  String get composerNoSlot;

  /// No description provided for @composerCustomSlot.
  ///
  /// In en, this message translates to:
  /// **'Custom…'**
  String get composerCustomSlot;

  /// No description provided for @moreActions.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get moreActions;

  /// No description provided for @weekNumberLabel.
  ///
  /// In en, this message translates to:
  /// **'Week {week}'**
  String weekNumberLabel(int week);

  /// No description provided for @daySegmentLabel.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get daySegmentLabel;

  /// No description provided for @captureQuickAddLabel.
  ///
  /// In en, this message translates to:
  /// **'Capture'**
  String get captureQuickAddLabel;

  /// No description provided for @calendarTodayHint.
  ///
  /// In en, this message translates to:
  /// **'Go to today'**
  String get calendarTodayHint;

  /// No description provided for @unplannedGroupEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing unplanned'**
  String get unplannedGroupEmpty;

  /// No description provided for @pickDateHint.
  ///
  /// In en, this message translates to:
  /// **'Pick a date'**
  String get pickDateHint;

  /// No description provided for @moreItemsHint.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get moreItemsHint;

  /// No description provided for @startPlanning.
  ///
  /// In en, this message translates to:
  /// **'Plan it'**
  String get startPlanning;

  /// No description provided for @eventCountLabel.
  ///
  /// In en, this message translates to:
  /// **'{count}'**
  String eventCountLabel(int count);

  /// No description provided for @composerOptional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get composerOptional;

  /// No description provided for @composerMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get composerMore;

  /// No description provided for @composerDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get composerDetails;

  /// No description provided for @composerDraftRestored.
  ///
  /// In en, this message translates to:
  /// **'Unsaved draft restored'**
  String get composerDraftRestored;

  /// No description provided for @composerDiscardDraft.
  ///
  /// In en, this message translates to:
  /// **'Discard draft'**
  String get composerDiscardDraft;

  /// No description provided for @previousDay.
  ///
  /// In en, this message translates to:
  /// **'Previous day'**
  String get previousDay;

  /// No description provided for @nextDay.
  ///
  /// In en, this message translates to:
  /// **'Next day'**
  String get nextDay;

  /// No description provided for @undoOccurrence.
  ///
  /// In en, this message translates to:
  /// **'Undo · {label}'**
  String undoOccurrence(String label);

  /// No description provided for @backToNow.
  ///
  /// In en, this message translates to:
  /// **'Back to now'**
  String get backToNow;

  /// No description provided for @dawnQuiet.
  ///
  /// In en, this message translates to:
  /// **'{start}–{end} · quiet hours, nothing scheduled'**
  String dawnQuiet(String start, String end);

  /// No description provided for @slotRangeExistingEvent.
  ///
  /// In en, this message translates to:
  /// **'Existing event'**
  String get slotRangeExistingEvent;

  /// No description provided for @slotRangeDefaultEditable.
  ///
  /// In en, this message translates to:
  /// **'default, editable'**
  String get slotRangeDefaultEditable;

  /// No description provided for @slotEmptyCreateHint.
  ///
  /// In en, this message translates to:
  /// **'Nothing to schedule yet — create one and it lands in this slot.'**
  String get slotEmptyCreateHint;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {


  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en': return AppLocalizationsEn();
    case 'zh': return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.'
  );
}
