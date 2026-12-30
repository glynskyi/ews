import 'dart:async';

import 'package:ews/Exceptions/ServiceLocalException.dart';
import 'package:ews/Exceptions/ServiceVersionException.dart';
import 'package:ews/ews.dart';
import 'package:test/test.dart';
import 'package:xml/xml.dart' as xml;

import '_fake_ews_server.dart';

String _page(
  String kind,
  String entries, {
  int? next,
  bool last = true,
  int total = 3,
}) {
  final offset = next == null ? '' : ' IndexedPagingOffset="$next"';
  return soapEnvelope('''
<m:Find${kind}Response>
  <m:ResponseMessages>
    <m:Find${kind}ResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:RootFolder TotalItemsInView="$total" IncludesLastItemInRange="$last"$offset>
        <t:${kind}s>$entries</t:${kind}s>
      </m:RootFolder>
    </m:Find${kind}ResponseMessage>
  </m:ResponseMessages>
</m:Find${kind}Response>''');
}

String _message(String id) =>
    '<t:Message><t:ItemId Id="$id"/><t:Subject>Mail $id</t:Subject></t:Message>';

String _folder(String id) =>
    '<t:Folder><t:FolderId Id="$id"/><t:DisplayName>$id</t:DisplayName></t:Folder>';

void main() {
  late FakeEwsServer server;
  late ExchangeService service;
  final inbox = FolderId.fromWellKnownFolder(WellKnownFolderName.Inbox);

  setUp(() async {
    server = await FakeEwsServer.start();
    service = server.service();
  });
  tearDown(() => server.close());

  test('the default folder view sends shallow traversal', () async {
    server.nextResponse = _page('Folder', _folder('Projects'), total: 1);
    final page = await service.FindFoldersWithFolderIdAndView(
      inbox,
      FolderView.withPageSize(10),
    );
    expect(page.single.DisplayName, 'Projects');
    final find = elements(server.lastRequest, 'FindFolder').single;
    expect(find.getAttribute('Traversal'), 'Shallow');
  });

  test('single-page searches expose the server continuation offset', () async {
    server.nextResponse = _page('Item', _message('A'), next: 1, last: false);
    final page = await service.FindItemsWithFolderIdAndView(
      inbox,
      ItemView.withPageSize(10),
    );
    expect(page.single.Subject, 'Mail A');
    expect(page.MoreAvailable, isTrue);
    expect(page.NextPageOffset, 1);
    expect(server.requests, hasLength(1));
  });

  test('item searches follow server offsets and preserve the view', () async {
    server.responses.addAll([
      _page('Item', _message('A'), next: 5, last: false, total: 6),
      _page('Item', _message('B'), next: 6, total: 6),
    ]);
    final view = ItemView.withPageSizeAndOffset(5, 2)
      ..Traversal = ItemTraversal.SoftDeleted
      ..PropertySet = PropertySet.fromPropertyDefinitions([ItemSchema.Subject])
      ..OrderBy.Add(ItemSchema.DateTimeReceived, SortDirection.Descending)
      ..OrderBy.Add(ItemSchema.Subject, SortDirection.Ascending);
    final items = await service.StreamItems(
      inbox,
      view: view,
      searchFilter: IsEqualTo.withPropertyAndValue(
        EmailMessageSchema.IsRead,
        false,
      ),
    ).toList();

    expect(items, everyElement(isA<EmailMessage>()));
    expect(items.map((item) => item.Subject), ['Mail A', 'Mail B']);
    expect(view.Offset, 2);
    expect(view.OrderBy.Count, 2);
    expect(server.requests, hasLength(2));
    for (final (index, request) in server.requests.indexed) {
      final doc = xml.XmlDocument.parse(request);
      final find = elements(doc, 'FindItem').single;
      expect(find.getAttribute('Traversal'), 'SoftDeleted');
      final paging = elements(find, 'IndexedPageItemView').single;
      expect(paging.getAttribute('Offset'), ['2', '5'][index]);
      expect(paging.getAttribute('BasePoint'), 'Beginning');
      expect(paging.getAttribute('MaxEntriesReturned'), '5');
      expect(
        elements(find, 'DistinguishedFolderId').single.getAttribute('Id'),
        'inbox',
      );
      final shape = elements(find, 'ItemShape').single;
      expect(elements(shape, 'BaseShape').single.innerText, 'IdOnly');
      expect(
        elements(shape, 'FieldURI').single.getAttribute('FieldURI'),
        'item:Subject',
      );
      final filter = elements(find, 'IsEqualTo').single;
      expect(
        elements(filter, 'FieldURI').single.getAttribute('FieldURI'),
        'message:IsRead',
      );
      expect(
        elements(filter, 'Constant').single.getAttribute('Value'),
        'false',
      );
      final sort = elements(find, 'SortOrder').single;
      expect(elements(sort, 'FieldOrder').map((e) => e.getAttribute('Order')), [
        'Descending',
        'Ascending',
      ]);
      expect(
        elements(sort, 'FieldURI').map((e) => e.getAttribute('FieldURI')),
        ['item:DateTimeReceived', 'item:Subject'],
      );
    }
  });

  test('deep folder searches keep the base point, filter and shape', () async {
    server.responses.addAll([
      _page('Folder', _folder('Team A'), next: 3, last: false, total: 4),
      _page('Folder', _folder('Team B'), total: 4),
    ]);
    final view =
        FolderView.withPageSizeAndOffsetAndBasePoint(2, 1, OffsetBasePoint.End)
          ..Traversal = FolderTraversal.Deep
          ..PropertySet = PropertySet.fromPropertyDefinitions([
            FolderSchema.DisplayName,
          ]);
    final folders = await service.StreamFolders(
      FolderId.fromUniqueId('parent'),
      view: view,
      searchFilter: ContainsSubString.withPropertyAndValue(
        FolderSchema.DisplayName,
        'Team',
      ),
    ).toList();
    expect(folders.map((folder) => folder.DisplayName), ['Team A', 'Team B']);
    expect(view.Offset, 1);
    expect(server.requests, hasLength(2));
    for (final (index, request) in server.requests.indexed) {
      final doc = xml.XmlDocument.parse(request);
      final find = elements(doc, 'FindFolder').single;
      expect(find.getAttribute('Traversal'), 'Deep');
      expect(elements(find, 'FolderId').single.getAttribute('Id'), 'parent');
      final paging = elements(find, 'IndexedPageFolderView').single;
      expect(paging.getAttribute('BasePoint'), 'End');
      expect(paging.getAttribute('MaxEntriesReturned'), '2');
      expect(paging.getAttribute('Offset'), ['1', '3'][index]);
      final shape = elements(find, 'FolderShape').single;
      expect(
        elements(shape, 'FieldURI').single.getAttribute('FieldURI'),
        'folder:DisplayName',
      );
      final filter = elements(find, 'Contains').single;
      expect(elements(filter, 'Constant').single.getAttribute('Value'), 'Team');
    }
  });

  test(
    'query strings are preserved across pages with different item types',
    () async {
      server.responses.addAll([
        _page('Item', _message('A'), next: 1, last: false, total: 2),
        _page('Item', '<t:Task><t:ItemId Id="B"/></t:Task>', total: 2),
      ]);
      const query = 'subject:"A & B"';
      final items = await service.StreamItems(
        inbox,
        queryString: query,
      ).toList();
      expect(items, [isA<EmailMessage>(), isA<Task>()]);
      expect(server.requests, hasLength(2));
      for (final request in server.requests) {
        final doc = xml.XmlDocument.parse(request);
        expect(elements(doc, 'Restriction'), isEmpty);
        expect(elements(doc, 'QueryString').single.innerText, query);
        final paging = elements(doc, 'IndexedPageItemView').single;
        expect(paging.getAttribute('MaxEntriesReturned'), '100');
      }
    },
  );

  test(
    'a paused consumer fetches nothing until it needs another page',
    () async {
      server.responses.addAll([
        _page('Item', _message('A'), next: 1, last: false, total: 2),
        _page('Item', _message('B'), total: 2),
      ]);
      final items = StreamIterator(service.StreamItems(inbox));
      addTearDown(items.cancel);
      await Future<void>.delayed(Duration.zero);
      expect(server.requests, isEmpty);
      expect(await items.moveNext(), isTrue);
      expect(items.current.Subject, 'Mail A');
      await Future<void>.delayed(Duration.zero);
      expect(server.requests, hasLength(1));
      expect(await items.moveNext(), isTrue);
      expect(items.current.Subject, 'Mail B');
      expect(await items.moveNext(), isFalse);
      expect(server.requests, hasLength(2));
    },
  );

  test('take stops at a page boundary without fetching another page', () async {
    server.nextResponse = _page(
      'Item',
      _message('A') + _message('B'),
      next: 2,
      last: false,
    );
    final items = await service.StreamItems(inbox).take(2).toList();
    expect(items.map((item) => item.Subject), ['Mail A', 'Mail B']);
    expect(server.requests, hasLength(1));
  });

  test('first cancels in the middle of a folder page', () async {
    server.nextResponse = _page(
      'Folder',
      _folder('A') + _folder('B'),
      next: 2,
      last: false,
    );
    final folder = await service.StreamFolders(inbox).first;
    expect(folder.DisplayName, 'A');
    expect(server.requests, hasLength(1));
    final find = elements(server.lastRequest, 'FindFolder').single;
    expect(find.getAttribute('Traversal'), 'Shallow');
    final paging = elements(find, 'IndexedPageFolderView').single;
    expect(paging.getAttribute('MaxEntriesReturned'), '100');
    expect(paging.getAttribute('Offset'), '0');
  });

  test('an empty intermediate page can still point to results', () async {
    server.responses.addAll([
      _page('Item', '', next: 2, last: false),
      _page('Item', _message('C')),
    ]);
    expect((await service.StreamItems(inbox).single).Subject, 'Mail C');
    expect(server.requests, hasLength(2));
    expect(
      elements(
        server.lastRequest,
        'IndexedPageItemView',
      ).single.getAttribute('Offset'),
      '2',
    );
  });

  test('two searches can reuse a view while one is paused', () async {
    server.responses.addAll([
      _page('Item', _message('A'), next: 1, last: false, total: 2),
      _page('Item', _message('X'), next: 3, last: false, total: 4),
      _page('Item', _message('Y'), total: 4),
      _page('Item', _message('B'), total: 2),
    ]);
    final view = ItemView.withPageSize(3);
    final first = StreamIterator(service.StreamItems(inbox, view: view));
    addTearDown(first.cancel);
    expect(await first.moveNext(), isTrue);
    expect(first.current.Subject, 'Mail A');
    final second = await service.StreamItems(inbox, view: view).toList();
    expect(second.map((item) => item.Subject), ['Mail X', 'Mail Y']);
    expect(await first.moveNext(), isTrue);
    expect(first.current.Subject, 'Mail B');
    expect(await first.moveNext(), isFalse);
    expect(view.Offset, 0);
    expect(
      server.requests.map((request) {
        final doc = xml.XmlDocument.parse(request);
        return elements(
          doc,
          'IndexedPageItemView',
        ).single.getAttribute('Offset');
      }),
      ['0', '0', '3', '1'],
    );
  });

  test('an empty final folder page completes normally', () async {
    server.nextResponse = _page(
      'Folder',
      '',
      total: 0,
    ).replaceFirst('<t:Folders></t:Folders>', '<t:Folders/>');
    expect(await service.StreamFolders(inbox).toList(), isEmpty);
    expect(server.requests, hasLength(1));
  });

  for (final next in [null, 2, 1]) {
    test('invalid next offset $next stops a search at offset 2', () async {
      server.nextResponse = _page(
        'Item',
        _message('C'),
        next: next,
        last: false,
        total: 4,
      );
      final view = ItemView.withPageSizeAndOffset(1, 2);
      await expectLater(
        service.StreamItems(inbox, view: view),
        emitsInOrder([
          isA<EmailMessage>(),
          emitsError(isA<FormatException>()),
          emitsDone,
        ]),
      );
      expect(server.requests, hasLength(1));
      expect(view.Offset, 2);
    });
  }

  test('a server error on the next page reaches the listener', () async {
    server.responses.addAll([
      _page('Folder', _folder('A'), next: 1, last: false),
      soapEnvelope('''
<m:FindFolderResponse><m:ResponseMessages>
  <m:FindFolderResponseMessage ResponseClass="Error">
    <m:MessageText>Folder was removed</m:MessageText>
    <m:ResponseCode>ErrorFolderNotFound</m:ResponseCode>
  </m:FindFolderResponseMessage>
</m:ResponseMessages></m:FindFolderResponse>'''),
    ]);
    await expectLater(
      service.StreamFolders(inbox),
      emitsInOrder([
        isA<Folder>(),
        emitsError(
          isA<ServiceResponseException>()
              .having(
                (e) => e.ErrorCode,
                'code',
                ServiceError.ErrorFolderNotFound,
              )
              .having((e) => e.Message, 'message', 'Folder was removed'),
        ),
        emitsDone,
      ]),
    );
    expect(server.requests, hasLength(2));
  });

  test(
    'item search retains error details without optional message fields',
    () async {
      server.nextResponse = soapEnvelope('''
<m:FindItemResponse><m:ResponseMessages>
  <m:FindItemResponseMessage ResponseClass="Error">
    <m:ResponseCode>ErrorServerBusy</m:ResponseCode>
    <m:MessageXml><t:Value Name="BackOffMilliseconds">3000</t:Value></m:MessageXml>
  </m:FindItemResponseMessage>
</m:ResponseMessages></m:FindItemResponse>''');
      await expectLater(
        service.StreamItems(inbox),
        emitsError(
          isA<ServiceResponseException>()
              .having((e) => e.ErrorCode, 'code', ServiceError.ErrorServerBusy)
              .having(
                (e) => e.Response.ErrorDetails?['BackOffMilliseconds'],
                'backoff',
                '3000',
              ),
        ),
      );
      expect(server.requests, hasLength(1));
    },
  );

  test('invalid searches fail before sending any request', () async {
    await expectLater(
      service.StreamItems(
        inbox,
        queryString: 'test',
        searchFilter: IsEqualTo.withPropertyAndValue(
          EmailMessageSchema.IsRead,
          false,
        ),
      ),
      emitsError(isA<ServiceLocalException>()),
    );
    final legacy = server.service(ExchangeVersion.Exchange2007_SP1);
    await expectLater(
      legacy.StreamItems(inbox, queryString: 'test'),
      emitsError(isA<ServiceVersionException>()),
    );
    expect(server.requests, isEmpty);
  });
}
