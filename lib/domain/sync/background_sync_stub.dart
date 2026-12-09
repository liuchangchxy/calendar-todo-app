import 'background_sync.dart';

/// Web fallback. Nothing here imports `dart:io` or `workmanager`, so the web
/// target keeps compiling; the app only relies on foreground resume sync
/// there (a closed tab cannot be woken).
BackgroundSyncScheduler createPlatformBackgroundSyncScheduler() =>
    const NoopBackgroundSyncScheduler();
