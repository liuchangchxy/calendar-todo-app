import 'background_sync.dart';
import 'background_sync_stub.dart'
    if (dart.library.io) 'background_sync_io.dart' as platform;

/// The scheduler for the current platform. Web (dart2js/dart2wasm) resolves
/// the stub; every `dart:io` target resolves the WorkManager implementation,
/// which itself returns the no-op off Android/iOS.
BackgroundSyncScheduler createPlatformBackgroundSyncScheduler() =>
    platform.createPlatformBackgroundSyncScheduler();
