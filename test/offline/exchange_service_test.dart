import 'dart:typed_data';

import 'package:ews/ComplexProperties/Availability/OofSettings.dart';
import 'package:ews/ComplexProperties/ConversationId.dart';
import 'package:ews/ComplexProperties/DelegateUser.dart';
import 'package:ews/ComplexProperties/DeleteRuleOperation.dart';
import 'package:ews/ComplexProperties/EmailAddress.dart';
import 'package:ews/ComplexProperties/FolderId.dart';
import 'package:ews/ComplexProperties/ItemId.dart';
import 'package:ews/ComplexProperties/Mailbox.dart';
import 'package:ews/ComplexProperties/UserId.dart';
import 'package:ews/Core/ExchangeService.dart';
import 'package:ews/Core/PropertySet.dart';
import 'package:ews/Core/ServiceObjects/Folders/CalendarFolder.dart';
import 'package:ews/Core/ServiceObjects/Items/Appointment.dart';
import 'package:ews/Core/ServiceObjects/Items/EmailMessage.dart';
import 'package:ews/Enumerations/AvailabilityData.dart';
import 'package:ews/Enumerations/DelegateFolderPermissionLevel.dart';
import 'package:ews/Enumerations/EventType.dart';
import 'package:ews/Enumerations/IdFormat.dart';
import 'package:ews/Enumerations/MeetingRequestsDeliveryScope.dart';
import 'package:ews/Enumerations/OofState.dart';
import 'package:ews/Enumerations/ServiceResult.dart';
import 'package:ews/Enumerations/UserConfigurationProperties.dart';
import 'package:ews/Enumerations/WellKnownFolderName.dart';
import 'package:ews/Exceptions/ArgumentException.dart';
import 'package:ews/Exceptions/ServiceValidationException.dart';
import 'package:ews/Exceptions/ServiceVersionException.dart';
import 'package:ews/Enumerations/ExchangeVersion.dart';
import 'package:ews/Notifications/PullSubscription.dart';
import 'package:ews/Notifications/PushSubscription.dart';
import 'package:ews/Notifications/StreamingSubscription.dart';
import 'package:ews/Search/CalendarView.dart';
import 'package:ews/Search/ConversationIndexedItemView.dart';
import 'package:ews/Search/FolderView.dart';
import 'package:ews/misc/Availability/AttendeeInfo.dart';
import 'package:ews/misc/Availability/TimeWindow.dart';
import 'package:ews/misc/IdConversion/AlternateId.dart';
import 'package:test/test.dart';
import 'package:xml/xml.dart';

import '_fake_ews_server.dart';

String _responseMessages(String operation, String content) => soapEnvelope('''
<m:${operation}Response>
  <m:ResponseMessages>
    <m:${operation}ResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      $content
    </m:${operation}ResponseMessage>
  </m:ResponseMessages>
</m:${operation}Response>''');

String _subscribeResponse() => _responseMessages(
  'Subscribe',
  '<m:SubscriptionId>sub-1</m:SubscriptionId><m:Watermark>wm-0</m:Watermark>',
);

const _conversationId = 'AAQkADConv1=';

void main() {
  late FakeEwsServer server;

  setUp(() async => server = await FakeEwsServer.start());
  tearDown(() => server.close());

  group('items and folders', () {
    test('CopyItem copies one item and returns the new item', () async {
      server.nextResponse = _responseMessages(
        'CopyItem',
        '''
<m:Items><t:Message><t:ItemId Id="AAMkCopy" ChangeKey="CQ1"/></t:Message></m:Items>''',
      );
      final service = server.service();

      final item = await service.CopyItem(
        ItemId.withUniqueId('AAMkSource'),
        FolderId.fromWellKnownFolder(WellKnownFolderName.Drafts),
      );

      final copy = elements(server.lastRequest, 'CopyItem').single;
      expect(copy.namespaceUri, ewsMessagesNs);
      expect(copy.childElements.map((e) => e.localName), [
        'ToFolderId',
        'ItemIds',
      ]);
      expect(
        elements(copy, 'DistinguishedFolderId').single.getAttribute('Id'),
        'drafts',
      );
      expect(elements(copy, 'ItemId').single.getAttribute('Id'), 'AAMkSource');
      expect(elements(copy, 'ReturnNewItemIds'), isEmpty);

      expect(item, isA<EmailMessage>());
      expect(item!.Id!.UniqueId, 'AAMkCopy');
    });

    test('MoveItemsWithReturnNewItemIds returns a response per item', () async {
      server.nextResponse = soapEnvelope('''
<m:MoveItemResponse>
  <m:ResponseMessages>
    <m:MoveItemResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Items><t:Message><t:ItemId Id="AAMkMoved1" ChangeKey="CQ2"/></t:Message></m:Items>
    </m:MoveItemResponseMessage>
    <m:MoveItemResponseMessage ResponseClass="Error">
      <m:MessageText>The specified object was not found in the store.</m:MessageText>
      <m:ResponseCode>ErrorItemNotFound</m:ResponseCode>
      <m:DescriptiveLinkKey>0</m:DescriptiveLinkKey>
      <m:Items/>
    </m:MoveItemResponseMessage>
  </m:ResponseMessages>
</m:MoveItemResponse>''');

      final responses = await server.service().MoveItemsWithReturnNewItemIds(
        [ItemId.withUniqueId('A'), ItemId.withUniqueId('B')],
        FolderId.fromWellKnownFolder(WellKnownFolderName.Inbox),
        true,
      );

      final move = elements(server.lastRequest, 'MoveItem').single;
      expect(elements(move, 'ItemId'), hasLength(2));
      final returnIds = elements(move, 'ReturnNewItemIds').single;
      expect(returnIds.namespaceUri, ewsMessagesNs);
      expect(returnIds.innerText, 'true');

      expect(responses.Count, 2);
      expect(responses[0].Item!.Id!.UniqueId, 'AAMkMoved1');
      expect(responses[1].Result, ServiceResult.Error);
    });

    test(
      'MoveItemsWithReturnNewItemIds is rejected before Exchange2010_SP1',
      () {
        expect(
          () => server
              .service(ExchangeVersion.Exchange2010)
              .MoveItemsWithReturnNewItemIds(
                [ItemId.withUniqueId('A')],
                FolderId.fromWellKnownFolder(WellKnownFolderName.Inbox),
                true,
              ),
          throwsA(isA<ServiceVersionException>()),
        );
      },
    );

    test('Item.Move goes through ExchangeService.MoveItem', () async {
      server.nextResponse = _responseMessages(
        'GetItem',
        '''
<m:Items><t:Message><t:ItemId Id="AAMkOrig" ChangeKey="CQ0"/><t:Subject>Hi</t:Subject></t:Message></m:Items>''',
      );
      final service = server.service();
      final message = await EmailMessage.Bind(
        service,
        ItemId.withUniqueId('AAMkOrig'),
        PropertySet.FirstClassProperties,
      );

      server.nextResponse = _responseMessages(
        'MoveItem',
        '''
<m:Items><t:Message><t:ItemId Id="AAMkMovedOrig" ChangeKey="CQ3"/></t:Message></m:Items>''',
      );
      final moved = await message.MoveWithWellKnownFolderName(
        WellKnownFolderName.DeletedItems,
      );

      final move = elements(server.lastRequest, 'MoveItem').single;
      expect(
        elements(move, 'DistinguishedFolderId').single.getAttribute('Id'),
        'deleteditems',
      );
      expect(elements(move, 'ItemId').single.getAttribute('Id'), 'AAMkOrig');
      expect(moved!.Id!.UniqueId, 'AAMkMovedOrig');
    });

    test('CopyFolder and MoveFolder return the new folder', () async {
      server.responses.addAll([
        _responseMessages(
          'CopyFolder',
          '''
<m:Folders><t:Folder><t:FolderId Id="AAMkFolderCopy" ChangeKey="AQ1"/></t:Folder></m:Folders>''',
        ),
        _responseMessages(
          'MoveFolder',
          '''
<m:Folders><t:CalendarFolder><t:FolderId Id="AAMkCalMoved" ChangeKey="AQ2"/></t:CalendarFolder></m:Folders>''',
        ),
      ]);
      final service = server.service();
      final dest = FolderId.fromWellKnownFolder(
        WellKnownFolderName.MsgFolderRoot,
      );

      final copy = await service.CopyFolder(FolderId.fromUniqueId('F1'), dest);
      final copyRequest = elements(server.lastRequest, 'CopyFolder').single;
      expect(copyRequest.childElements.map((e) => e.localName), [
        'ToFolderId',
        'FolderIds',
      ]);
      expect(elements(copyRequest, 'FolderId').single.getAttribute('Id'), 'F1');
      expect(copy!.Id!.UniqueId, 'AAMkFolderCopy');

      final moved = await service.MoveFolder(FolderId.fromUniqueId('F2'), dest);
      expect(elements(server.lastRequest, 'MoveFolder'), hasLength(1));
      expect(moved, isA<CalendarFolder>());
      expect(moved!.Id!.UniqueId, 'AAMkCalMoved');
    });

    test('MarkAsJunk, MarkAllItemsAsRead and ArchiveItems', () async {
      server.responses.addAll([
        _responseMessages(
          'MarkAsJunk',
          '<m:MovedItemId Id="AAMkJunk" ChangeKey="CQ9"/>',
        ),
        _responseMessages('MarkAllItemsAsRead', ''),
        _responseMessages(
          'ArchiveItem',
          '''
<m:Items><t:Message><t:ItemId Id="AAMkArchived" ChangeKey="CQ7"/></t:Message></m:Items>''',
        ),
      ]);
      final service = server.service();

      final junk = await service.MarkAsJunk(
        [ItemId.withUniqueId('J1')],
        true,
        true,
      );
      final markAsJunk = elements(server.lastRequest, 'MarkAsJunk').single;
      expect(markAsJunk.getAttribute('IsJunk'), 'true');
      expect(markAsJunk.getAttribute('MoveItem'), 'true');
      expect(junk[0].MovedItemId!.UniqueId, 'AAMkJunk');

      await service.MarkAllItemsAsRead(
        FolderId.fromWellKnownFolder(WellKnownFolderName.Inbox),
        true,
        false,
      );
      final markRead = elements(
        server.lastRequest,
        'MarkAllItemsAsRead',
      ).single;
      expect(markRead.childElements.map((e) => e.localName), [
        'ReadFlag',
        'SuppressReadReceipts',
        'FolderIds',
      ]);
      expect(elements(markRead, 'ReadFlag').single.innerText, 'true');

      final archived = await service.ArchiveItems([
        ItemId.withUniqueId('A1'),
      ], FolderId.fromWellKnownFolder(WellKnownFolderName.Inbox));
      final archive = elements(server.lastRequest, 'ArchiveItem').single;
      expect(archive.childElements.map((e) => e.localName), [
        'ArchiveSourceFolderId',
        'ItemIds',
      ]);
      expect(archived[0].Item!.Id!.UniqueId, 'AAMkArchived');
    });

    test('MarkAllItemsAsRead is rejected before Exchange2013', () {
      expect(
        () => server
            .service(ExchangeVersion.Exchange2010_SP2)
            .MarkAllItemsAsRead(
              FolderId.fromWellKnownFolder(WellKnownFolderName.Inbox),
              true,
              false,
            ),
        throwsA(isA<ServiceVersionException>()),
      );
    });

    test('FindFoldersWithWellKnownFolderAndView and BindToFolders', () async {
      server.responses.addAll([
        soapEnvelope('''
<m:FindFolderResponse>
  <m:ResponseMessages>
    <m:FindFolderResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:RootFolder TotalItemsInView="1" IncludesLastItemInRange="true">
        <t:Folders>
          <t:Folder>
            <t:FolderId Id="AAMkSub" ChangeKey="AQ3"/>
            <t:DisplayName>Projects</t:DisplayName>
          </t:Folder>
        </t:Folders>
      </m:RootFolder>
    </m:FindFolderResponseMessage>
  </m:ResponseMessages>
</m:FindFolderResponse>'''),
        soapEnvelope('''
<m:GetFolderResponse>
  <m:ResponseMessages>
    <m:GetFolderResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Folders><t:Folder><t:FolderId Id="AAMkSub" ChangeKey="AQ3"/><t:DisplayName>Projects</t:DisplayName></t:Folder></m:Folders>
    </m:GetFolderResponseMessage>
    <m:GetFolderResponseMessage ResponseClass="Error">
      <m:MessageText>The specified folder could not be found in the store.</m:MessageText>
      <m:ResponseCode>ErrorFolderNotFound</m:ResponseCode>
      <m:DescriptiveLinkKey>0</m:DescriptiveLinkKey>
    </m:GetFolderResponseMessage>
  </m:ResponseMessages>
</m:GetFolderResponse>'''),
      ]);
      final service = server.service();

      final results = await service.FindFoldersWithWellKnownFolderAndView(
        WellKnownFolderName.Inbox,
        FolderView.withPageSize(10),
      );
      final findFolder = elements(server.lastRequest, 'FindFolder').single;
      expect(elements(findFolder, 'Restriction'), isEmpty);
      expect(
        elements(findFolder, 'DistinguishedFolderId').single.getAttribute('Id'),
        'inbox',
      );
      expect(results.Folders.single.DisplayName, 'Projects');

      final bound = await service.BindToFolders([
        FolderId.fromUniqueId('AAMkSub'),
        FolderId.fromUniqueId('missing'),
      ], PropertySet.FirstClassProperties);
      expect(elements(server.lastRequest, 'FolderId'), hasLength(2));
      expect(bound[0].Folder!.DisplayName, 'Projects');
      expect(bound[1].Result, ServiceResult.Error);
    });

    test('CreateItems rejects items that already exist', () async {
      server.nextResponse = _responseMessages(
        'GetItem',
        '''
<m:Items><t:Message><t:ItemId Id="AAMkExisting" ChangeKey="CQ0"/></t:Message></m:Items>''',
      );
      final service = server.service();
      final existing = await EmailMessage.Bind(
        service,
        ItemId.withUniqueId('AAMkExisting'),
        PropertySet.FirstClassProperties,
      );
      expect(
        () => service.CreateItems([existing], null, null, null),
        throwsA(isA<ServiceValidationException>()),
      );
    });

    test('FindAppointments writes a CalendarView', () async {
      server.nextResponse = soapEnvelope('''
<m:FindItemResponse>
  <m:ResponseMessages>
    <m:FindItemResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:RootFolder TotalItemsInView="1" IncludesLastItemInRange="true">
        <t:Items>
          <t:CalendarItem>
            <t:ItemId Id="AAMkAppt" ChangeKey="DwA"/>
            <t:Subject>Standup</t:Subject>
          </t:CalendarItem>
        </t:Items>
      </m:RootFolder>
    </m:FindItemResponseMessage>
  </m:ResponseMessages>
</m:FindItemResponse>''');

      final results = await server
          .service()
          .FindAppointmentsWithWellKnownFolder(
            WellKnownFolderName.Calendar,
            CalendarView(DateTime.utc(2026, 12, 1), DateTime.utc(2026, 12, 8)),
          );

      final view = elements(server.lastRequest, 'CalendarView').single;
      expect(view.namespaceUri, ewsMessagesNs);
      expect(view.getAttribute('StartDate'), startsWith('2026-12-01'));
      expect(view.getAttribute('EndDate'), startsWith('2026-12-08'));
      expect(results.Items.single, isA<Appointment>());
      expect(results.Items.single.Subject, 'Standup');
    });

    test('GetAttachmentsWithIds writes the attachment ids', () async {
      server.nextResponse = _responseMessages('GetAttachment', '''
<m:Attachments>
  <t:FileAttachment>
    <t:AttachmentId Id="att-1"/>
    <t:Name>notes.txt</t:Name>
    <t:Content>aGVsbG8=</t:Content>
  </t:FileAttachment>
</m:Attachments>''');

      final responses = await server.service().GetAttachmentsWithIds(
        ['att-1'],
        null,
        null,
      );

      final ids = elements(server.lastRequest, 'AttachmentId');
      expect(ids.single.getAttribute('Id'), 'att-1');
      expect(ids.single.namespaceUri, ewsTypesNs);
      expect(responses[0].Result, ServiceResult.Success);
      expect(responses[0].Attachment!.Name, 'notes.txt');
    });
  });

  group('conversations', () {
    test('FindConversation parses conversations', () async {
      server.nextResponse = soapEnvelope('''
<m:FindConversationResponse ResponseClass="Success">
  <m:ResponseCode>NoError</m:ResponseCode>
  <m:Conversations>
    <t:Conversation>
      <t:ConversationId Id="$_conversationId"/>
      <t:ConversationTopic>Quarterly budget</t:ConversationTopic>
      <t:MessageCount>3</t:MessageCount>
    </t:Conversation>
  </m:Conversations>
</m:FindConversationResponse>''');

      final conversations = await server.service().FindConversation(
        ConversationIndexedItemView.withPageSize(10),
        FolderId.fromWellKnownFolder(WellKnownFolderName.Inbox),
      );

      final request = elements(server.lastRequest, 'FindConversation').single;
      expect(request.namespaceUri, ewsMessagesNs);
      expect(
        elements(request, 'DistinguishedFolderId').single.getAttribute('Id'),
        'inbox',
      );
      expect(conversations.single.Topic, 'Quarterly budget');
      expect(conversations.single.Id!.UniqueId, _conversationId);
    });

    test('EnableAlwaysCategorize and MoveItemsInConversations', () async {
      server.responses.addAll([
        _responseMessages('ApplyConversationAction', ''),
        _responseMessages('ApplyConversationAction', ''),
      ]);
      final service = server.service();
      final id = ConversationId.fromUniqueId(_conversationId);

      final categorize =
          await service.EnableAlwaysCategorizeItemsInConversations(
            [id],
            ['Finance', 'Q4'],
            true,
          );
      var action = elements(server.lastRequest, 'ConversationAction').single;
      expect(action.namespaceUri, ewsTypesNs);
      expect(elements(action, 'Action').single.innerText, 'AlwaysCategorize');
      expect(elements(action, 'String').map((e) => e.innerText), [
        'Finance',
        'Q4',
      ]);
      expect(elements(action, 'ProcessRightAway').single.innerText, 'true');
      expect(categorize[0].Result, ServiceResult.Success);

      await service.MoveItemsInConversations(
        [MapEntry(id, null)],
        FolderId.fromWellKnownFolder(WellKnownFolderName.Inbox),
        FolderId.fromWellKnownFolder(WellKnownFolderName.ArchiveInbox),
      );
      action = elements(server.lastRequest, 'ConversationAction').single;
      expect(elements(action, 'Action').single.innerText, 'Move');
      expect(
        elements(
          elements(action, 'ContextFolderId').single,
          'DistinguishedFolderId',
        ).single.getAttribute('Id'),
        'inbox',
      );
      expect(
        elements(
          elements(action, 'DestinationFolderId').single,
          'DistinguishedFolderId',
        ).single.getAttribute('Id'),
        'archiveinbox',
      );
    });
  });

  group('availability', () {
    test('GetUserOofSettings and SetUserOofSettings', () async {
      server.responses.addAll([
        soapEnvelope('''
<m:GetUserOofSettingsResponse>
  <m:ResponseMessage ResponseClass="Success">
    <m:ResponseCode>NoError</m:ResponseCode>
  </m:ResponseMessage>
  <t:OofSettings>
    <t:OofState>Enabled</t:OofState>
    <t:ExternalAudience>All</t:ExternalAudience>
    <t:InternalReply xml:lang="en-US"><t:Message>Away</t:Message></t:InternalReply>
    <t:ExternalReply xml:lang="en-US"><t:Message>Away</t:Message></t:ExternalReply>
  </t:OofSettings>
  <m:AllowExternalOof>All</m:AllowExternalOof>
</m:GetUserOofSettingsResponse>'''),
        soapEnvelope('''
<m:SetUserOofSettingsResponse>
  <m:ResponseMessage ResponseClass="Success">
    <m:ResponseCode>NoError</m:ResponseCode>
  </m:ResponseMessage>
</m:SetUserOofSettingsResponse>'''),
      ]);
      final service = server.service();

      final settings = await service.GetUserOofSettings('user@contoso.com');
      final get = elements(server.lastRequest, 'GetUserOofSettingsRequest');
      expect(
        elements(get.single, 'Address').single.innerText,
        'user@contoso.com',
      );
      expect(settings.State, OofState.Enabled);
      expect(settings.InternalReply!.Message, 'Away');

      settings.State = OofState.Disabled;
      await service.SetUserOofSettings('user@contoso.com', settings);
      final set = elements(
        server.lastRequest,
        'SetUserOofSettingsRequest',
      ).single;
      expect(elements(set, 'OofState').single.innerText, 'Disabled');
    });

    test('GetUserAvailability defaults the options', () async {
      server.nextResponse = soapEnvelope('''
<m:GetUserAvailabilityResponse>
  <m:FreeBusyResponseArray>
    <m:FreeBusyResponse>
      <m:ResponseMessage ResponseClass="Success">
        <m:ResponseCode>NoError</m:ResponseCode>
      </m:ResponseMessage>
      <m:FreeBusyView>
        <t:FreeBusyViewType>FreeBusy</t:FreeBusyViewType>
        <t:CalendarEventArray/>
      </m:FreeBusyView>
    </m:FreeBusyResponse>
  </m:FreeBusyResponseArray>
</m:GetUserAvailabilityResponse>''');

      final results = await server.service().GetUserAvailability(
        [AttendeeInfo.withSmtpAddress('alice@contoso.com')],
        TimeWindow(DateTime(2026, 12, 7), DateTime(2026, 12, 8)),
        AvailabilityData.FreeBusy,
      );

      final request = elements(
        server.lastRequest,
        'GetUserAvailabilityRequest',
      ).single;
      expect(request.namespaceUri, ewsMessagesNs);
      expect(elements(request, 'FreeBusyViewOptions'), hasLength(1));
      expect(elements(request, 'SuggestionsViewOptions'), isEmpty);
      expect(results.AttendeesAvailability!.Count, 1);
      expect(results.AttendeesAvailability![0].CalendarEvents, isEmpty);
    });
  });

  group('delegates', () {
    test('AddDelegates, GetDelegates and RemoveDelegates', () async {
      String delegateXml(String smtp) =>
          '''
<m:DelegateUser>
  <t:UserId>
    <t:PrimarySmtpAddress>$smtp</t:PrimarySmtpAddress>
  </t:UserId>
  <t:DelegatePermissions>
    <t:CalendarFolderPermissionLevel>Editor</t:CalendarFolderPermissionLevel>
  </t:DelegatePermissions>
  <t:ReceiveCopiesOfMeetingMessages>false</t:ReceiveCopiesOfMeetingMessages>
  <t:ViewPrivateItems>false</t:ViewPrivateItems>
</m:DelegateUser>''';
      String delegateResponse(String operation, String content) =>
          soapEnvelope('''
<m:${operation}Response ResponseClass="Success">
  <m:ResponseCode>NoError</m:ResponseCode>
  <m:ResponseMessages>
    <m:DelegateUserResponseMessageType ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      $content
    </m:DelegateUserResponseMessageType>
  </m:ResponseMessages>
  ${operation == 'GetDelegate' ? '<m:DeliverMeetingRequests>DelegatesOnly</m:DeliverMeetingRequests>' : ''}
</m:${operation}Response>''');

      server.responses.addAll([
        delegateResponse('AddDelegate', delegateXml('a@contoso.com')),
        delegateResponse('GetDelegate', delegateXml('a@contoso.com')),
        delegateResponse('RemoveDelegate', ''),
      ]);
      final service = server.service();
      final mailbox = Mailbox.fromSmtpAddress('boss@contoso.com');

      final delegate = DelegateUser.withSmtpAddress('a@contoso.com');
      delegate.Permissions.CalendarFolderPermissionLevel =
          DelegateFolderPermissionLevel.Editor;
      final added = await service.AddDelegates(
        mailbox,
        MeetingRequestsDeliveryScope.DelegatesOnly,
        [delegate],
      );
      final add = elements(server.lastRequest, 'AddDelegate').single;
      expect(add.childElements.map((e) => e.localName), [
        'Mailbox',
        'DelegateUsers',
        'DeliverMeetingRequests',
      ]);
      expect(added.single.Result, ServiceResult.Success);

      final info = await service.GetDelegates(mailbox, true);
      final get = elements(server.lastRequest, 'GetDelegate').single;
      expect(get.getAttribute('IncludePermissions'), 'true');
      expect(elements(get, 'UserIds'), isEmpty);
      expect(
        info.MeetingRequestsDeliveryScope,
        MeetingRequestsDeliveryScope.DelegatesOnly,
      );
      expect(
        info
            .DelegateUserResponses
            .single
            .DelegateUser!
            .UserId!
            .PrimarySmtpAddress,
        'a@contoso.com',
      );

      final removed = await service.RemoveDelegates(mailbox, [
        UserId.withSmtpAddress('a@contoso.com'),
      ]);
      final remove = elements(server.lastRequest, 'RemoveDelegate').single;
      expect(
        elements(remove, 'PrimarySmtpAddress').single.innerText,
        'a@contoso.com',
      );
      expect(removed.single.Result, ServiceResult.Success);
    });
  });

  group('inbox rules', () {
    test('GetInboxRules and UpdateInboxRules', () async {
      server.responses.addAll([
        soapEnvelope('''
<GetInboxRulesResponse ResponseClass="Success" xmlns="$ewsMessagesNs">
  <ResponseCode>NoError</ResponseCode>
  <OutlookRuleBlobExists>false</OutlookRuleBlobExists>
  <InboxRules>
    <Rule xmlns="$ewsTypesNs">
      <RuleId>AQAAAAAAAAE=</RuleId>
      <DisplayName>Project mail</DisplayName>
      <Priority>1</Priority>
      <IsEnabled>true</IsEnabled>
    </Rule>
  </InboxRules>
</GetInboxRulesResponse>'''),
        soapEnvelope('''
<UpdateInboxRulesResponse ResponseClass="Success" xmlns="$ewsMessagesNs">
  <ResponseCode>NoError</ResponseCode>
</UpdateInboxRulesResponse>'''),
      ]);
      final service = server.service();

      final rules = await service.GetInboxRulesWithMailboxSmtpAddress(
        'user@contoso.com',
      );
      final get = elements(server.lastRequest, 'GetInboxRules').single;
      expect(
        elements(get, 'MailboxSmtpAddress').single.innerText,
        'user@contoso.com',
      );
      expect(rules.Count, 1);
      expect(rules[0].DisplayName, 'Project mail');

      await service.UpdateInboxRules([
        DeleteRuleOperation.withRuleId('AQAAAAAAAAE='),
      ], true);
      final update = elements(server.lastRequest, 'UpdateInboxRules').single;
      expect(
        elements(update, 'RemoveOutlookRuleBlob').single.innerText,
        'true',
      );
      expect(
        elements(
          elements(update, 'DeleteRuleOperation').single,
          'RuleId',
        ).single.innerText,
        'AQAAAAAAAAE=',
      );
    });
  });

  group('notifications', () {
    test('SubscribeToPullNotifications then GetEvents', () async {
      server.responses.addAll([
        _subscribeResponse(),
        _responseMessages('GetEvents', '''
<m:Notification>
  <t:SubscriptionId>sub-1</t:SubscriptionId>
  <t:PreviousWatermark>wm-0</t:PreviousWatermark>
  <t:MoreEvents>false</t:MoreEvents>
  <t:NewMailEvent>
    <t:Watermark>wm-1</t:Watermark>
    <t:TimeStamp>2026-11-30T10:15:00Z</t:TimeStamp>
    <t:ItemId Id="item-1" ChangeKey="ck-1"/>
    <t:ParentFolderId Id="inbox-id" ChangeKey="ck-inbox"/>
  </t:NewMailEvent>
</m:Notification>'''),
        soapEnvelope('''
<m:UnsubscribeResponse>
  <m:ResponseMessages>
    <m:UnsubscribeResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
    </m:UnsubscribeResponseMessage>
  </m:ResponseMessages>
</m:UnsubscribeResponse>'''),
      ]);
      final service = server.service();

      final subscription = await service.SubscribeToPullNotifications(
        [FolderId.fromWellKnownFolder(WellKnownFolderName.Inbox)],
        10,
        null,
        [EventType.NewMail],
      );
      final pull = elements(
        server.lastRequest,
        'PullSubscriptionRequest',
      ).single;
      expect(pull.getAttribute('SubscribeToAllFolders'), isNull);
      expect(elements(pull, 'Timeout').single.innerText, '10');
      expect(subscription, isA<PullSubscription>());
      expect(subscription.Id, 'sub-1');

      final events = await subscription.GetEvents();
      final getEvents = elements(server.lastRequest, 'GetEvents').single;
      expect(elements(getEvents, 'SubscriptionId').single.innerText, 'sub-1');
      expect(elements(getEvents, 'Watermark').single.innerText, 'wm-0');
      expect(events.ItemEvents.single.ItemId!.UniqueId, 'item-1');
      expect(subscription.Watermark, 'wm-1');

      await subscription.Unsubscribe();
      expect(
        elements(server.lastRequest, 'Unsubscribe').single.innerText,
        'sub-1',
      );
    });

    test('BuildSubscribeToPullNotificationsRequest validates timeout', () {
      expect(
        () => server.service().SubscribeToPullNotifications(
          [FolderId.fromWellKnownFolder(WellKnownFolderName.Inbox)],
          0,
          null,
          [EventType.NewMail],
        ),
        throwsA(isA<ArgumentException>()),
      );
    });

    test('push and streaming subscriptions on all folders', () async {
      server.responses.addAll([
        _subscribeResponse(),
        _responseMessages(
          'Subscribe',
          '<m:SubscriptionId>sub-2</m:SubscriptionId>',
        ),
      ]);
      final service = server.service();

      final push =
          await service.SubscribeToPushNotificationsOnAllFoldersWithCallerData(
            Uri.parse('https://client.contoso.com/push'),
            5,
            null,
            'caller-1',
            [EventType.Created],
          );
      final pushRequest = elements(
        server.lastRequest,
        'PushSubscriptionRequest',
      ).single;
      expect(pushRequest.getAttribute('SubscribeToAllFolders'), 'true');
      expect(elements(pushRequest, 'StatusFrequency').single.innerText, '5');
      expect(
        elements(pushRequest, 'URL').single.innerText,
        'https://client.contoso.com/push',
      );
      expect(elements(pushRequest, 'CallerData').single.innerText, 'caller-1');
      expect(push, isA<PushSubscription>());
      expect(push.Id, 'sub-1');

      final streaming =
          await service.SubscribeToStreamingNotificationsOnAllFolders([
            EventType.NewMail,
          ]);
      final streamingRequest = elements(
        server.lastRequest,
        'StreamingSubscriptionRequest',
      ).single;
      expect(streamingRequest.getAttribute('SubscribeToAllFolders'), 'true');
      expect(streaming, isA<StreamingSubscription>());
    });

    test('push subscription validates the frequency', () {
      expect(
        () => server.service().SubscribeToPushNotifications(
          [FolderId.fromWellKnownFolder(WellKnownFolderName.Inbox)],
          Uri.parse('https://client.contoso.com/push'),
          1441,
          null,
          [EventType.NewMail],
        ),
        throwsA(isA<ArgumentException>()),
      );
    });
  });

  group('id conversion and directory', () {
    test('ConvertId returns the converted id', () async {
      server.nextResponse = soapEnvelope('''
<m:ConvertIdResponse xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">
  <m:ResponseMessages>
    <m:ConvertIdResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:AlternateId xsi:type="t:AlternateIdType" Format="EwsId" Id="AAMkEws" Mailbox="user@contoso.com"/>
    </m:ConvertIdResponseMessage>
  </m:ResponseMessages>
</m:ConvertIdResponse>''');

      final converted = await server.service().ConvertId(
        AlternateId.withFormat(
          IdFormat.HexEntryId,
          '00000000AB',
          'user@contoso.com',
        ),
        IdFormat.EwsId,
      );

      final convert = elements(server.lastRequest, 'ConvertId').single;
      expect(convert.getAttribute('DestinationFormat'), 'EwsId');
      final sent = elements(convert, 'AlternateId').single;
      expect(sent.getAttribute('Format'), 'HexEntryId');
      expect(sent.getAttribute('Id'), '00000000AB');
      expect(converted, isA<AlternateId>());
      expect((converted as AlternateId).Format, IdFormat.EwsId);
    });

    test('ExpandGroupWithSmtpAddress, GetRoomLists and GetRooms', () async {
      server.responses.addAll([
        _responseMessages('ExpandDL', '''
<m:DLExpansion TotalItemsInView="1" IncludesLastItemInRange="true">
  <t:Mailbox>
    <t:Name>Alice</t:Name>
    <t:EmailAddress>alice@contoso.com</t:EmailAddress>
    <t:RoutingType>SMTP</t:RoutingType>
    <t:MailboxType>Mailbox</t:MailboxType>
  </t:Mailbox>
</m:DLExpansion>'''),
        soapEnvelope('''
<m:GetRoomListsResponse ResponseClass="Success">
  <m:ResponseCode>NoError</m:ResponseCode>
  <m:RoomLists>
    <t:Address>
      <t:Name>Building 1</t:Name>
      <t:EmailAddress>b1@contoso.com</t:EmailAddress>
      <t:RoutingType>SMTP</t:RoutingType>
      <t:MailboxType>PublicDL</t:MailboxType>
    </t:Address>
  </m:RoomLists>
</m:GetRoomListsResponse>'''),
        soapEnvelope('''
<m:GetRoomsResponse ResponseClass="Success">
  <m:ResponseCode>NoError</m:ResponseCode>
  <m:Rooms>
    <t:Room>
      <t:Id>
        <t:Name>Conf 1</t:Name>
        <t:EmailAddress>conf1@contoso.com</t:EmailAddress>
        <t:RoutingType>SMTP</t:RoutingType>
        <t:MailboxType>Mailbox</t:MailboxType>
      </t:Id>
    </t:Room>
  </m:Rooms>
</m:GetRoomsResponse>'''),
      ]);
      final service = server.service();

      final members = await service.ExpandGroupWithSmtpAddress(
        'team@contoso.com',
      );
      expect(
        elements(
          elements(server.lastRequest, 'ExpandDL').single,
          'EmailAddress',
        ).single.innerText,
        'team@contoso.com',
      );
      expect(members.Members.single.Address, 'alice@contoso.com');

      final lists = await service.GetRoomLists();
      expect(elements(server.lastRequest, 'GetRoomLists'), hasLength(1));
      expect(lists.first.Address, 'b1@contoso.com');

      final rooms = await service.GetRooms(lists.first);
      expect(
        elements(
          elements(server.lastRequest, 'RoomList').single,
          'EmailAddress',
        ).single.innerText,
        'b1@contoso.com',
      );
      expect(rooms.single.Address, 'conf1@contoso.com');
    });

    test('GetPasswordExpirationDate', () async {
      server.nextResponse = soapEnvelope('''
<GetPasswordExpirationDateResponse ResponseClass="Success" xmlns="$ewsMessagesNs">
  <ResponseCode>NoError</ResponseCode>
  <PasswordExpirationDate>2027-01-15T12:00:00Z</PasswordExpirationDate>
</GetPasswordExpirationDateResponse>''');

      final date = await server
          .service(ExchangeVersion.Exchange2015)
          .GetPasswordExpirationDate('user@contoso.com');

      final request = elements(
        server.lastRequest,
        'GetPasswordExpirationDate',
      ).single;
      expect(
        elements(request, 'MailboxSmtpAddress').single.innerText,
        'user@contoso.com',
      );
      expect(date!.toUtc(), DateTime.utc(2027, 1, 15, 12));
    });
  });

  group('user configuration and retention', () {
    test('GetUserConfiguration and DeleteUserConfiguration', () async {
      server.responses.addAll([
        _responseMessages('GetUserConfiguration', '''
<m:UserConfiguration>
  <t:UserConfigurationName Name="OWA.UserOptions">
    <t:DistinguishedFolderId Id="root"/>
  </t:UserConfigurationName>
  <t:ItemId Id="AAMkConfig" ChangeKey="CQ5"/>
</m:UserConfiguration>'''),
        _responseMessages('DeleteUserConfiguration', ''),
      ]);
      final service = server.service();
      final root = FolderId.fromWellKnownFolder(WellKnownFolderName.Root);

      final configuration = await service.GetUserConfiguration(
        'OWA.UserOptions',
        root,
        {UserConfigurationProperties.Id},
      );
      final get = elements(server.lastRequest, 'GetUserConfiguration').single;
      expect(
        elements(get, 'UserConfigurationName').single.getAttribute('Name'),
        'OWA.UserOptions',
      );
      expect(
        elements(get, 'UserConfigurationProperties').single.innerText,
        'Id',
      );
      expect(configuration.Name, 'OWA.UserOptions');
      expect(configuration.ItemId!.UniqueId, 'AAMkConfig');

      await service.DeleteUserConfiguration('OWA.UserOptions', root);
      final delete = elements(
        server.lastRequest,
        'DeleteUserConfiguration',
      ).single;
      expect(
        elements(delete, 'UserConfigurationName').single.getAttribute('Name'),
        'OWA.UserOptions',
      );
    });

    test('GetUserRetentionPolicyTags', () async {
      server.nextResponse = soapEnvelope('''
<m:GetUserRetentionPolicyTagsResponse ResponseClass="Success">
  <m:ResponseCode>NoError</m:ResponseCode>
  <m:RetentionPolicyTags>
    <t:RetentionPolicyTag>
      <t:DisplayName>1 Week Delete</t:DisplayName>
      <t:RetentionId>d5b7ab52-1fb2-4b5d-8e4a-6a7c6f2b9a11</t:RetentionId>
      <t:RetentionPeriod>7</t:RetentionPeriod>
      <t:Type>All</t:Type>
      <t:RetentionAction>DeleteAndAllowRecovery</t:RetentionAction>
      <t:IsVisible>true</t:IsVisible>
      <t:OptedInto>false</t:OptedInto>
      <t:IsArchive>false</t:IsArchive>
    </t:RetentionPolicyTag>
  </m:RetentionPolicyTags>
</m:GetUserRetentionPolicyTagsResponse>''');

      final response = await server.service().GetUserRetentionPolicyTags();

      final request = elements(
        server.lastRequest,
        'GetUserRetentionPolicyTags',
      ).single;
      expect(request.namespaceUri, ewsMessagesNs);
      expect(response.RetentionPolicyTags.single.DisplayName, '1 Week Delete');
    });
  });

  test('ExchangeService.withTargetServerVersion sends the header value', () {
    final service = ExchangeService.withTargetServerVersion('2.9; minimum=2.4');
    expect(service.RequestedServerVersion, ExchangeVersion.Exchange2013);
    expect(service.TargetServerVersion, '2.9; minimum=2.4');
    expect(
      () => ExchangeService.withTargetServerVersion('bogus'),
      throwsA(isA<ArgumentException>()),
    );
  });

  test('ExpandGroupWithItemId writes the group item id', () async {
    server.nextResponse = _responseMessages(
      'ExpandDL',
      '<m:DLExpansion TotalItemsInView="0" IncludesLastItemInRange="true"/>',
    );
    await server.service().ExpandGroupWithItemId(ItemId.withUniqueId('DL-1'));
    final mailbox = elements(server.lastRequest, 'Mailbox').single;
    expect(elements(mailbox, 'ItemId').single.getAttribute('Id'), 'DL-1');
    expect(EmailAddress(itemId: ItemId.withUniqueId('x')).Id, isNotNull);
  });

  test('SetUserPhoto sends base64 content', () async {
    server.nextResponse = soapEnvelope('''
<m:SetUserPhotoResponse ResponseClass="Success">
  <m:ResponseCode>NoError</m:ResponseCode>
</m:SetUserPhotoResponse>''');
    await server
        .service(ExchangeVersion.Exchange2016)
        .SetUserPhoto('user@contoso.com', Uint8List.fromList([1, 2, 3]));
    final request = elements(server.lastRequest, 'SetUserPhoto').single;
    expect(elements(request, 'Content').single.innerText, 'AQID');
  });

  test('OofSettings is constructible for SetUserOofSettings', () {
    expect(OofSettings().State, OofState.Disabled);
  });
}
