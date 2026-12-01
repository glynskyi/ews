import 'package:ews/ews.dart';
import 'package:test/test.dart';

import '_shared.dart';

void main() {
  test('gets well known folders', () async {
    final service = prepareExchangeService(primaryUserCredential);
    await Folder.BindWithWellKnownFolder(service, WellKnownFolderName.Notes);
    await Folder.BindWithWellKnownFolder(service, WellKnownFolderName.Tasks);
    await Folder.BindWithWellKnownFolder(
      service,
      WellKnownFolderName.MsgFolderRoot,
    );
    await Folder.BindWithWellKnownFolder(service, WellKnownFolderName.Inbox);
    await Folder.BindWithWellKnownFolder(service, WellKnownFolderName.Calendar);
    await Folder.BindWithWellKnownFolder(service, WellKnownFolderName.Contacts);
  });

  test('creates a folder with unique name', () async {
    final service = prepareExchangeService(primaryUserCredential);
    final folder = Folder(service);
    folder.DisplayName = "test-${randomString()}";
    await folder.SaveWithWellKnownFolderName(WellKnownFolderName.Notes);

    await folder.Delete(DeleteMode.HardDelete);
  });

  test('creates a folder with duplicate name', () async {
    final service = prepareExchangeService(primaryUserCredential);
    final duplicateName = "test-${randomString()}";
    final firstFolder = Folder(service);
    firstFolder.DisplayName = duplicateName;
    await firstFolder.SaveWithWellKnownFolderName(WellKnownFolderName.Notes);

    final secondFolder = Folder(service);
    secondFolder.DisplayName = duplicateName;

    dynamic expectedException;
    try {
      await secondFolder.SaveWithWellKnownFolderName(WellKnownFolderName.Notes);
    } on ServiceResponseException catch (e) {
      expectedException = e;
    }
    expect(expectedException, TypeMatcher<ServiceResponseException>());

    await firstFolder.Delete(DeleteMode.HardDelete);
  });

  test('searchs folder', () async {
    final service = prepareExchangeService(primaryUserCredential);
    final view = FolderView.withPageSize(100);
    view.PropertySet = PropertySet.fromPropertySet(BasePropertySet.IdOnly);
    view.PropertySet!.Add(FolderSchema.DisplayName);
    SearchFilter searchFilter = IsGreaterThan.withPropertyAndValue(
      FolderSchema.TotalCount,
      0,
    );
    view.Traversal = FolderTraversal.Deep;
    FindFoldersResults findFolderResults =
        await service.FindFoldersWithWellKnownFolder(
          WellKnownFolderName.MsgFolderRoot,
          searchFilter,
          view,
        );
    for (var folder in findFolderResults) {
      expect(folder.DisplayName, isNotNull);
    }
  });

  test('searches folder with extended property', () async {
    final service = prepareExchangeService(primaryUserCredential);
    final meetingsFolderProperty =
        ExtendedPropertyDefinition.withDefaultPropertySetAndName(
          DefaultExtendedPropertySet.Common,
          "folder:meetingRoot",
          MapiPropertyType.Boolean,
        );

    final view = FolderView.withPageSize(100);
    view.PropertySet = PropertySet.fromPropertyDefinitions([
      meetingsFolderProperty,
    ]);
    view.PropertySet!.Add(FolderSchema.DisplayName);
    SearchFilter searchFilter = IsEqualTo.withPropertyAndValue(
      FolderSchema.TotalCount,
      0,
    );
    view.Traversal = FolderTraversal.Deep;
    FindFoldersResults findFolderResults =
        await service.FindFoldersWithWellKnownFolder(
          WellKnownFolderName.MsgFolderRoot,
          searchFilter,
          view,
        );
    for (var folder in findFolderResults) {
      expect(folder.DisplayName, isNotNull);
    }
  });

  test('empties folder with sub folder', () async {
    final service = prepareExchangeService(
      primaryUserCredential,
      ExchangeVersion.Exchange2013,
    );
    final duplicateName = "test-${randomString()}";
    final folder = Folder(service);
    folder.DisplayName = duplicateName;
    await folder.SaveWithWellKnownFolderName(WellKnownFolderName.Notes);

    await service.EmptyFolder(folder.Id, DeleteMode.HardDelete, true);
  });
}
