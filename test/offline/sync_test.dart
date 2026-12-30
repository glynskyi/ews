import 'dart:async';

import 'package:ews/Exceptions/ServiceVersionException.dart';
import 'package:ews/ews.dart';
import 'package:test/test.dart';
import 'package:xml/xml.dart' as xml;

import '_fake_ews_server.dart';

String _batch(
  String state, {
  String changes = '',
  bool last = true,
  bool hierarchy = false,
}) {
  final operation = hierarchy ? 'SyncFolderHierarchy' : 'SyncFolderItems';
  final kind = hierarchy ? 'Folder' : 'Item';
  return soapEnvelope('''
<m:${operation}Response>
  <m:ResponseMessages>
    <m:${operation}ResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:SyncState>$state</m:SyncState>
      <m:IncludesLast${kind}InRange>$last</m:IncludesLast${kind}InRange>
      ${changes.isEmpty ? '<m:Changes/>' : '<m:Changes>$changes</m:Changes>'}
    </m:${operation}ResponseMessage>
  </m:ResponseMessages>
</m:${operation}Response>''');
}

const _itemChanges = '''
<t:Create>
  <t:Message><t:ItemId Id="m1" ChangeKey="ck1"/><t:Subject>Invoice</t:Subject></t:Message>
</t:Create>
<t:Update>
  <t:Task><t:ItemId Id="task1" ChangeKey="ck2"/><t:Subject>Pay invoice</t:Subject></t:Task>
</t:Update>
<t:Delete><t:ItemId Id="old"/></t:Delete>
<t:ReadFlagChange><t:ItemId Id="m1"/><t:IsRead>true</t:IsRead></t:ReadFlagChange>
<t:ReadFlagChange><t:ItemId Id="m2"/><t:IsRead>false</t:IsRead></t:ReadFlagChange>''';

const _folderChanges = '''
<t:Create>
  <t:CalendarFolder><t:FolderId Id="a"/><t:DisplayName>Team</t:DisplayName></t:CalendarFolder>
</t:Create>
<t:Update>
  <t:Folder><t:FolderId Id="b" ChangeKey="ck"/><t:DisplayName>Projects</t:DisplayName></t:Folder>
</t:Update>
<t:Delete><t:FolderId Id="c"/></t:Delete>''';

void main() {
  late FakeEwsServer server;
  late ExchangeService service;
  final inbox = FolderId.fromWellKnownFolder(WellKnownFolderName.Inbox);

  setUp(() async {
    server = await FakeEwsServer.start();
    service = server.service();
  });
  tearDown(() => server.close());

  test(
    'SyncFolderItems reads all four changes in order in one request',
    () async {
      server.nextResponse = _batch('AQ==', changes: _itemChanges, last: false);
      final batch = await service.SyncFolderItems(
        inbox,
        PropertySet.fromPropertyDefinitions([ItemSchema.Subject]),
        null,
        100,
        SyncFolderItemsScope.NormalItems,
        null,
      );
      expect(batch.SyncState, 'AQ==');
      expect(batch.MoreChangesAvailable, isTrue);
      expect(batch.map((c) => c.ChangeType), [
        ChangeType.Create,
        ChangeType.Update,
        ChangeType.Delete,
        ChangeType.ReadFlagChange,
        ChangeType.ReadFlagChange,
      ]);
      expect(batch.map((c) => c.ItemId?.UniqueId), [
        'm1',
        'task1',
        'old',
        'm1',
        'm2',
      ]);
      expect(batch[0].Item, isA<EmailMessage>());
      expect(batch[0].Item!.Subject, 'Invoice');
      expect(batch[1].Item, isA<Task>());
      expect(batch[1].ItemId!.ChangeKey, 'ck2');
      expect(batch[2].Item, isNull);
      expect(batch[3].Item, isNull);
      expect(batch[3].IsRead, isTrue);
      expect(batch[4].IsRead, isFalse);
      expect(server.requests, hasLength(1));
    },
  );

  test('SyncFolderHierarchy reads folder subtypes and deletion IDs', () async {
    server.nextResponse = _batch(
      'Ag==',
      hierarchy: true,
      changes: _folderChanges,
    );
    final batch = await service.SyncFolderHierarchyWithPropertySet(
      PropertySet.fromPropertyDefinitions([FolderSchema.DisplayName]),
      null,
    );
    expect(batch.SyncState, 'Ag==');
    expect(batch.MoreChangesAvailable, isFalse);
    expect(batch.map((c) => c.ChangeType), [
      ChangeType.Create,
      ChangeType.Update,
      ChangeType.Delete,
    ]);
    expect(batch.map((c) => c.FolderId!.UniqueId), ['a', 'b', 'c']);
    expect(batch[0].Folder, isA<CalendarFolder>());
    expect(batch[1].Folder!.DisplayName, 'Projects');
    expect(batch[1].FolderId!.ChangeKey, 'ck');
    expect(batch[2].Folder, isNull);
    expect(elements(server.lastRequest, 'SyncFolderId'), isEmpty);
    expect(elements(server.lastRequest, 'SyncState'), isEmpty);
  });

  test('an extension in Changes does not consume the next change', () async {
    server.nextResponse = _batch(
      'Aw==',
      changes: '''
      <x:Info xmlns:x="urn:vendor"><x:Label>Extra</x:Label></x:Info>
      <x:Delete xmlns:x="urn:vendor"/>
      <t:Delete><t:ItemId Id="keep"/></t:Delete>''',
    );
    final batch = await service.SyncFolderItems(
      inbox,
      PropertySet.IdOnly,
      null,
      100,
      SyncFolderItemsScope.NormalItems,
      'Ag==',
    );
    expect(batch.single.ChangeType, ChangeType.Delete);
    expect(batch.single.ItemId!.UniqueId, 'keep');
  });

  test('item batches reuse the state, scope, shape and ignored IDs', () async {
    server.responses.addAll([
      _batch('AQ+/', changes: _itemChanges, last: false),
      _batch('Ag==', last: false),
      _batch('Aw==', changes: '<t:Delete><t:ItemId Id="another"/></t:Delete>'),
    ]);
    var enumerations = 0;
    Iterable<ItemId> ignored() sync* {
      enumerations++;
      yield ItemId.withUniqueId('skip-1');
      yield ItemId.withUniqueId('skip-2');
    }

    final stream = service.StreamItemChanges(
      FolderId.fromUniqueId('mail'),
      syncState: 'AA==',
      propertySet: PropertySet.fromPropertyDefinitions([ItemSchema.Subject]),
      ignoredItemIds: ignored(),
      maxChangesReturned: 512,
      syncScope: SyncFolderItemsScope.NormalAndAssociatedItems,
      numberOfDays: 14,
    );
    expect(enumerations, 0);
    final batches = await stream.toList();
    expect(enumerations, 1);
    expect(batches.map((b) => b.Count), [5, 0, 1]);
    expect(batches.map((b) => b.SyncState), ['AQ+/', 'Ag==', 'Aw==']);
    expect(batches.map((b) => b.MoreChangesAvailable), [true, true, false]);
    expect(batches.last.single.ItemId!.UniqueId, 'another');
    expect(server.requests, hasLength(3));
    for (final (index, request) in server.requests.indexed) {
      final doc = xml.XmlDocument.parse(request);
      final sync = elements(doc, 'SyncFolderItems').single;
      expect(
        elements(sync, 'SyncState').single.innerText,
        ['AA==', 'AQ+/', 'Ag=='][index],
      );
      expect(elements(sync, 'FolderId').single.getAttribute('Id'), 'mail');
      expect(elements(sync, 'BaseShape').single.innerText, 'IdOnly');
      expect(
        elements(sync, 'FieldURI').single.getAttribute('FieldURI'),
        'item:Subject',
      );
      expect(elements(sync, 'MaxChangesReturned').single.innerText, '512');
      expect(
        elements(sync, 'SyncScope').single.innerText,
        'NormalAndAssociatedItems',
      );
      expect(elements(sync, 'NumberOfDays').single.innerText, '14');
      final ids = elements(elements(sync, 'Ignore').single, 'ItemId');
      expect(ids.map((e) => e.getAttribute('Id')), ['skip-1', 'skip-2']);
    }
  });

  test('initial item sync uses IDs and works with Exchange 2007 SP1', () async {
    server.nextResponse = _batch(
      'AQ==',
      changes: '''
      <t:Create><t:Message><t:ItemId Id="first"/></t:Message></t:Create>''',
    );
    final legacy = server.service(ExchangeVersion.Exchange2007_SP1);
    final batch = await legacy.StreamItemChanges(inbox).single;
    expect(batch.single.ItemId!.UniqueId, 'first');
    final sync = elements(server.lastRequest, 'SyncFolderItems').single;
    expect(elements(sync, 'BaseShape').single.innerText, 'IdOnly');
    expect(
      elements(sync, 'DistinguishedFolderId').single.getAttribute('Id'),
      'inbox',
    );
    expect(elements(sync, 'MaxChangesReturned').single.innerText, '100');
    for (final field in ['SyncState', 'SyncScope', 'Ignore', 'NumberOfDays']) {
      expect(elements(sync, field), isEmpty, reason: field);
    }
  });

  test('a folder sync follows the state under the same shared root', () async {
    server.responses.addAll([
      _batch('Ag==', hierarchy: true, changes: _folderChanges, last: false),
      _batch('Aw==', hierarchy: true).replaceFirst('<m:Changes/>', ''),
    ]);
    final batches = await service.StreamFolderChanges(
      syncFolderId: FolderId.fromWellKnownFolderAndMailbox(
        WellKnownFolderName.MsgFolderRoot,
        Mailbox.fromSmtpAddress('shared@example.com'),
      ),
      propertySet: PropertySet.fromPropertyDefinitions([
        FolderSchema.DisplayName,
      ]),
      syncState: 'AQ==',
    ).toList();
    expect(batches.map((b) => b.SyncState), ['Ag==', 'Aw==']);
    expect(batches.first.first.Folder!.DisplayName, 'Team');
    expect(batches.last, isEmpty);
    expect(server.requests, hasLength(2));
    for (final (index, request) in server.requests.indexed) {
      final doc = xml.XmlDocument.parse(request);
      final sync = elements(doc, 'SyncFolderHierarchy').single;
      expect(
        elements(sync, 'SyncState').single.innerText,
        ['AQ==', 'Ag=='][index],
      );
      expect(
        elements(sync, 'DistinguishedFolderId').single.getAttribute('Id'),
        'msgfolderroot',
      );
      expect(
        elements(sync, 'EmailAddress').single.innerText,
        'shared@example.com',
      );
      expect(
        elements(sync, 'FieldURI').single.getAttribute('FieldURI'),
        'folder:DisplayName',
      );
    }
  });

  test(
    'a paused listener controls the next request, even for empty batches',
    () async {
      server.responses.addAll([
        _batch('AQ==', last: false).replaceFirst('<m:Changes/>', ''),
        _batch('Ag==').replaceFirst('<m:Changes/>', '<m:Changes></m:Changes>'),
      ]);
      final batches = StreamIterator(service.StreamItemChanges(inbox));
      addTearDown(batches.cancel);
      await Future<void>.delayed(Duration.zero);
      expect(server.requests, isEmpty);
      expect(await batches.moveNext(), isTrue);
      expect(batches.current, isEmpty);
      expect(batches.current.SyncState, 'AQ==');
      expect(
        elements(server.lastRequest, 'SyncScope').single.innerText,
        'NormalItems',
      );
      batches.current
        ..MoreChangesAvailable = false
        ..SyncState = 'modified by listener';
      await Future<void>.delayed(Duration.zero);
      expect(server.requests, hasLength(1));
      expect(await batches.moveNext(), isTrue);
      expect(batches.current.SyncState, 'Ag==');
      expect(batches.current, isEmpty);
      expect(await batches.moveNext(), isFalse);
      expect(server.requests, hasLength(2));
      expect(
        elements(server.lastRequest, 'SyncState').single.innerText,
        'AQ==',
      );
    },
  );

  test(
    'canceling and resuming a mailbox hierarchy sync uses the saved state',
    () async {
      server.responses.addAll([
        _batch('AQ==', hierarchy: true, changes: _folderChanges, last: false),
        _batch('Ag==', hierarchy: true),
      ]);
      final first = await service.StreamFolderChanges().first;
      expect(first.MoreChangesAvailable, isTrue);
      expect(first.Count, 3);
      expect(server.requests, hasLength(1));
      expect(elements(server.lastRequest, 'SyncFolderId'), isEmpty);
      expect(elements(server.lastRequest, 'SyncState'), isEmpty);
      expect(
        elements(server.lastRequest, 'BaseShape').single.innerText,
        'IdOnly',
      );
      final resumed = await service.StreamFolderChanges(
        syncState: first.SyncState,
      ).single;
      expect(resumed.SyncState, 'Ag==');
      expect(resumed.MoreChangesAvailable, isFalse);
      expect(
        elements(server.lastRequest, 'SyncState').single.innerText,
        'AQ==',
      );
      expect(server.requests, hasLength(2));
    },
  );

  test('a completed sync can return the same state and no changes', () async {
    server.nextResponse = _batch('AQ==');
    final batch = await service.StreamItemChanges(
      inbox,
      syncState: 'AQ==',
    ).single;
    expect(batch, isEmpty);
    expect(batch.SyncState, 'AQ==');
    expect(batch.MoreChangesAvailable, isFalse);
    expect(server.requests, hasLength(1));
  });

  test('a cycle fails before publishing a repeated continuation', () async {
    server.responses.addAll([
      _batch('Ag==', last: false),
      _batch('Aw==', last: false),
      _batch('AQ==', last: false),
    ]);
    final states = service.StreamItemChanges(
      inbox,
      syncState: 'AQ==',
    ).map((batch) => batch.SyncState);
    await expectLater(
      states,
      emitsInOrder([
        'Ag==',
        'Aw==',
        emitsError(isA<FormatException>()),
        emitsDone,
      ]),
    );
    expect(server.requests, hasLength(3));
  });

  test('a stalled folder sync fails without exposing its state', () async {
    server.nextResponse = _batch('secret', hierarchy: true, last: false);
    await expectLater(
      service.StreamFolderChanges(syncState: 'secret'),
      emitsError(
        isA<FormatException>().having(
          (error) => error.toString(),
          'message',
          isNot(contains('secret')),
        ),
      ),
    );
    expect(server.requests, hasLength(1));
  });

  test('empty states from Exchange fail even on the last batch', () async {
    server.nextResponse = _batch(
      '',
      changes: _itemChanges,
    ).replaceFirst('<m:SyncState></m:SyncState>', '<m:SyncState/>');
    await expectLater(
      service.StreamItemChanges(inbox),
      emitsError(isA<FormatException>()),
    );
    expect(server.requests, hasLength(1));
  });

  test('a rejected state reaches the caller without a full resync', () async {
    server.responses.addAll([
      _batch('Ag==', last: false),
      soapEnvelope('''
<m:SyncFolderItemsResponse><m:ResponseMessages>
  <m:SyncFolderItemsResponseMessage ResponseClass="Error">
    <m:ResponseCode>ErrorInvalidSyncStateData</m:ResponseCode>
  </m:SyncFolderItemsResponseMessage>
</m:ResponseMessages></m:SyncFolderItemsResponse>'''),
    ]);
    final states = service.StreamItemChanges(
      inbox,
      syncState: 'AQ==',
    ).map((batch) => batch.SyncState);
    await expectLater(
      states,
      emitsInOrder([
        'Ag==',
        emitsError(
          isA<ServiceResponseException>().having(
            (e) => e.ErrorCode,
            'code',
            ServiceError.ErrorInvalidSyncStateData,
          ),
        ),
        emitsDone,
      ]),
    );
    expect(server.requests, hasLength(2));
    expect(elements(server.lastRequest, 'SyncState').single.innerText, 'Ag==');
  });

  test('the range and read flags accept numeric XML booleans', () async {
    server.nextResponse = _batch(
      'Ag==',
      changes: '''
      <t:ReadFlagChange><t:ItemId Id="m1"/><t:IsRead>1</t:IsRead></t:ReadFlagChange>
      <t:ReadFlagChange><t:ItemId Id="m2"/><t:IsRead>0</t:IsRead></t:ReadFlagChange>''',
    ).replaceFirst('>true<', '>1<');
    final batch = await service.StreamItemChanges(inbox).single;
    expect(batch.map((c) => c.IsRead), [true, false]);
    expect(batch.MoreChangesAvailable, isFalse);
    expect(server.requests, hasLength(1));
  });

  test('invalid change data cannot advance a checkpoint', () async {
    for (final response in [
      _batch('Ag==').replaceFirst('>true<', '>invalid<'),
      _batch('Ag==', changes: _itemChanges.replaceFirst('>true<', '>invalid<')),
      _batch('Ag==', changes: '<t:UnknownChange/>'),
      _batch('Ag==', changes: '<t:Delete><t:ItemId/></t:Delete>'),
    ]) {
      server.nextResponse = response;
      await expectLater(
        service.StreamItemChanges(inbox),
        emitsError(isA<FormatException>()),
      );
    }
    expect(server.requests, hasLength(4));
  });

  test('invalid sync settings fail before any network request', () async {
    await expectLater(
      service.StreamFolderChanges(syncState: ' '),
      emitsError(isA<ArgumentError>()),
    );
    for (final limit in [0, 513]) {
      await expectLater(
        service.StreamItemChanges(inbox, maxChangesReturned: limit),
        emitsError(isA<RangeError>()),
      );
    }
    final legacy = server.service(ExchangeVersion.Exchange2007_SP1);
    await expectLater(
      legacy.StreamItemChanges(inbox, numberOfDays: 2),
      emitsError(isA<ServiceVersionException>()),
    );
    await expectLater(
      legacy.StreamItemChanges(
        inbox,
        syncScope: SyncFolderItemsScope.NormalAndAssociatedItems,
      ),
      emitsError(isA<ServiceVersionException>()),
    );
    expect(server.requests, isEmpty);
  });
}
