import 'package:ews/Core/Requests/ApplyConversationActionRequest.dart';
import 'package:ews/Core/Requests/FindConversationRequest.dart';
import 'package:ews/Core/Requests/GetConversationItemsRequest.dart';
import 'package:ews/Exceptions/ServiceVersionException.dart';
import 'package:ews/ews.dart';
import 'package:ews/misc/ConversationAction.dart';
import 'package:ews/misc/FolderIdWrapper.dart';
import 'package:ews/misc/Uuid.dart';
import 'package:test/test.dart';
import 'package:xml/xml.dart' as xml;

import '_fake_ews_server.dart';

const _conversationId =
    'AAQkAGE3ZDEyMjE0LTE0YjUtNDY0Mi1hNzQxLTk0NTA0ZTg3ODM3ZgAQAKJdC6+GV6ZJmmJcd+X8YJg=';

const _findConversationResponse =
    '''
<m:FindConversationResponse ResponseClass="Success">
  <m:ResponseCode>NoError</m:ResponseCode>
  <m:Conversations>
    <t:Conversation>
      <t:ConversationId Id="$_conversationId"/>
      <t:ConversationTopic>Quarterly budget</t:ConversationTopic>
      <t:UniqueRecipients>
        <t:String>Alice Smith</t:String>
        <t:String>Bob Jones</t:String>
      </t:UniqueRecipients>
      <t:GlobalUniqueRecipients>
        <t:String>Alice Smith</t:String>
      </t:GlobalUniqueRecipients>
      <t:UniqueUnreadSenders>
        <t:String>Bob Jones</t:String>
      </t:UniqueUnreadSenders>
      <t:UniqueSenders>
        <t:String>Bob Jones</t:String>
      </t:UniqueSenders>
      <t:LastDeliveryTime>2026-11-30T10:15:00Z</t:LastDeliveryTime>
      <t:GlobalLastDeliveryTime>2026-11-30T11:20:30Z</t:GlobalLastDeliveryTime>
      <t:Categories>
        <t:String>Finance</t:String>
      </t:Categories>
      <t:FlagStatus>Flagged</t:FlagStatus>
      <t:GlobalFlagStatus>Complete</t:GlobalFlagStatus>
      <t:HasAttachments>true</t:HasAttachments>
      <t:GlobalHasAttachments>false</t:GlobalHasAttachments>
      <t:MessageCount>3</t:MessageCount>
      <t:GlobalMessageCount>4</t:GlobalMessageCount>
      <t:UnreadCount>1</t:UnreadCount>
      <t:GlobalUnreadCount>2</t:GlobalUnreadCount>
      <t:Size>45120</t:Size>
      <t:GlobalSize>60000</t:GlobalSize>
      <t:ItemClasses>
        <t:ItemClass>IPM.Note</t:ItemClass>
      </t:ItemClasses>
      <t:Importance>High</t:Importance>
      <t:GlobalImportance>Normal</t:GlobalImportance>
      <t:ItemIds>
        <t:ItemId Id="AAMkItem1" ChangeKey="CQAAAA1"/>
        <t:ItemId Id="AAMkItem2" ChangeKey="CQAAAA2"/>
      </t:ItemIds>
      <t:GlobalItemIds>
        <t:ItemId Id="AAMkItem1" ChangeKey="CQAAAA1"/>
      </t:GlobalItemIds>
      <t:Preview>Please review the attached numbers</t:Preview>
      <t:IconIndex>MailReplied</t:IconIndex>
      <t:GlobalIconIndex>MailRead</t:GlobalIconIndex>
      <t:HasIrm>false</t:HasIrm>
    </t:Conversation>
    <t:Conversation>
      <t:ConversationId Id="AAQkSecond"/>
      <t:ConversationTopic>Lunch</t:ConversationTopic>
      <t:MessageCount>1</t:MessageCount>
    </t:Conversation>
  </m:Conversations>
  <m:HighlightTerms>
    <t:Term>
      <t:Scope>Subject</t:Scope>
      <t:Value>budget</t:Value>
    </t:Term>
  </m:HighlightTerms>
  <m:TotalConversationsInView>2</m:TotalConversationsInView>
  <m:IndexedOffset>2</m:IndexedOffset>
</m:FindConversationResponse>''';

void main() {
  late FakeEwsServer server;

  setUp(() async {
    server = await FakeEwsServer.start();
  });

  tearDown(() async {
    await server.close();
  });

  group('FindConversation', () {
    test('writes the request and parses conversations', () async {
      server.nextResponse = soapEnvelope(_findConversationResponse);
      final service = server.service();

      final view = ConversationIndexedItemView.withPageSizeAndOffset(10, 5)
        ..Traversal = ConversationQueryTraversal.Deep
        ..ViewFilter = ViewFilter.Unread
        ..PropertySet = PropertySet(BasePropertySet.IdOnly, [
          ConversationSchema.Topic,
          ConversationSchema.MessageCount,
        ]);
      final request = FindConversationRequest(service)
        ..View = view
        ..FolderId = FolderIdWrapper(
          FolderId.fromWellKnownFolder(WellKnownFolderName.Inbox),
        )
        ..QueryString = 'budget'
        ..ReturnHighlightTerms = true
        ..MailboxScope = MailboxSearchLocation.PrimaryOnly;

      final response = await request.Execute();

      // Request XML.
      final doc = server.lastRequest;
      final find = elements(doc, 'FindConversation').single;
      expect(find.name.namespaceUri, ewsMessagesNs);
      expect(find.getAttribute('Traversal'), 'Deep');
      expect(find.getAttribute('ViewFilter'), 'Unread');

      final children = find.childElements.map((e) => e.name.local).toList();
      expect(children, [
        'IndexedPageItemView',
        'ParentFolderId',
        'MailboxScope',
        'QueryString',
        'ConversationShape',
      ]);

      final pageView = elements(find, 'IndexedPageItemView').single;
      expect(pageView.name.namespaceUri, ewsMessagesNs);
      expect(pageView.getAttribute('MaxEntriesReturned'), '10');
      expect(pageView.getAttribute('Offset'), '5');
      expect(pageView.getAttribute('BasePoint'), 'Beginning');

      final parent = elements(find, 'ParentFolderId').single;
      expect(parent.name.namespaceUri, ewsMessagesNs);
      final distinguished = elements(parent, 'DistinguishedFolderId').single;
      expect(distinguished.name.namespaceUri, ewsTypesNs);
      expect(distinguished.getAttribute('Id'), 'inbox');

      expect(elements(find, 'MailboxScope').single.innerText, 'PrimaryOnly');
      final queryString = elements(find, 'QueryString').single;
      expect(queryString.innerText, 'budget');
      expect(queryString.getAttribute('ReturnHighlightTerms'), 'true');

      final shape = elements(find, 'ConversationShape').single;
      expect(shape.name.namespaceUri, ewsMessagesNs);
      expect(elements(shape, 'BaseShape').single.innerText, 'IdOnly');
      expect(
        elements(shape, 'FieldURI').map((e) => e.getAttribute('FieldURI')),
        ['conversation:ConversationTopic', 'conversation:MessageCount'],
      );

      // Parsed result.
      expect(response.Results.TotalCount, 2);
      expect(response.Results.IndexedOffset, 2);
      expect(response.Results.HighlightTerms, hasLength(1));
      expect(response.Results.HighlightTerms.single.Scope, 'Subject');
      expect(response.Results.HighlightTerms.single.Value, 'budget');

      expect(response.Conversations, hasLength(2));
      final conversation = response.Conversations.first;
      expect(conversation.Id!.UniqueId, _conversationId);
      expect(conversation.Topic, 'Quarterly budget');
      expect(conversation.UniqueRecipients!.toList(), [
        'Alice Smith',
        'Bob Jones',
      ]);
      expect(conversation.GlobalUniqueRecipients!.toList(), ['Alice Smith']);
      expect(conversation.UniqueUnreadSenders!.toList(), ['Bob Jones']);
      expect(conversation.GlobalUniqueUnreadSenders, isNull);
      expect(conversation.UniqueSenders!.toList(), ['Bob Jones']);
      expect(
        conversation.LastDeliveryTime!.toUtc(),
        DateTime.utc(2026, 11, 30, 10, 15),
      );
      expect(
        conversation.GlobalLastDeliveryTime!.toUtc(),
        DateTime.utc(2026, 11, 30, 11, 20, 30),
      );
      expect(conversation.Categories!.toList(), ['Finance']);
      expect(conversation.GlobalCategories, isNull);
      expect(conversation.FlagStatus, ConversationFlagStatus.Flagged);
      expect(conversation.GlobalFlagStatus, ConversationFlagStatus.Complete);
      expect(conversation.HasAttachments, isTrue);
      expect(conversation.GlobalHasAttachments, isFalse);
      expect(conversation.MessageCount, 3);
      expect(conversation.GlobalMessageCount, 4);
      expect(conversation.UnreadCount, 1);
      expect(conversation.GlobalUnreadCount, 2);
      expect(conversation.Size, 45120);
      expect(conversation.GlobalSize, 60000);
      expect(conversation.ItemClasses!.toList(), ['IPM.Note']);
      expect(conversation.Importance, Importance.High);
      expect(conversation.GlobalImportance, Importance.Normal);
      expect(conversation.ItemIds!.Count, 2);
      expect(conversation.ItemIds![1].UniqueId, 'AAMkItem2');
      expect(conversation.ItemIds![1].ChangeKey, 'CQAAAA2');
      expect(conversation.GlobalItemIds!.Count, 1);
      expect(conversation.Preview, 'Please review the attached numbers');
      expect(conversation.IconIndex, IconIndex.MailReplied);
      expect(conversation.GlobalIconIndex, IconIndex.MailRead);
      expect(conversation.HasIrm, isFalse);

      final second = response.Conversations[1];
      expect(second.Id!.UniqueId, 'AAQkSecond');
      expect(second.Topic, 'Lunch');
      // Optional properties fall back to their C# defaults.
      expect(second.UnreadCount, 0);
      expect(second.FlagStatus, ConversationFlagStatus.NotFlagged);
      expect(second.Categories, isNull);
    });

    test('Conversation action methods build ApplyConversationAction', () async {
      server.nextResponse = soapEnvelope(_findConversationResponse);
      final service = server.service();
      final response =
          await (FindConversationRequest(service)
                ..View = ConversationIndexedItemView.withPageSize(10)
                ..FolderId = FolderIdWrapper(
                  FolderId.fromWellKnownFolder(WellKnownFolderName.Inbox),
                ))
              .Execute();
      final conversation = response.Conversations.first;

      server.nextResponse = soapEnvelope('''
<m:ApplyConversationActionResponse>
  <m:ResponseMessages>
    <m:ApplyConversationActionResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
    </m:ApplyConversationActionResponseMessage>
  </m:ResponseMessages>
</m:ApplyConversationActionResponse>''');

      await conversation.MoveItemsInConversation(
        FolderId.fromWellKnownFolder(WellKnownFolderName.Inbox),
        FolderId.fromUniqueId('AAMkArchive'),
      );

      var action = elements(server.lastRequest, 'ConversationAction').single;
      expect(action.childElements.map((e) => e.name.local).toList(), [
        'Action',
        'ConversationId',
        'ContextFolderId',
        'ConversationLastSyncTime',
        'DestinationFolderId',
      ]);
      expect(elements(action, 'Action').single.innerText, 'Move');
      expect(
        elements(action, 'ConversationId').single.getAttribute('Id'),
        _conversationId,
      );
      expect(
        elements(
          elements(action, 'ContextFolderId').single,
          'DistinguishedFolderId',
        ).single.getAttribute('Id'),
        'inbox',
      );
      expect(
        elements(action, 'ConversationLastSyncTime').single.innerText,
        startsWith('2026-11-30T11:20:30'),
      );
      expect(
        elements(
          elements(action, 'DestinationFolderId').single,
          'FolderId',
        ).single.getAttribute('Id'),
        'AAMkArchive',
      );

      await conversation.EnableAlwaysCategorizeItems(['Finance'], true);
      action = elements(server.lastRequest, 'ConversationAction').single;
      expect(action.childElements.map((e) => e.name.local).toList(), [
        'Action',
        'ConversationId',
        'ProcessRightAway',
        'Categories',
      ]);
      expect(elements(action, 'Action').single.innerText, 'AlwaysCategorize');
      expect(elements(action, 'ProcessRightAway').single.innerText, 'true');
      expect(
        elements(
          elements(action, 'Categories').single,
          'String',
        ).map((e) => e.innerText).toList(),
        ['Finance'],
      );

      await conversation.FlagItems(
        null,
        DateTime.utc(2026, 12, 1, 9),
        DateTime.utc(2026, 12, 5, 17),
      );
      action = elements(server.lastRequest, 'ConversationAction').single;
      expect(elements(action, 'Action').single.innerText, 'Flag');
      expect(elements(action, 'ContextFolderId'), isEmpty);
      final flag = elements(action, 'Flag').single;
      expect(elements(flag, 'FlagStatus').single.innerText, 'Flagged');
      expect(
        elements(flag, 'StartDate').single.innerText,
        startsWith('2026-12-01T09:00:00'),
      );
      expect(
        elements(flag, 'DueDate').single.innerText,
        startsWith('2026-12-05T17:00:00'),
      );
    });
  });

  group('GetConversationItems', () {
    test('writes the request and parses conversation nodes', () async {
      server.nextResponse = soapEnvelope('''
<m:GetConversationItemsResponse>
  <m:ResponseMessages>
    <m:GetConversationItemsResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Conversation>
        <t:ConversationId Id="$_conversationId"/>
        <t:SyncState>AAAAAQ==</t:SyncState>
        <t:ConversationNodes>
          <t:ConversationNode>
            <t:InternetMessageId>&lt;root@contoso.com&gt;</t:InternetMessageId>
            <t:Items>
              <t:Message>
                <t:ItemId Id="AAMkItem1" ChangeKey="CQAAAA1"/>
                <t:Subject>Quarterly budget</t:Subject>
              </t:Message>
            </t:Items>
          </t:ConversationNode>
          <t:ConversationNode>
            <t:InternetMessageId>&lt;reply@contoso.com&gt;</t:InternetMessageId>
            <t:ParentInternetMessageId>&lt;root@contoso.com&gt;</t:ParentInternetMessageId>
            <t:Items>
              <t:Message>
                <t:ItemId Id="AAMkItem2" ChangeKey="CQAAAA2"/>
                <t:Subject>RE: Quarterly budget</t:Subject>
              </t:Message>
            </t:Items>
          </t:ConversationNode>
        </t:ConversationNodes>
      </m:Conversation>
    </m:GetConversationItemsResponseMessage>
  </m:ResponseMessages>
</m:GetConversationItemsResponse>''');
      final service = server.service();

      final request =
          GetConversationItemsRequest(
              service,
              ServiceErrorHandling.ReturnErrors,
            )
            ..Conversations = [
              ConversationRequest.withConversationIdAndSyncState(
                ConversationId.fromUniqueId(_conversationId),
                'AAAAAA==',
              ),
            ]
            ..ItemProperties = PropertySet(BasePropertySet.IdOnly, [
              ItemSchema.Subject,
            ])
            ..FoldersToIgnore = FolderIdCollection.withFolderIds([
              FolderId.fromWellKnownFolder(WellKnownFolderName.DeletedItems),
            ])
            ..MaxItemsToReturn = 20
            ..SortOrder = ConversationSortOrder.TreeOrderDescending
            ..MailboxScope = MailboxSearchLocation.All;

      final responses = await request.Execute();

      // Request XML.
      final get = elements(server.lastRequest, 'GetConversationItems').single;
      expect(get.name.namespaceUri, ewsMessagesNs);
      expect(get.childElements.map((e) => e.name.local).toList(), [
        'ItemShape',
        'FoldersToIgnore',
        'MaxItemsToReturn',
        'SortOrder',
        'MailboxScope',
        'Conversations',
      ]);
      final shape = elements(get, 'ItemShape').single;
      expect(elements(shape, 'BaseShape').single.innerText, 'IdOnly');
      expect(
        elements(shape, 'FieldURI').single.getAttribute('FieldURI'),
        'item:Subject',
      );
      final ignore = elements(get, 'FoldersToIgnore').single;
      expect(ignore.name.namespaceUri, ewsMessagesNs);
      expect(
        elements(ignore, 'DistinguishedFolderId').single.getAttribute('Id'),
        'deleteditems',
      );
      expect(elements(get, 'MaxItemsToReturn').single.innerText, '20');
      expect(
        elements(get, 'SortOrder').single.innerText,
        'TreeOrderDescending',
      );
      expect(elements(get, 'MailboxScope').single.innerText, 'All');
      final conversations = elements(get, 'Conversations').single;
      expect(conversations.name.namespaceUri, ewsMessagesNs);
      final conversation = conversations.childElements.single;
      expect(conversation.name.local, 'Conversation');
      expect(conversation.name.namespaceUri, ewsTypesNs);
      final id = elements(conversation, 'ConversationId').single;
      expect(id.name.namespaceUri, ewsTypesNs);
      expect(id.getAttribute('Id'), _conversationId);
      expect(elements(conversation, 'SyncState').single.innerText, 'AAAAAA==');

      // Parsed result.
      expect(responses.Count, 1);
      final response = responses[0];
      expect(response.Result, ServiceResult.Success);
      final result = response.Conversation!;
      expect(result.ConversationId!.UniqueId, _conversationId);
      expect(result.SyncState, 'AAAAAQ==');
      final nodes = result.ConversationNodes!;
      expect(nodes.Count, 2);
      expect(nodes[0].InternetMessageId, '<root@contoso.com>');
      expect(nodes[0].ParentInternetMessageId, isNull);
      expect(nodes[0].Items, hasLength(1));
      expect(nodes[0].Items!.single, isA<EmailMessage>());
      expect(nodes[0].Items!.single.Id!.UniqueId, 'AAMkItem1');
      expect(nodes[0].Items!.single.Subject, 'Quarterly budget');
      expect(nodes[1].InternetMessageId, '<reply@contoso.com>');
      expect(nodes[1].ParentInternetMessageId, '<root@contoso.com>');
      expect(nodes[1].Items!.single.Subject, 'RE: Quarterly budget');
    });

    test('omits FoldersToIgnore and parses empty nodes', () async {
      server.nextResponse = soapEnvelope('''
<m:GetConversationItemsResponse>
  <m:ResponseMessages>
    <m:GetConversationItemsResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Conversation>
        <t:ConversationId Id="$_conversationId"/>
        <t:SyncState>AAAAAg==</t:SyncState>
        <t:ConversationNodes>
          <t:ConversationNode>
            <t:InternetMessageId>&lt;root@contoso.com&gt;</t:InternetMessageId>
            <t:Items/>
          </t:ConversationNode>
        </t:ConversationNodes>
      </m:Conversation>
    </m:GetConversationItemsResponseMessage>
    <m:GetConversationItemsResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Conversation>
        <t:ConversationId Id="AAQkSecond"/>
        <t:ConversationNodes/>
      </m:Conversation>
    </m:GetConversationItemsResponseMessage>
  </m:ResponseMessages>
</m:GetConversationItemsResponse>''');
      final request =
          GetConversationItemsRequest(
              server.service(),
              ServiceErrorHandling.ReturnErrors,
            )
            ..Conversations = [
              ConversationRequest.withConversationIdAndSyncState(
                ConversationId.fromUniqueId(_conversationId),
                null,
              ),
              ConversationRequest()
                ..ConversationId = ConversationId.fromUniqueId('AAQkSecond'),
            ]
            ..ItemProperties = PropertySet(
              BasePropertySet.FirstClassProperties,
              [],
            );

      final responses = await request.Execute();

      final get = elements(server.lastRequest, 'GetConversationItems').single;
      expect(get.childElements.map((e) => e.name.local).toList(), [
        'ItemShape',
        'Conversations',
      ]);
      final written = elements(get, 'Conversation').toList();
      expect(written, hasLength(2));
      expect(elements(written[0], 'SyncState'), isEmpty);
      expect(
        elements(written[1], 'ConversationId').single.getAttribute('Id'),
        'AAQkSecond',
      );

      expect(responses.Count, 2);
      final first = responses[0].Conversation!;
      expect(first.SyncState, 'AAAAAg==');
      expect(first.ConversationNodes!.Count, 1);
      expect(first.ConversationNodes![0].Items, isEmpty);
      final second = responses[1].Conversation!;
      expect(second.ConversationId!.UniqueId, 'AAQkSecond');
      expect(second.SyncState, isNull);
      expect(second.ConversationNodes!.Count, 0);
    });

    test('rejects GetConversationItems before Exchange 2013', () {
      expect(
        () => GetConversationItemsRequest(
          server.service(ExchangeVersion.Exchange2010_SP2),
          ServiceErrorHandling.ReturnErrors,
        ),
        throwsA(isA<ServiceVersionException>()),
      );
    });
  });

  group('FindConversation edge cases', () {
    test('parses empty Conversations and empty HighlightTerms', () async {
      server.nextResponse = soapEnvelope('''
<m:FindConversationResponse ResponseClass="Success">
  <m:ResponseCode>NoError</m:ResponseCode>
  <m:Conversations/>
  <m:HighlightTerms/>
  <m:TotalConversationsInView>0</m:TotalConversationsInView>
  <m:IndexedOffset>0</m:IndexedOffset>
</m:FindConversationResponse>''');
      final response =
          await (FindConversationRequest(server.service())
                ..View = ConversationIndexedItemView.withPageSize(10)
                ..FolderId = FolderIdWrapper(
                  FolderId.fromWellKnownFolder(WellKnownFolderName.Inbox),
                )
                ..QueryString = 'nothing'
                ..ReturnHighlightTerms = true)
              .Execute();

      expect(response.Conversations, isEmpty);
      expect(response.Results.HighlightTerms, isEmpty);
      expect(response.Results.TotalCount, 0);
      expect(response.Results.IndexedOffset, 0);
    });

    test('parses a response without HighlightTerms', () async {
      server.nextResponse = soapEnvelope('''
<m:FindConversationResponse ResponseClass="Success">
  <m:ResponseCode>NoError</m:ResponseCode>
  <m:Conversations>
    <t:Conversation>
      <t:ConversationId Id="AAQkOnly"/>
      <t:ConversationTopic>Only</t:ConversationTopic>
      <t:UniqueRecipients/>
      <t:MessageCount>1</t:MessageCount>
    </t:Conversation>
  </m:Conversations>
  <m:TotalConversationsInView>7</m:TotalConversationsInView>
  <m:IndexedOffset>1</m:IndexedOffset>
</m:FindConversationResponse>''');
      final response =
          await (FindConversationRequest(server.service())
                ..View = ConversationIndexedItemView.withPageSize(1)
                ..FolderId = FolderIdWrapper(
                  FolderId.fromWellKnownFolder(WellKnownFolderName.Inbox),
                ))
              .Execute();

      expect(response.Conversations, hasLength(1));
      expect(response.Conversations.single.Id!.UniqueId, 'AAQkOnly');
      expect(response.Conversations.single.Topic, 'Only');
      expect(response.Conversations.single.MessageCount, 1);
      expect(response.Results.HighlightTerms, isEmpty);
      expect(response.Results.TotalCount, 7);
      expect(response.Results.IndexedOffset, 1);
    });

    test('Exchange2010_SP1 request omits ConversationShape', () async {
      server.nextResponse = soapEnvelope('''
<m:FindConversationResponse ResponseClass="Success">
  <m:ResponseCode>NoError</m:ResponseCode>
  <m:Conversations/>
</m:FindConversationResponse>''');
      final view = ConversationIndexedItemView.withPageSize(5)
        ..PropertySet = PropertySet(BasePropertySet.IdOnly, [
          ConversationSchema.Topic,
        ]);
      view.OrderBy.Add(
        ConversationSchema.LastDeliveryTime,
        SortDirection.Descending,
      );
      final response =
          await (FindConversationRequest(
                  server.service(ExchangeVersion.Exchange2010_SP1),
                )
                ..View = view
                ..FolderId = FolderIdWrapper(
                  FolderId.fromWellKnownFolder(WellKnownFolderName.Inbox),
                ))
              .Execute();

      final find = elements(server.lastRequest, 'FindConversation').single;
      expect(find.childElements.map((e) => e.name.local).toList(), [
        'IndexedPageItemView',
        'SortOrder',
        'ParentFolderId',
      ]);
      expect(find.getAttribute('Traversal'), isNull);
      final sortOrder = elements(find, 'SortOrder').single;
      expect(sortOrder.name.namespaceUri, ewsMessagesNs);
      final fieldOrder = elements(sortOrder, 'FieldOrder').single;
      expect(fieldOrder.getAttribute('Order'), 'Descending');
      expect(
        elements(fieldOrder, 'FieldURI').single.getAttribute('FieldURI'),
        'conversation:LastDeliveryTime',
      );
      expect(response.Conversations, isEmpty);
      expect(response.Results.TotalCount, isNull);
    });
  });

  group('Conversation one-time actions', () {
    const okResponse = '''
<m:ApplyConversationActionResponse>
  <m:ResponseMessages>
    <m:ApplyConversationActionResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
    </m:ApplyConversationActionResponseMessage>
  </m:ResponseMessages>
</m:ApplyConversationActionResponse>''';

    Future<Conversation> findOne(
      ExchangeService service, [
      String fixture = _findConversationResponse,
    ]) async {
      server.nextResponse = soapEnvelope(fixture);
      final response =
          await (FindConversationRequest(service)
                ..View = ConversationIndexedItemView.withPageSize(10)
                ..FolderId = FolderIdWrapper(
                  FolderId.fromWellKnownFolder(WellKnownFolderName.Inbox),
                ))
              .Execute();
      return response.Conversations.first;
    }

    test('DeleteItems, SetRetentionPolicy and ClearItemFlags', () async {
      final conversation = await findOne(server.service());

      server.nextResponse = soapEnvelope(okResponse);
      await conversation.DeleteItems(null, DeleteMode.SoftDelete);
      var action = elements(server.lastRequest, 'ConversationAction').single;
      expect(action.childElements.map((e) => e.name.local).toList(), [
        'Action',
        'ConversationId',
        'ConversationLastSyncTime',
        'DeleteType',
      ]);
      expect(elements(action, 'DeleteType').single.innerText, 'SoftDelete');

      server.nextResponse = soapEnvelope(okResponse);
      await conversation.SetRetentionPolicyForItemsInConversation(
        null,
        RetentionType.Delete,
        null,
      );
      action = elements(server.lastRequest, 'ConversationAction').single;
      expect(elements(action, 'Action').single.innerText, 'SetRetentionPolicy');
      expect(
        elements(action, 'RetentionPolicyType').single.innerText,
        'Delete',
      );
      expect(elements(action, 'RetentionPolicyTagId'), isEmpty);

      server.nextResponse = soapEnvelope(okResponse);
      await conversation.ClearItemFlags(null);
      action = elements(server.lastRequest, 'ConversationAction').single;
      final flag = elements(action, 'Flag').single;
      expect(flag.name.namespaceUri, ewsTypesNs);
      expect(elements(flag, 'FlagStatus').single.innerText, 'NotFlagged');
    });

    test('error response is thrown by the instance method', () async {
      final conversation = await findOne(server.service());
      server.nextResponse = soapEnvelope('''
<m:ApplyConversationActionResponse>
  <m:ResponseMessages>
    <m:ApplyConversationActionResponseMessage ResponseClass="Error">
      <m:MessageText>The specified object was not found in the store.</m:MessageText>
      <m:ResponseCode>ErrorItemNotFound</m:ResponseCode>
      <m:DescriptiveLinkKey>0</m:DescriptiveLinkKey>
    </m:ApplyConversationActionResponseMessage>
  </m:ResponseMessages>
</m:ApplyConversationActionResponse>''');
      await expectLater(
        conversation.EnableAlwaysDeleteItems(true),
        throwsA(isA<ServiceResponseException>()),
      );
    });

    test('Exchange2013-only actions are rejected on 2010 SP1', () async {
      // Exchange 2010 SP1 only returns the 2010 conversation properties.
      final conversation = await findOne(
        server.service(ExchangeVersion.Exchange2010_SP1),
        '''
<m:FindConversationResponse ResponseClass="Success">
  <m:ResponseCode>NoError</m:ResponseCode>
  <m:Conversations>
    <t:Conversation>
      <t:ConversationId Id="$_conversationId"/>
      <t:ConversationTopic>Quarterly budget</t:ConversationTopic>
      <t:GlobalLastDeliveryTime>2026-11-30T11:20:30Z</t:GlobalLastDeliveryTime>
      <t:MessageCount>3</t:MessageCount>
    </t:Conversation>
  </m:Conversations>
</m:FindConversationResponse>''',
      );
      final sent = server.requests.length;
      await expectLater(
        conversation.FlagItemsComplete(null, null),
        throwsA(isA<ServiceVersionException>()),
      );
      await expectLater(
        conversation.SetReadStateForItemsInConversationWithSuppressReadReceipts(
          null,
          true,
          true,
        ),
        throwsA(isA<ServiceVersionException>()),
      );
      expect(server.requests.length, sent);
    });
  });

  group('FindConversation version checks', () {
    test('rejects QueryString before Exchange 2013', () async {
      final request =
          FindConversationRequest(
              server.service(ExchangeVersion.Exchange2010_SP2),
            )
            ..View = ConversationIndexedItemView.withPageSize(10)
            ..FolderId = FolderIdWrapper(
              FolderId.fromWellKnownFolder(WellKnownFolderName.Inbox),
            )
            ..QueryString = 'budget';

      await expectLater(
        request.Execute(),
        throwsA(isA<ServiceVersionException>()),
      );
      expect(server.requests, isEmpty);
    });
  });

  group('ApplyConversationAction', () {
    test('writes every action type and parses the responses', () async {
      server.nextResponse = soapEnvelope('''
<m:ApplyConversationActionResponse>
  <m:ResponseMessages>
    <m:ApplyConversationActionResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
    </m:ApplyConversationActionResponseMessage>
    <m:ApplyConversationActionResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
    </m:ApplyConversationActionResponseMessage>
    <m:ApplyConversationActionResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
    </m:ApplyConversationActionResponseMessage>
    <m:ApplyConversationActionResponseMessage ResponseClass="Error">
      <m:MessageText>The specified object was not found in the store.</m:MessageText>
      <m:ResponseCode>ErrorItemNotFound</m:ResponseCode>
      <m:DescriptiveLinkKey>0</m:DescriptiveLinkKey>
    </m:ApplyConversationActionResponseMessage>
  </m:ResponseMessages>
</m:ApplyConversationActionResponse>''');
      final service = server.service();

      final request = ApplyConversationActionRequest(
        service,
        ServiceErrorHandling.ReturnErrors,
      );
      request.ConversationActions.addAll([
        ConversationAction()
          ..Action = ConversationActionType.AlwaysDelete
          ..ConversationId = ConversationId.fromUniqueId('conv-1')
          ..ProcessRightAway = false
          ..EnableAlwaysDelete = true,
        ConversationAction()
          ..Action = ConversationActionType.SetReadState
          ..ConversationId = ConversationId.fromUniqueId('conv-2')
          ..ContextFolderId = FolderIdWrapper(
            FolderId.fromWellKnownFolder(WellKnownFolderName.Inbox),
          )
          ..IsRead = true
          ..SuppressReadReceipts = true,
        ConversationAction()
          ..Action = ConversationActionType.SetRetentionPolicy
          ..ConversationId = ConversationId.fromUniqueId('conv-3')
          ..RetentionPolicyType = RetentionType.Archive
          ..RetentionPolicyTagId = Uuid('5a3e1f5c-7c0e-4d8b-9a33-5c0f2b9d1e10'),
        ConversationAction()
          ..Action = ConversationActionType.Delete
          ..ConversationId = ConversationId.fromUniqueId('conv-4')
          ..ConversationLastSyncTime = DateTime.utc(2026, 11, 30, 8)
          ..DeleteType = DeleteMode.MoveToDeletedItems,
      ]);

      final responses = await request.Execute();

      final apply = elements(
        server.lastRequest,
        'ApplyConversationAction',
      ).single;
      expect(apply.name.namespaceUri, ewsMessagesNs);
      final container = apply.childElements.single;
      expect(container.name.local, 'ConversationActions');
      expect(container.name.namespaceUri, ewsMessagesNs);
      final actions = container.childElements.toList();
      expect(actions, hasLength(4));
      for (final a in actions) {
        expect(a.name.local, 'ConversationAction');
        expect(a.name.namespaceUri, ewsTypesNs);
      }

      List<String> names(xml.XmlElement e) =>
          e.childElements.map((c) => c.name.local).toList();
      String text(xml.XmlElement e, String name) =>
          elements(e, name).single.innerText;

      expect(names(actions[0]), [
        'Action',
        'ConversationId',
        'ProcessRightAway',
        'EnableAlwaysDelete',
      ]);
      expect(text(actions[0], 'Action'), 'AlwaysDelete');
      expect(
        elements(actions[0], 'ConversationId').single.getAttribute('Id'),
        'conv-1',
      );
      expect(text(actions[0], 'ProcessRightAway'), 'false');
      expect(text(actions[0], 'EnableAlwaysDelete'), 'true');

      expect(names(actions[1]), [
        'Action',
        'ConversationId',
        'ContextFolderId',
        'IsRead',
        'SuppressReadReceipts',
      ]);
      expect(text(actions[1], 'Action'), 'SetReadState');
      expect(text(actions[1], 'IsRead'), 'true');
      expect(text(actions[1], 'SuppressReadReceipts'), 'true');

      expect(names(actions[2]), [
        'Action',
        'ConversationId',
        'RetentionPolicyType',
        'RetentionPolicyTagId',
      ]);
      expect(text(actions[2], 'RetentionPolicyType'), 'Archive');
      expect(
        text(actions[2], 'RetentionPolicyTagId'),
        '5a3e1f5c-7c0e-4d8b-9a33-5c0f2b9d1e10',
      );

      expect(names(actions[3]), [
        'Action',
        'ConversationId',
        'ConversationLastSyncTime',
        'DeleteType',
      ]);
      expect(text(actions[3], 'Action'), 'Delete');
      expect(
        text(actions[3], 'ConversationLastSyncTime'),
        startsWith('2026-11-30T08:00:00'),
      );
      expect(text(actions[3], 'DeleteType'), 'MoveToDeletedItems');

      expect(responses.Count, 4);
      expect(responses[0].Result, ServiceResult.Success);
      expect(responses[2].Result, ServiceResult.Success);
      expect(responses[3].Result, ServiceResult.Error);
      expect(responses[3].ErrorCode, ServiceError.ErrorItemNotFound);
      expect(
        responses[3].ErrorMessage,
        'The specified object was not found in the store.',
      );
    });

    test('AlwaysCategorize omits empty categories', () async {
      server.nextResponse = soapEnvelope('''
<m:ApplyConversationActionResponse>
  <m:ResponseMessages>
    <m:ApplyConversationActionResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
    </m:ApplyConversationActionResponseMessage>
  </m:ResponseMessages>
</m:ApplyConversationActionResponse>''');
      final request = ApplyConversationActionRequest(
        server.service(),
        ServiceErrorHandling.ThrowOnError,
      );
      request.ConversationActions.add(
        ConversationAction()
          ..Action = ConversationActionType.AlwaysCategorize
          ..ConversationId = ConversationId.fromUniqueId('conv-1')
          ..ProcessRightAway = true
          ..Categories = StringList(),
      );

      await request.Execute();

      final action = elements(server.lastRequest, 'ConversationAction').single;
      expect(action.childElements.map((e) => e.name.local).toList(), [
        'Action',
        'ConversationId',
        'ProcessRightAway',
      ]);
    });
  });
}
