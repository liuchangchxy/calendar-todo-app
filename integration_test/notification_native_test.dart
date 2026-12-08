import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:dayspark/core/utils/platform_target.dart' as target;
import 'package:dayspark/infrastructure/platform/notification_service.dart';

/// Native acceptance for the real notification backend.
///
/// This runs the shipped [NotificationService] (flutter_local_notifications)
/// on the selected device — no fake, no seam. It verifies the two facts a unit
/// test cannot: that the platform accepts the slot and that the platform's own
/// pending list reports it back, then that cancelling removes it.
///
/// It deliberately does not assert *delivery* (a banner appearing), which needs
/// a human in front of the screen; the evidence document records that limit.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'the native plugin holds, reports and cancels a scheduled reminder slot',
    (tester) async {
      final service = NotificationService();
      await service.init();
      expect(
        service.supportsScheduling,
        isTrue,
        reason: 'the supported native targets must report a scheduler',
      );
      expect(target.isNativeMobile || target.isMacOS, isTrue);

      // A far-future slot so no banner fires during the run.
      final fireAt = DateTime.now().add(const Duration(days: 30));
      const id = 990001;
      await service.cancel(id);
      expect(
        (await service.pendingNotifications()).where((p) => p.id == id),
        isEmpty,
        reason: 'start from a clean slot',
      );

      await service.scheduleNotification(
        ScheduledNotification(
          id: id,
          fireAt: fireAt,
          title: 'DaySpark native check',
          body: 'scheduled through the real plugin',
          payload: NotificationPayload(
            parentType: 'todo',
            parentId: 1,
            reminderId: 1,
            kind: NotificationKind.series,
            fireAt: fireAt,
          ),
        ),
      );

      final pending = await service.pendingNotifications();
      final mine = pending.where((p) => p.id == id).toList();
      expect(
        mine,
        hasLength(1),
        reason: 'the platform pending list must report the scheduled slot',
      );
      expect(mine.single.payload?.reminderId, 1);
      expect(mine.single.payload?.kind, NotificationKind.series);

      await service.scheduleNotification(
        ScheduledNotification(
          id: id,
          fireAt: fireAt.add(const Duration(hours: 1)),
          title: 'DaySpark native check (replaced)',
          body: 'same slot, new instant',
          payload: NotificationPayload(
            parentType: 'todo',
            parentId: 1,
            reminderId: 1,
            kind: NotificationKind.series,
            fireAt: fireAt.add(const Duration(hours: 1)),
          ),
        ),
      );
      final replaced = (await service.pendingNotifications())
          .where((p) => p.id == id)
          .toList();
      expect(
        replaced,
        hasLength(1),
        reason: 're-scheduling one slot must replace it, not duplicate it',
      );

      await service.cancel(id);
      expect(
        (await service.pendingNotifications()).where((p) => p.id == id),
        isEmpty,
        reason: 'cancel must remove the slot from the platform pending list',
      );
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
