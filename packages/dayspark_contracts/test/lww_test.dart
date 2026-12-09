import 'package:dayspark_contracts/dayspark_contracts.dart';
import 'package:test/test.dart';

/// The field-merge and tombstone-vs-upsert ruling is the single arbitration
/// both transports use. These cases guard the shared copy directly so a
/// change here is exercised without going through the server or the client.
void main() {
  final sameSecond = DateTime.utc(2026, 9, 23, 10, 0, 0);

  group('decideTombstoneVsUpsert', () {
    test('same second: higher incoming opId wins', () {
      expect(
        decideTombstoneVsUpsert(
          recordServerTs: sameSecond,
          opTs: sameSecond,
          recordLastOpId: 'op-del',
          incomingOpId: 'op-upsert',
        ),
        TombstoneUpsertDecision.apply,
      );
    });

    test('same second: lower or equal incoming opId keeps the tombstone', () {
      expect(
        decideTombstoneVsUpsert(
          recordServerTs: sameSecond,
          opTs: sameSecond,
          recordLastOpId: 'op-upsert',
          incomingOpId: 'op-del',
        ),
        TombstoneUpsertDecision.conflict,
      );
      expect(
        decideTombstoneVsUpsert(
          recordServerTs: sameSecond,
          opTs: sameSecond,
          recordLastOpId: 'same',
          incomingOpId: 'same',
        ),
        TombstoneUpsertDecision.conflict,
      );
    });

    test('a later tombstone conflicts and an earlier one yields', () {
      expect(
        decideTombstoneVsUpsert(
          recordServerTs: sameSecond,
          opTs: sameSecond.subtract(const Duration(seconds: 1)),
          recordLastOpId: 'a',
          incomingOpId: 'z',
        ),
        TombstoneUpsertDecision.conflict,
      );
      expect(
        decideTombstoneVsUpsert(
          recordServerTs: sameSecond,
          opTs: sameSecond.add(const Duration(seconds: 1)),
          recordLastOpId: 'z',
          incomingOpId: 'a',
        ),
        TombstoneUpsertDecision.apply,
      );
    });

    test('sub-second precision is truncated before comparison', () {
      expect(
        decideTombstoneVsUpsert(
          recordServerTs: sameSecond.add(const Duration(milliseconds: 900)),
          opTs: sameSecond.add(const Duration(milliseconds: 100)),
          recordLastOpId: 'a',
          incomingOpId: 'b',
        ),
        TombstoneUpsertDecision.apply,
      );
    });
  });

  group('mergeFields', () {
    test('sets only the keys the op carries', () {
      expect(
        mergeFields({'summary': 'old', 'dueDate': 'x'}, {'summary': 'new'}),
        {'summary': 'new', 'dueDate': 'x'},
      );
    });

    test('a null field set keeps the current payload', () {
      expect(mergeFields({'summary': 'old'}, null), {'summary': 'old'});
    });
  });
}
