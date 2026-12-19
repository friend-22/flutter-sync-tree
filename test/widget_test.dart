import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_sync_tree/flutter_sync_tree.dart';

class _TestSyncLeaf extends SyncLeaf<List<int>> {
  _TestSyncLeaf({
    String key = 'testLeaf',
    Duration itemDelay = const Duration(milliseconds: 10),
  })  : _itemDelay = itemDelay,
        super(key: key);

  final Duration _itemDelay;

  @override
  int getTotalCount(List<int> data) => data.length;

  @override
  Future<void> performSync(
    List<int> data,
    OnSyncOperation onSyncOper,
  ) async {
    for (final _ in data) {
      await Future.delayed(_itemDelay);
      await onSyncOper(SyncSummary.add);
    }
  }
}

void main() {
  group('SyncLeaf - Bug Investigation', () {
    final _TestSyncLeaf leaf1 = _TestSyncLeaf(key: 'testLeaf1');
    late _TestSyncLeaf leaf2 = _TestSyncLeaf(
        key: 'testLeaf2', itemDelay: const Duration(milliseconds: 15));

    SyncComposite composite = SyncComposite(
      key: 'testComposite',
      primarySyncs: [leaf1, leaf2],
      lateSyncs: [],
    );

    setUp(() async {
      await composite.start();
    });

    tearDown(() async {
      await composite.dispose();
    });

    test('composite should emit complete after all children', () async {
      final completeEmitted = Completer<void>();

      composite.listen((status, origin) {
        if (status == SyncStatus.complete && origin.key == 'testComposite') {
          completeEmitted.complete();
        }
      });

      await leaf1.triggerSync([1, 2, 3]);
      await leaf2.triggerSync([1, 2, 3]);

      // ✅ complete이 emit될 때까지 기다림
      await completeEmitted.future.timeout(const Duration(seconds: 5));

      expect(composite.isCompleted, true);
    });

    // test('DEBUG: Empty data status emission', () async {
    //   final statuses = <SyncStatus>[];
    //
    //   leaf.listen((status, origin) {
    //     debugPrint('📩 Empty data - Status: $status');
    //     statuses.add(status);
    //   });
    //
    //   await leaf.triggerSync([]);
    //
    //   debugPrint('📊 Empty data statuses: $statuses');
    //   debugPrint('EMPTY DATA STATUSES: $statuses');
    //
    //   expect(statuses.isNotEmpty, true);
    // });
  });
}
