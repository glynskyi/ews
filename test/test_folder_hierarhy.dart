import 'package:ews/ComplexProperties/FolderId.dart';
import 'package:ews/Core/PropertySet.dart';
import 'package:ews/Enumerations/SyncFolderItemsScope.dart';
import 'package:ews/Enumerations/WellKnownFolderName.dart';
import 'package:ews/Sync/ChangeCollection.dart';
import 'package:ews/Sync/FolderChange.dart';
import 'package:ews/Sync/ItemChange.dart';
import 'package:test/test.dart';

import '_shared.dart';

void main() {
  test('syncs folder hierarhy', () async {
    final service = prepareExchangeService(primaryUserCredential);
    ChangeCollection<FolderChange> fcc = await service.SyncFolderHierarchy(
      FolderId.fromWellKnownFolder(WellKnownFolderName.Root),
      PropertySet.IdOnly,
      "",
    );
    print(fcc.SyncState);
  });

  test('syncs folder items', () async {
    final service = prepareExchangeService(primaryUserCredential);
    ChangeCollection<ItemChange>? icc = await service.SyncFolderItems(
      FolderId.fromWellKnownFolder(WellKnownFolderName.Inbox),
      PropertySet.FirstClassProperties,
      null,
      512,
      SyncFolderItemsScope.NormalItems,
      null,
    );
  });
}
