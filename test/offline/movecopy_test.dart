import 'package:ews/Core/Requests/ArchiveItemRequest.dart';
import 'package:ews/Core/Requests/CopyFolderRequest.dart';
import 'package:ews/Core/Requests/CopyItemRequest.dart';
import 'package:ews/Core/Requests/MarkAllItemsAsReadRequest.dart';
import 'package:ews/Core/Requests/MarkAsJunkRequest.dart';
import 'package:ews/Core/Requests/MoveFolderRequest.dart';
import 'package:ews/Core/Requests/MoveItemRequest.dart';
import 'package:ews/Exceptions/ArgumentException.dart';
import 'package:ews/Exceptions/ServiceVersionException.dart';
import 'package:ews/ews.dart';
import 'package:test/test.dart';
import 'package:xml/xml.dart' as xml;

import '_fake_ews_server.dart';

const _moveItemResponse = '''
<m:MoveItemResponse>
  <m:ResponseMessages>
    <m:MoveItemResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Items>
        <t:Message>
          <t:ItemId Id="AAMkNewMsg1" ChangeKey="CQAAABYAAAA1"/>
        </t:Message>
      </m:Items>
    </m:MoveItemResponseMessage>
    <m:MoveItemResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Items/>
    </m:MoveItemResponseMessage>
  </m:ResponseMessages>
</m:MoveItemResponse>''';

const _copyItemResponse = '''
<m:CopyItemResponse>
  <m:ResponseMessages>
    <m:CopyItemResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Items>
        <t:CalendarItem>
          <t:ItemId Id="AAMkCopiedAppt" ChangeKey="DwAAABYAAAA2"/>
        </t:CalendarItem>
      </m:Items>
    </m:CopyItemResponseMessage>
  </m:ResponseMessages>
</m:CopyItemResponse>''';

const _copyFolderResponse = '''
<m:CopyFolderResponse>
  <m:ResponseMessages>
    <m:CopyFolderResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Folders>
        <t:Folder>
          <t:FolderId Id="AAMkCopiedFolder" ChangeKey="AQAAABYAAAA3"/>
        </t:Folder>
      </m:Folders>
    </m:CopyFolderResponseMessage>
  </m:ResponseMessages>
</m:CopyFolderResponse>''';

const _moveFolderResponse = '''
<m:MoveFolderResponse>
  <m:ResponseMessages>
    <m:MoveFolderResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Folders>
        <t:CalendarFolder>
          <t:FolderId Id="AAMkMovedCal" ChangeKey="AgAAABYAAAA4"/>
        </t:CalendarFolder>
      </m:Folders>
    </m:MoveFolderResponseMessage>
  </m:ResponseMessages>
</m:MoveFolderResponse>''';

const _markAsJunkResponse = '''
<m:MarkAsJunkResponse>
  <m:ResponseMessages>
    <m:MarkAsJunkResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:MovedItemId Id="AAMkJunkMsg" ChangeKey="CQAAABYAAAA9"/>
    </m:MarkAsJunkResponseMessage>
    <m:MarkAsJunkResponseMessage ResponseClass="Error">
      <m:MessageText>The specified object was not found in the store.</m:MessageText>
      <m:ResponseCode>ErrorItemNotFound</m:ResponseCode>
      <m:DescriptiveLinkKey>0</m:DescriptiveLinkKey>
    </m:MarkAsJunkResponseMessage>
  </m:ResponseMessages>
</m:MarkAsJunkResponse>''';

const _markAsJunkNoMoveResponse = '''
<m:MarkAsJunkResponse>
  <m:ResponseMessages>
    <m:MarkAsJunkResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
    </m:MarkAsJunkResponseMessage>
  </m:ResponseMessages>
</m:MarkAsJunkResponse>''';

const _markAllItemsAsReadResponse = '''
<m:MarkAllItemsAsReadResponse>
  <m:ResponseMessages>
    <m:MarkAllItemsAsReadResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
    </m:MarkAllItemsAsReadResponseMessage>
  </m:ResponseMessages>
</m:MarkAllItemsAsReadResponse>''';

const _archiveItemResponse = '''
<m:ArchiveItemResponse>
  <m:ResponseMessages>
    <m:ArchiveItemResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Items>
        <t:Message>
          <t:ItemId Id="AAMkArchived" ChangeKey="CQAAABYAAAB1"/>
        </t:Message>
      </m:Items>
    </m:ArchiveItemResponseMessage>
  </m:ResponseMessages>
</m:ArchiveItemResponse>''';

const _copyItemRichResponse = '''
<m:CopyItemResponse>
  <m:ResponseMessages>
    <m:CopyItemResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Items>
        <t:Message>
          <t:ItemId Id="AAMkRich1" ChangeKey="CQAAABYAAAR1"/>
          <t:ParentFolderId Id="AAMkDrafts" ChangeKey="AQAAAA=="/>
          <t:Subject>Quarterly report</t:Subject>
          <t:Sensitivity>Normal</t:Sensitivity>
          <t:Importance>High</t:Importance>
          <t:IsRead>false</t:IsRead>
        </t:Message>
      </m:Items>
    </m:CopyItemResponseMessage>
    <m:CopyItemResponseMessage ResponseClass="Error">
      <m:MessageText>Move/Copy failed.</m:MessageText>
      <m:ResponseCode>ErrorMoveCopyFailed</m:ResponseCode>
      <m:DescriptiveLinkKey>0</m:DescriptiveLinkKey>
      <m:Items/>
    </m:CopyItemResponseMessage>
    <m:CopyItemResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Items>
        <t:Contact>
          <t:ItemId Id="AAMkRich3" ChangeKey="EQAAABYAAAR3"/>
          <t:Subject>Jane Doe</t:Subject>
        </t:Contact>
      </m:Items>
    </m:CopyItemResponseMessage>
  </m:ResponseMessages>
</m:CopyItemResponse>''';

const _moveFolderRichResponse = '''
<m:MoveFolderResponse>
  <m:ResponseMessages>
    <m:MoveFolderResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Folders>
        <t:Folder>
          <t:FolderId Id="AAMkF1" ChangeKey="AQAAABYAAAF1"/>
          <t:ParentFolderId Id="AAMkDest" ChangeKey="AQAAAA=="/>
          <t:FolderClass>IPF.Note</t:FolderClass>
          <t:DisplayName>Projects</t:DisplayName>
          <t:TotalCount>12</t:TotalCount>
          <t:ChildFolderCount>3</t:ChildFolderCount>
          <t:UnreadCount>4</t:UnreadCount>
        </t:Folder>
      </m:Folders>
    </m:MoveFolderResponseMessage>
    <m:MoveFolderResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Folders>
        <t:ContactsFolder>
          <t:FolderId Id="AAMkF2" ChangeKey="AwAAABYAAAF2"/>
          <t:DisplayName>Clients</t:DisplayName>
        </t:ContactsFolder>
      </m:Folders>
    </m:MoveFolderResponseMessage>
  </m:ResponseMessages>
</m:MoveFolderResponse>''';

xml.XmlElement _single(xml.XmlNode node, String localName) {
  final found = elements(node, localName).toList();
  expect(found, hasLength(1), reason: 'expected exactly one <$localName>');
  return found.single;
}

void main() {
  late FakeEwsServer server;

  setUp(() async {
    server = await FakeEwsServer.start();
  });

  tearDown(() async {
    await server.close();
  });

  group('MoveItemRequest', () {
    test(
      'writes ToFolderId, ItemIds and ReturnNewItemIds and parses moved items',
      () async {
        server.nextResponse = soapEnvelope(_moveItemResponse);
        final request =
            MoveItemRequest(server.service(), ServiceErrorHandling.ReturnErrors)
              ..DestinationFolderId = FolderId.fromWellKnownFolder(
                WellKnownFolderName.DeletedItems,
              )
              ..ReturnNewItemIds = true;
        request.ItemIds.AddRangeItemIds([
          ItemId.withUniqueId('AAMkOldMsg1')..ChangeKey = 'CK1',
          ItemId.withUniqueId('AAMkOldMsg2'),
        ]);

        final responses = await request.Execute();

        final doc = server.lastRequest;
        final moveItem = _single(doc, 'MoveItem');
        expect(moveItem.name.namespaceUri, ewsMessagesNs);

        final children = moveItem.childElements.toList();
        expect(children.map((e) => e.name.local).toList(), [
          'ToFolderId',
          'ItemIds',
          'ReturnNewItemIds',
        ]);
        for (final child in children) {
          expect(child.name.namespaceUri, ewsMessagesNs);
        }

        final distinguished = _single(children[0], 'DistinguishedFolderId');
        expect(distinguished.name.namespaceUri, ewsTypesNs);
        expect(distinguished.getAttribute('Id'), 'deleteditems');

        final itemIds = elements(children[1], 'ItemId').toList();
        expect(itemIds, hasLength(2));
        expect(itemIds[0].name.namespaceUri, ewsTypesNs);
        expect(itemIds[0].getAttribute('Id'), 'AAMkOldMsg1');
        expect(itemIds[0].getAttribute('ChangeKey'), 'CK1');
        expect(itemIds[1].getAttribute('Id'), 'AAMkOldMsg2');
        expect(children[2].innerText, 'true');

        expect(responses.Count, 2);
        expect(responses.OverallResult, ServiceResult.Success);
        final moved = responses[0].Item;
        expect(moved, isA<EmailMessage>());
        expect(moved!.Id!.UniqueId, 'AAMkNewMsg1');
        expect(moved.Id!.ChangeKey, 'CQAAABYAAAA1');
        // Cross-mailbox moves return an empty Items element.
        expect(responses[1].Result, ServiceResult.Success);
        expect(responses[1].Item, isNull);
      },
    );

    test('omits ReturnNewItemIds when not set', () async {
      server.nextResponse = soapEnvelope(
        _moveItemResponse.replaceFirst(
          RegExp(
            r'<m:MoveItemResponseMessage ResponseClass="Success">\s*'
            r'<m:ResponseCode>NoError</m:ResponseCode>\s*<m:Items/>\s*'
            r'</m:MoveItemResponseMessage>',
          ),
          '',
        ),
      );
      final request = MoveItemRequest(
        server.service(),
        ServiceErrorHandling.ReturnErrors,
      )..DestinationFolderId = FolderId.fromUniqueId('AAMkTarget');
      request.ItemIds.AddItemId(ItemId.withUniqueId('AAMkOldMsg1'));

      final responses = await request.Execute();

      final doc = server.lastRequest;
      expect(elements(doc, 'ReturnNewItemIds'), isEmpty);
      final folderId = _single(_single(doc, 'ToFolderId'), 'FolderId');
      expect(folderId.name.namespaceUri, ewsTypesNs);
      expect(folderId.getAttribute('Id'), 'AAMkTarget');
      expect(responses.Count, 1);
      expect(responses[0].Item!.Id!.UniqueId, 'AAMkNewMsg1');
    });

    test('rejects a missing destination folder', () async {
      final request = MoveItemRequest(
        server.service(),
        ServiceErrorHandling.ReturnErrors,
      );
      request.ItemIds.AddItemId(ItemId.withUniqueId('AAMkOldMsg1'));

      await expectLater(request.Execute(), throwsA(isA<ArgumentException>()));
      expect(server.requests, isEmpty);
    });
  });

  group('CopyItemRequest', () {
    test('writes CopyItem and parses the copied item type', () async {
      server.nextResponse = soapEnvelope(_copyItemResponse);
      final request =
          CopyItemRequest(server.service(), ServiceErrorHandling.ThrowOnError)
            ..DestinationFolderId = FolderId.fromWellKnownFolder(
              WellKnownFolderName.Calendar,
            )
            ..ReturnNewItemIds = false;
      request.ItemIds.AddItemId(ItemId.withUniqueId('AAMkAppt'));

      final responses = await request.Execute();

      final doc = server.lastRequest;
      final copyItem = _single(doc, 'CopyItem');
      expect(copyItem.name.namespaceUri, ewsMessagesNs);
      expect(
        _single(copyItem, 'DistinguishedFolderId').getAttribute('Id'),
        'calendar',
      );
      expect(_single(copyItem, 'ReturnNewItemIds').innerText, 'false');

      expect(responses[0].Item, isA<Appointment>());
      expect(responses[0].Item!.Id!.UniqueId, 'AAMkCopiedAppt');
    });
  });

  group('CopyFolderRequest', () {
    test('writes ToFolderId and FolderIds and parses the new folder', () async {
      server.nextResponse = soapEnvelope(_copyFolderResponse);
      final request =
          CopyFolderRequest(server.service(), ServiceErrorHandling.ReturnErrors)
            ..DestinationFolderId = FolderId.fromWellKnownFolder(
              WellKnownFolderName.MsgFolderRoot,
            );
      request.FolderIds.AddFolderId(FolderId.fromUniqueId('AAMkSrcFolder'));

      final responses = await request.Execute();

      final doc = server.lastRequest;
      final copyFolder = _single(doc, 'CopyFolder');
      expect(copyFolder.name.namespaceUri, ewsMessagesNs);
      final children = copyFolder.childElements.toList();
      expect(children.map((e) => e.name.local).toList(), [
        'ToFolderId',
        'FolderIds',
      ]);
      expect(
        _single(children[0], 'DistinguishedFolderId').getAttribute('Id'),
        'msgfolderroot',
      );
      final srcId = _single(children[1], 'FolderId');
      expect(srcId.name.namespaceUri, ewsTypesNs);
      expect(srcId.getAttribute('Id'), 'AAMkSrcFolder');
      expect(elements(doc, 'ReturnNewItemIds'), isEmpty);

      expect(responses.Count, 1);
      expect(responses[0].Result, ServiceResult.Success);
      final folder = responses[0].Folder!;
      expect(folder, isA<Folder>());
      expect(folder.Id!.UniqueId, 'AAMkCopiedFolder');
      expect(folder.Id!.ChangeKey, 'AQAAABYAAAA3');
    });

    test('rejects an empty folder id list', () async {
      final request =
          CopyFolderRequest(server.service(), ServiceErrorHandling.ReturnErrors)
            ..DestinationFolderId = FolderId.fromWellKnownFolder(
              WellKnownFolderName.Inbox,
            );

      await expectLater(request.Execute(), throwsA(isA<ArgumentException>()));
      expect(server.requests, isEmpty);
    });
  });

  group('MoveFolderRequest', () {
    test('writes MoveFolder and parses the folder subtype', () async {
      server.nextResponse = soapEnvelope(_moveFolderResponse);
      final request = MoveFolderRequest(
        server.service(),
        ServiceErrorHandling.ReturnErrors,
      )..DestinationFolderId = FolderId.fromUniqueId('AAMkDest');
      request.FolderIds.AddFolderId(FolderId.fromUniqueId('AAMkCal'));

      final responses = await request.Execute();

      final moveFolder = _single(server.lastRequest, 'MoveFolder');
      expect(moveFolder.name.namespaceUri, ewsMessagesNs);
      expect(
        _single(
          _single(moveFolder, 'ToFolderId'),
          'FolderId',
        ).getAttribute('Id'),
        'AAMkDest',
      );
      expect(responses[0].Folder, isA<CalendarFolder>());
      expect(responses[0].Folder!.Id!.UniqueId, 'AAMkMovedCal');
    });
  });

  group('MarkAsJunkRequest', () {
    test('writes IsJunk/MoveItem attributes and parses MovedItemId', () async {
      server.nextResponse = soapEnvelope(_markAsJunkResponse);
      final request =
          MarkAsJunkRequest(server.service(), ServiceErrorHandling.ReturnErrors)
            ..IsJunk = true
            ..MoveItem = true;
      request.ItemIds.AddRangeItemIds([
        ItemId.withUniqueId('AAMkSpam1'),
        ItemId.withUniqueId('AAMkSpam2'),
      ]);

      final responses = await request.Execute();

      final markAsJunk = _single(server.lastRequest, 'MarkAsJunk');
      expect(markAsJunk.name.namespaceUri, ewsMessagesNs);
      expect(markAsJunk.getAttribute('IsJunk'), 'true');
      expect(markAsJunk.getAttribute('MoveItem'), 'true');
      final itemIdsEl = _single(markAsJunk, 'ItemIds');
      expect(itemIdsEl.name.namespaceUri, ewsMessagesNs);
      expect(
        elements(itemIdsEl, 'ItemId').map((e) => e.getAttribute('Id')).toList(),
        ['AAMkSpam1', 'AAMkSpam2'],
      );

      expect(responses.Count, 2);
      expect(responses.OverallResult, ServiceResult.Error);
      expect(responses[0].Result, ServiceResult.Success);
      expect(responses[0].MovedItemId!.UniqueId, 'AAMkJunkMsg');
      expect(responses[0].MovedItemId!.ChangeKey, 'CQAAABYAAAA9');
      expect(responses[1].Result, ServiceResult.Error);
      expect(responses[1].ErrorCode, ServiceError.ErrorItemNotFound);
      expect(responses[1].MovedItemId, isNull);
    });

    test('handles a response without MovedItemId', () async {
      server.nextResponse = soapEnvelope(_markAsJunkNoMoveResponse);
      final request = MarkAsJunkRequest(
        server.service(),
        ServiceErrorHandling.ReturnErrors,
      );
      request.ItemIds.AddItemId(ItemId.withUniqueId('AAMkHam'));

      final responses = await request.Execute();

      final markAsJunk = _single(server.lastRequest, 'MarkAsJunk');
      expect(markAsJunk.getAttribute('IsJunk'), 'false');
      expect(markAsJunk.getAttribute('MoveItem'), 'false');
      expect(responses[0].Result, ServiceResult.Success);
      expect(responses[0].MovedItemId, isNull);
    });

    test('requires Exchange 2013', () {
      // As in the C# API, the version check runs in the request constructor.
      expect(
        () => MarkAsJunkRequest(
          server.service(ExchangeVersion.Exchange2010_SP2),
          ServiceErrorHandling.ReturnErrors,
        ),
        throwsA(isA<ServiceVersionException>()),
      );
      expect(server.requests, isEmpty);
    });
  });

  group('MarkAllItemsAsReadRequest', () {
    test('writes ReadFlag, SuppressReadReceipts then FolderIds', () async {
      server.nextResponse = soapEnvelope(_markAllItemsAsReadResponse);
      final request =
          MarkAllItemsAsReadRequest(
              server.service(),
              ServiceErrorHandling.ThrowOnError,
            )
            ..ReadFlag = true
            ..SuppressReadReceipts = false;
      request.FolderIds.AddFolderId(
        FolderId.fromWellKnownFolder(WellKnownFolderName.Inbox),
      );

      final responses = await request.Execute();

      final el = _single(server.lastRequest, 'MarkAllItemsAsRead');
      expect(el.name.namespaceUri, ewsMessagesNs);
      final children = el.childElements.toList();
      expect(children.map((e) => e.name.local).toList(), [
        'ReadFlag',
        'SuppressReadReceipts',
        'FolderIds',
      ]);
      for (final child in children) {
        expect(child.name.namespaceUri, ewsMessagesNs);
      }
      expect(children[0].innerText, 'true');
      expect(children[1].innerText, 'false');
      expect(
        _single(children[2], 'DistinguishedFolderId').getAttribute('Id'),
        'inbox',
      );
      expect(responses.Count, 1);
      expect(responses[0].Result, ServiceResult.Success);
    });
  });

  group('ArchiveItemRequest', () {
    test('writes ArchiveSourceFolderId and ItemIds and parses item', () async {
      server.nextResponse = soapEnvelope(_archiveItemResponse);
      final request =
          ArchiveItemRequest(
              server.service(),
              ServiceErrorHandling.ReturnErrors,
            )
            ..SourceFolderId = FolderId.fromWellKnownFolder(
              WellKnownFolderName.Inbox,
            );
      request.Ids.AddItemId(ItemId.withUniqueId('AAMkToArchive'));

      final responses = await request.Execute();

      final el = _single(server.lastRequest, 'ArchiveItem');
      expect(el.name.namespaceUri, ewsMessagesNs);
      final children = el.childElements.toList();
      expect(children.map((e) => e.name.local).toList(), [
        'ArchiveSourceFolderId',
        'ItemIds',
      ]);
      expect(children[0].name.namespaceUri, ewsMessagesNs);
      expect(
        _single(children[0], 'DistinguishedFolderId').getAttribute('Id'),
        'inbox',
      );
      expect(
        _single(children[1], 'ItemId').getAttribute('Id'),
        'AAMkToArchive',
      );

      expect(responses[0].Item, isA<EmailMessage>());
      expect(responses[0].Item!.Id!.UniqueId, 'AAMkArchived');
    });
  });

  group('streaming consumption', () {
    test('CopyItem parses full items across mixed responses', () async {
      server.nextResponse = soapEnvelope(_copyItemRichResponse);
      final request = CopyItemRequest(
        server.service(),
        ServiceErrorHandling.ReturnErrors,
      )..DestinationFolderId = FolderId.fromUniqueId('AAMkDrafts');
      request.ItemIds.AddRangeItemIds([
        ItemId.withUniqueId('AAMkA'),
        ItemId.withUniqueId('AAMkB'),
        ItemId.withUniqueId('AAMkC'),
      ]);

      final responses = await request.Execute();

      expect(responses.Count, 3);
      expect(responses.OverallResult, ServiceResult.Error);
      final first = responses[0].Item!;
      expect(first, isA<EmailMessage>());
      expect(first.Id!.UniqueId, 'AAMkRich1');
      expect(first.ParentFolderId!.UniqueId, 'AAMkDrafts');
      expect(first.Subject, 'Quarterly report');
      expect(first.Importance, Importance.High);
      expect((first as EmailMessage).IsRead, isFalse);
      expect(responses[1].Result, ServiceResult.Error);
      expect(responses[1].ErrorCode, ServiceError.ErrorMoveCopyFailed);
      expect(responses[1].ErrorMessage, 'Move/Copy failed.');
      expect(responses[1].Item, isNull);
      expect(responses[2].Result, ServiceResult.Success);
      expect(responses[2].Item, isA<Contact>());
      expect(responses[2].Item!.Id!.UniqueId, 'AAMkRich3');
      expect(responses[2].Item!.Subject, 'Jane Doe');
    });

    test('MoveFolder parses full folders across responses', () async {
      server.nextResponse = soapEnvelope(_moveFolderRichResponse);
      final request = MoveFolderRequest(
        server.service(),
        ServiceErrorHandling.ReturnErrors,
      )..DestinationFolderId = FolderId.fromUniqueId('AAMkDest');
      request.FolderIds.AddFolderId(FolderId.fromUniqueId('AAMkSrc1'));
      request.FolderIds.AddFolderId(FolderId.fromUniqueId('AAMkSrc2'));

      final responses = await request.Execute();

      final folderIds = elements(
        _single(server.lastRequest, 'FolderIds'),
        'FolderId',
      ).map((e) => e.getAttribute('Id')).toList();
      expect(folderIds, ['AAMkSrc1', 'AAMkSrc2']);

      expect(responses.Count, 2);
      final f1 = responses[0].Folder!;
      expect(f1.Id!.UniqueId, 'AAMkF1');
      expect(f1.ParentFolderId!.UniqueId, 'AAMkDest');
      expect(f1.FolderClass, 'IPF.Note');
      expect(f1.DisplayName, 'Projects');
      expect(f1.TotalCount, 12);
      expect(f1.ChildFolderCount, 3);
      expect(f1.UnreadCount, 4);
      expect(responses[1].Folder, isA<ContactsFolder>());
      expect(responses[1].Folder!.DisplayName, 'Clients');
    });
  });

  group('ArchiveItemRequest validation', () {
    test('rejects a missing source folder', () async {
      final request = ArchiveItemRequest(
        server.service(),
        ServiceErrorHandling.ReturnErrors,
      );
      request.Ids.AddItemId(ItemId.withUniqueId('AAMkX'));
      await expectLater(request.Execute(), throwsA(isA<ArgumentException>()));
      expect(server.requests, isEmpty);
    });

    test('requires Exchange 2013', () {
      expect(
        () => ArchiveItemRequest(
          server.service(ExchangeVersion.Exchange2010_SP2),
          ServiceErrorHandling.ReturnErrors,
        ),
        throwsA(isA<ServiceVersionException>()),
      );
      expect(
        () => MarkAllItemsAsReadRequest(
          server.service(ExchangeVersion.Exchange2010_SP2),
          ServiceErrorHandling.ReturnErrors,
        ),
        throwsA(isA<ServiceVersionException>()),
      );
    });
  });
}
