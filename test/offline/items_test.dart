import 'package:ews/Core/Requests/GetUserRetentionPolicyTagsRequest.dart';
import 'package:ews/Core/ServiceObjects/Items/ContactGroup.dart';
import 'package:ews/Core/ServiceObjects/ResponseObjects/RemoveFromCalendar.dart';
import 'package:ews/Core/ServiceObjects/Schemas/ContactGroupSchema.dart';
import 'package:ews/Core/ServiceObjects/Schemas/MeetingRequestSchema.dart';
import 'package:ews/Exceptions/InvalidOperationException.dart';
import 'package:ews/Exceptions/ServiceVersionException.dart';
import 'package:ews/ews.dart';
import 'package:ews/PropertyDefinitions/GroupMemberPropertyDefinition.dart';
import 'package:ews/PropertyDefinitions/ListValuePropertyDefinition.dart';
import 'package:ews/misc/Uuid.dart';
import 'package:test/test.dart';
import 'package:xml/xml.dart' as xml;

import '_fake_ews_server.dart';

const _policyTagId = 'd5b7ab52-1fb2-4b5d-8e4a-6a7c6f2b9a11';

const _getMessageResponse =
    '''
<m:GetItemResponse>
  <m:ResponseMessages>
    <m:GetItemResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Items>
        <t:Message>
          <t:ItemId Id="AAMkMsg1" ChangeKey="CQAAABYAAAA1"/>
          <t:Subject>Lunch poll</t:Subject>
          <t:InternetMessageHeaders>
            <t:InternetMessageHeader HeaderName="Received">from mail.contoso.com by mbx.contoso.com</t:InternetMessageHeader>
            <t:InternetMessageHeader HeaderName="X-MS-Has-Attach">yes</t:InternetMessageHeader>
            <t:InternetMessageHeader HeaderName="Message-ID">&lt;abc@contoso.com&gt;</t:InternetMessageHeader>
          </t:InternetMessageHeaders>
          <t:ResponseObjects>
            <t:ReplyToItem/>
            <t:ReplyAllToItem/>
            <t:ForwardItem/>
            <t:SuppressReadReceipt/>
          </t:ResponseObjects>
          <t:NormalizedBody BodyType="HTML" IsTruncated="true">&lt;div&gt;Pick one&lt;/div&gt;</t:NormalizedBody>
          <t:PolicyTag IsExplicit="true">$_policyTagId</t:PolicyTag>
          <t:MimeContentUTF8 CharacterSet="UTF-8">U3ViamVjdDogTHVuY2g=</t:MimeContentUTF8>
          <t:IsRead>false</t:IsRead>
          <t:VotingInformation>
            <t:UserOptions>
              <t:VotingOptionData>
                <t:DisplayName>Pizza</t:DisplayName>
                <t:SendPrompt>VotingOption</t:SendPrompt>
              </t:VotingOptionData>
              <t:VotingOptionData>
                <t:DisplayName>Sushi</t:DisplayName>
                <t:SendPrompt>Send</t:SendPrompt>
              </t:VotingOptionData>
            </t:UserOptions>
            <t:VotingResponse>Pizza</t:VotingResponse>
          </t:VotingInformation>
        </t:Message>
      </m:Items>
    </m:GetItemResponseMessage>
  </m:ResponseMessages>
</m:GetItemResponse>''';

const _getMeetingRequestResponse = '''
<m:GetItemResponse>
  <m:ResponseMessages>
    <m:GetItemResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Items>
        <t:MeetingRequest>
          <t:ItemId Id="AAMkMtgReq" ChangeKey="CwAAABYAAAA2"/>
          <t:Subject>Planning</t:Subject>
          <t:ResponseObjects>
            <t:AcceptItem/>
            <t:TentativelyAcceptItem/>
            <t:DeclineItem/>
            <t:ReplyToItem/>
          </t:ResponseObjects>
          <t:ChangeHighlights>
            <t:HasLocationChanged>true</t:HasLocationChanged>
            <t:Location>Room 1</t:Location>
            <t:HasStartTimeChanged>true</t:HasStartTimeChanged>
            <t:Start>2026-12-01T09:00:00Z</t:Start>
            <t:HasEndTimeChanged>false</t:HasEndTimeChanged>
          </t:ChangeHighlights>
        </t:MeetingRequest>
      </m:Items>
    </m:GetItemResponseMessage>
  </m:ResponseMessages>
</m:GetItemResponse>''';

const _getPostItemResponse = '''
<m:GetItemResponse>
  <m:ResponseMessages>
    <m:GetItemResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Items>
        <t:PostItem>
          <t:ItemId Id="AAMkPost1" ChangeKey="CQAAABYAAAA3"/>
          <t:ItemClass>IPM.Post</t:ItemClass>
          <t:Subject>Team news</t:Subject>
          <t:Body BodyType="Text">Hello team</t:Body>
          <t:ResponseObjects>
            <t:ReplyToItem/>
            <t:ForwardItem/>
            <t:ReplyAllToItem/>
            <t:PostReplyItem/>
          </t:ResponseObjects>
          <t:ConversationIndex>AQHZ</t:ConversationIndex>
          <t:ConversationTopic>Team news</t:ConversationTopic>
          <t:From>
            <t:Mailbox>
              <t:Name>Contoso News</t:Name>
              <t:EmailAddress>news@contoso.com</t:EmailAddress>
              <t:RoutingType>SMTP</t:RoutingType>
            </t:Mailbox>
          </t:From>
          <t:InternetMessageId>&lt;post1@contoso.com&gt;</t:InternetMessageId>
          <t:IsRead>true</t:IsRead>
          <t:PostedTime>2026-11-30T10:15:00Z</t:PostedTime>
          <t:References>&lt;root@contoso.com&gt;</t:References>
          <t:Sender>
            <t:Mailbox>
              <t:Name>Alex Wilber</t:Name>
              <t:EmailAddress>alexw@contoso.com</t:EmailAddress>
              <t:RoutingType>SMTP</t:RoutingType>
            </t:Mailbox>
          </t:Sender>
        </t:PostItem>
      </m:Items>
    </m:GetItemResponseMessage>
  </m:ResponseMessages>
</m:GetItemResponse>''';

const _createPostReplyResponse = '''
<m:CreateItemResponse>
  <m:ResponseMessages>
    <m:CreateItemResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Items>
        <t:PostItem>
          <t:ItemId Id="AAMkPostReply" ChangeKey="CQAAABYAAAA4"/>
        </t:PostItem>
      </m:Items>
    </m:CreateItemResponseMessage>
  </m:ResponseMessages>
</m:CreateItemResponse>''';

const _createEmptyResponse = '''
<m:CreateItemResponse>
  <m:ResponseMessages>
    <m:CreateItemResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Items/>
    </m:CreateItemResponseMessage>
  </m:ResponseMessages>
</m:CreateItemResponse>''';

const _createMessageResponse = '''
<m:CreateItemResponse>
  <m:ResponseMessages>
    <m:CreateItemResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Items>
        <t:Message>
          <t:ItemId Id="AAMkNewMsg" ChangeKey="CQAAABYAAAA9"/>
        </t:Message>
      </m:Items>
    </m:CreateItemResponseMessage>
  </m:ResponseMessages>
</m:CreateItemResponse>''';

const _getFolderResponse =
    '''
<m:GetFolderResponse>
  <m:ResponseMessages>
    <m:GetFolderResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Folders>
        <t:Folder>
          <t:FolderId Id="AAMkFolder1" ChangeKey="AQAAABYAAAA1"/>
          <t:DisplayName>Projects</t:DisplayName>
          <t:ManagedFolderInformation>
            <t:CanDelete>true</t:CanDelete>
            <t:CanRenameOrMove>false</t:CanRenameOrMove>
            <t:MustDisplayComment>true</t:MustDisplayComment>
            <t:HasQuota>true</t:HasQuota>
            <t:IsManagedFoldersRoot>false</t:IsManagedFoldersRoot>
            <t:ManagedFolderId>mf-001</t:ManagedFolderId>
            <t:Comment>Kept for 1 year</t:Comment>
            <t:StorageQuota>1024</t:StorageQuota>
            <t:FolderSize>512</t:FolderSize>
            <t:HomePage>https://contoso.com/projects</t:HomePage>
          </t:ManagedFolderInformation>
          <t:PolicyTag IsExplicit="false">$_policyTagId</t:PolicyTag>
        </t:Folder>
      </m:Folders>
    </m:GetFolderResponseMessage>
  </m:ResponseMessages>
</m:GetFolderResponse>''';

const _getRetentionTagsResponse =
    '''
<m:GetUserRetentionPolicyTagsResponse ResponseClass="Success">
  <m:ResponseCode>NoError</m:ResponseCode>
  <m:RetentionPolicyTags>
    <t:RetentionPolicyTag>
      <t:DisplayName>1 Week Delete</t:DisplayName>
      <t:RetentionId>$_policyTagId</t:RetentionId>
      <t:RetentionPeriod>7</t:RetentionPeriod>
      <t:Type>All</t:Type>
      <t:RetentionAction>DeleteAndAllowRecovery</t:RetentionAction>
      <t:Description>Deletes items after a week</t:Description>
      <t:IsVisible>true</t:IsVisible>
      <t:OptedInto>false</t:OptedInto>
      <t:IsArchive>false</t:IsArchive>
    </t:RetentionPolicyTag>
    <t:RetentionPolicyTag>
      <t:DisplayName>Personal 1 year move to archive</t:DisplayName>
      <t:RetentionId>0b3b7a4c-5d6e-4f70-8192-a3b4c5d6e7f8</t:RetentionId>
      <t:RetentionPeriod>365</t:RetentionPeriod>
      <t:Type>Personal</t:Type>
      <t:RetentionAction>MoveToArchive</t:RetentionAction>
      <t:IsVisible>true</t:IsVisible>
      <t:OptedInto>true</t:OptedInto>
      <t:IsArchive>true</t:IsArchive>
    </t:RetentionPolicyTag>
  </m:RetentionPolicyTags>
</m:GetUserRetentionPolicyTagsResponse>''';

const _getContactGroupResponse = '''
<m:GetItemResponse>
  <m:ResponseMessages>
    <m:GetItemResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Items>
        <t:DistributionList>
          <t:ItemId Id="AAMkDL1" ChangeKey="EgAAABYAAAA1"/>
          <t:Members>
            <t:Member Key="AAAAAMemberKey1">
              <t:Mailbox>
                <t:Name>Alex Wilber</t:Name>
                <t:EmailAddress>alexw@contoso.com</t:EmailAddress>
                <t:RoutingType>SMTP</t:RoutingType>
                <t:MailboxType>OneOff</t:MailboxType>
              </t:Mailbox>
              <t:Status>Normal</t:Status>
            </t:Member>
          </t:Members>
        </t:DistributionList>
      </m:Items>
    </m:GetItemResponseMessage>
  </m:ResponseMessages>
</m:GetItemResponse>''';

const _updateContactGroupResponse = '''
<m:UpdateItemResponse>
  <m:ResponseMessages>
    <m:UpdateItemResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Items>
        <t:DistributionList>
          <t:ItemId Id="AAMkDL1" ChangeKey="EgAAABYAAAA2"/>
        </t:DistributionList>
      </m:Items>
      <m:ConflictResults>
        <t:Count>0</t:Count>
      </m:ConflictResults>
    </m:UpdateItemResponseMessage>
  </m:ResponseMessages>
</m:UpdateItemResponse>''';

const _getMeetingCancellationResponse = '''
<m:GetItemResponse>
  <m:ResponseMessages>
    <m:GetItemResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Items>
        <t:MeetingCancellation>
          <t:ItemId Id="AAMkCancel1" ChangeKey="DwAAABYAAAA1"/>
          <t:Subject>Canceled: Planning</t:Subject>
          <t:ResponseObjects>
            <t:RemoveItem/>
          </t:ResponseObjects>
        </t:MeetingCancellation>
      </m:Items>
    </m:GetItemResponseMessage>
  </m:ResponseMessages>
</m:GetItemResponse>''';

const _createRemoveItemResponse = '''
<m:CreateItemResponse>
  <m:ResponseMessages>
    <m:CreateItemResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Items>
        <t:CalendarItem>
          <t:ItemId Id="AAMkCal1" ChangeKey="DwAAABYAAAA2"/>
        </t:CalendarItem>
      </m:Items>
    </m:CreateItemResponseMessage>
  </m:ResponseMessages>
</m:CreateItemResponse>''';

const _getSparseMessageResponse = '''
<m:GetItemResponse>
  <m:ResponseMessages>
    <m:GetItemResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Items>
        <t:Message>
          <t:ItemId Id="AAMkMsg2" ChangeKey="CQAAABYAAAA2"/>
          <t:InternetMessageHeaders/>
          <t:ResponseObjects/>
          <t:NormalizedBody BodyType="Text">plain</t:NormalizedBody>
          <t:VotingInformation>
            <t:UserOptions/>
          </t:VotingInformation>
          <t:IsRead>true</t:IsRead>
        </t:Message>
      </m:Items>
    </m:GetItemResponseMessage>
  </m:ResponseMessages>
</m:GetItemResponse>''';

const _getSparseFolderResponse = '''
<m:GetFolderResponse>
  <m:ResponseMessages>
    <m:GetFolderResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Folders>
        <t:Folder>
          <t:FolderId Id="AAMkFolder2" ChangeKey="AQAAABYAAAA2"/>
          <t:DisplayName>Archive</t:DisplayName>
          <t:ManagedFolderInformation>
            <t:CanDelete>false</t:CanDelete>
            <t:Comment/>
            <t:ManagedFolderId>mf-002</t:ManagedFolderId>
          </t:ManagedFolderInformation>
        </t:Folder>
      </m:Folders>
    </m:GetFolderResponseMessage>
  </m:ResponseMessages>
</m:GetFolderResponse>''';

const _getEmptyRetentionTagsResponse = '''
<m:GetUserRetentionPolicyTagsResponse ResponseClass="Success">
  <m:ResponseCode>NoError</m:ResponseCode>
  <m:RetentionPolicyTags/>
</m:GetUserRetentionPolicyTagsResponse>''';

xml.XmlElement _single(xml.XmlNode node, String localName) {
  final found = elements(node, localName).toList();
  expect(found, hasLength(1), reason: 'expected exactly one <$localName>');
  return found.single;
}

Set<String?> _fieldUris(xml.XmlNode node) =>
    elements(node, 'FieldURI').map((e) => e.getAttribute('FieldURI')).toSet();

void main() {
  late FakeEwsServer server;

  setUp(() async {
    server = await FakeEwsServer.start();
  });

  tearDown(() async {
    await server.close();
  });

  Future<EmailMessage> bindMessage(ExchangeService service) {
    server.responses.add(soapEnvelope(_getMessageResponse));
    return EmailMessage.Bind(
      service,
      ItemId.withUniqueId('AAMkMsg1'),
      PropertySet(BasePropertySet.IdOnly, [
        ItemSchema.Subject,
        ItemSchema.InternetMessageHeaders,
        ItemSchema.AllowedResponseActions,
        ItemSchema.NormalizedBody,
        ItemSchema.PolicyTag,
        ItemSchema.MimeContentUTF8,
        EmailMessageSchema.IsRead,
        EmailMessageSchema.VotingInformation,
      ]),
    );
  }

  group('Item properties', () {
    test('GetItem reads line-wrapped MIME and binary properties', () async {
      server.nextResponse = soapEnvelope('''
<m:GetItemResponse>
  <m:ResponseMessages>
    <m:GetItemResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Items>
        <t:Message>
          <t:MimeContent CharacterSet="UTF-8">U3ViamVj\r\n dDogTHVuY2g=</t:MimeContent>
          <t:ItemId Id="AAMkMsg1" ChangeKey="ck1"/>
          <t:ExtendedProperty>
            <t:ExtendedFieldURI PropertyTag="0x1234" PropertyType="Binary"/>
            <t:Value>AAEC\n+v8=</t:Value>
          </t:ExtendedProperty>
          <t:InstanceKey> AQ\tID </t:InstanceKey>
          <t:MimeContentUTF8 CharacterSet="UTF-8">U3ViamVjdDog\nTHVuY2g=</t:MimeContentUTF8>
          <t:IsRead>true</t:IsRead>
        </t:Message>
      </m:Items>
    </m:GetItemResponseMessage>
  </m:ResponseMessages>
</m:GetItemResponse>''');
      final blob = ExtendedPropertyDefinition.withTag(
        0x1234,
        MapiPropertyType.Binary,
      );
      final message = await EmailMessage.Bind(
        server.service(),
        ItemId.withUniqueId('AAMkMsg1'),
        PropertySet.fromPropertyDefinitions([
          ItemSchema.MimeContent,
          blob,
          ItemSchema.InstanceKey,
          ItemSchema.MimeContentUTF8,
          EmailMessageSchema.IsRead,
        ]),
      );
      expect(message.MimeContent!.toString(), 'Subject: Lunch');
      expect(message[blob], [0, 1, 2, 250, 255]);
      expect(message.InstanceKey, [1, 2, 3]);
      expect(message.MimeContentUTF8!.toString(), 'Subject: Lunch');
      expect(message.IsRead, isTrue);
    });

    test('binding a message reads headers, normalized body, policy tag, '
        'voting information and response objects', () async {
      final message = await bindMessage(server.service());

      // Request: GetItem asking for the new properties by FieldURI.
      final request = server.lastRequest;
      final getItem = _single(request, 'GetItem');
      expect(getItem.namespaceUri, ewsMessagesNs);
      expect(_single(getItem, 'BaseShape').innerText, 'IdOnly');
      expect(
        _fieldUris(_single(getItem, 'AdditionalProperties')),
        containsAll(<String>[
          'item:InternetMessageHeaders',
          'item:ResponseObjects',
          'item:NormalizedBody',
          'item:PolicyTag',
          'item:MimeContentUTF8',
          'message:VotingInformation',
        ]),
      );
      for (final fieldUri in elements(getItem, 'FieldURI')) {
        expect(fieldUri.namespaceUri, ewsTypesNs);
      }
      expect(_single(getItem, 'ItemId').getAttribute('Id'), 'AAMkMsg1');

      // InternetMessageHeaders
      final headers = message.InternetMessageHeaders!;
      expect(headers.Count, 3);
      expect(headers[0].Name, 'Received');
      expect(headers[0].Value, 'from mail.contoso.com by mbx.contoso.com');
      expect(headers.Find('x-ms-has-attach')!.Value, 'yes');
      expect(headers.Find('Message-ID')!.Value, '<abc@contoso.com>');
      expect(headers.Find('Missing'), isNull);
      expect(headers[1].toString(), 'X-MS-Has-Attach=yes');

      // ResponseObjects
      expect(message.AllowedResponseActions, <ResponseActions>{
        ResponseActions.Reply,
        ResponseActions.ReplyAll,
        ResponseActions.Forward,
        ResponseActions.SuppressReadReceipt,
      });

      // NormalizedBody
      final NormalizedBody normalizedBody = message.NormalizedBody!;
      expect(normalizedBody.BodyType, BodyType.HTML);
      expect(normalizedBody.IsTruncated, isTrue);
      expect(normalizedBody.Text, '<div>Pick one</div>');
      expect(normalizedBody.toString(), '<div>Pick one</div>');

      // PolicyTag
      final PolicyTag policyTag = message.PolicyTag!;
      expect(policyTag.IsExplicit, isTrue);
      expect(policyTag.RetentionId, Uuid(_policyTagId));
      expect(policyTag.toString(), _policyTagId);

      // MimeContentUTF8
      expect(message.MimeContentUTF8!.CharacterSet, 'UTF-8');
      expect(message.MimeContentUTF8!.toString(), 'Subject: Lunch');

      // VotingInformation
      expect(message.IsRead, isFalse);
      final VotingInformation voting = message.VotingInformation!;
      expect(voting.VotingResponse, 'Pizza');
      expect(voting.UserOptions, hasLength(2));
      expect(voting.UserOptions[0].DisplayName, 'Pizza');
      expect(voting.UserOptions[0].SendPrompt, SendPrompt.VotingOption);
      expect(voting.UserOptions[1].DisplayName, 'Sushi');
      expect(voting.UserOptions[1].SendPrompt, SendPrompt.Send);
    });

    test('binding a meeting request reads change highlights', () async {
      server.responses.add(soapEnvelope(_getMeetingRequestResponse));
      final service = server.service();

      final meetingRequest = await MeetingRequest.BindItemIdAndPropertySet(
        service,
        ItemId.withUniqueId('AAMkMtgReq'),
        PropertySet(BasePropertySet.IdOnly, [
          ItemSchema.Subject,
          ItemSchema.AllowedResponseActions,
          MeetingRequestSchema.ChangeHighlights,
        ]),
      );

      expect(
        _fieldUris(server.lastRequest),
        containsAll(<String>[
          'item:ResponseObjects',
          'meetingRequest:ChangeHighlights',
        ]),
      );

      final highlights = meetingRequest.ChangeHighlights!;
      expect(highlights.HasLocationChanged, isTrue);
      expect(highlights.Location, 'Room 1');
      expect(highlights.HasStartTimeChanged, isTrue);
      expect(highlights.Start!.toUtc(), DateTime.utc(2026, 12, 1, 9));
      expect(highlights.HasEndTimeChanged, isFalse);
      expect(highlights.End, isNull);

      expect(meetingRequest.AllowedResponseActions, <ResponseActions>{
        ResponseActions.Accept,
        ResponseActions.TentativelyAccept,
        ResponseActions.Decline,
        ResponseActions.Reply,
      });
    });

    test('saving a message writes the policy tag', () async {
      server.responses.add(soapEnvelope(_createMessageResponse));
      final service = server.service();

      final message = EmailMessage(service)
        ..Subject = 'Tagged'
        ..PolicyTag = PolicyTag.withExplicitAndRetentionId(
          true,
          Uuid(_policyTagId),
        );
      await message.Save();

      final request = server.lastRequest;
      final createItem = _single(request, 'CreateItem');
      expect(createItem.getAttribute('MessageDisposition'), 'SaveOnly');
      final policyTag = _single(_single(createItem, 'Message'), 'PolicyTag');
      expect(policyTag.namespaceUri, ewsTypesNs);
      expect(policyTag.getAttribute('IsExplicit'), 'true');
      expect(policyTag.innerText, _policyTagId);
      expect(message.Id!.UniqueId, 'AAMkNewMsg');
    });

    test('policy tag requires Exchange 2013', () {
      final message = EmailMessage(
        server.service(ExchangeVersion.Exchange2010_SP2),
      );
      expect(
        () => message.PolicyTag = PolicyTag.withExplicitAndRetentionId(
          true,
          Uuid(_policyTagId),
        ),
        throwsA(isA<ServiceVersionException>()),
      );
      expect(server.requests, isEmpty);
    });
  });

  group('Folder properties', () {
    test(
      'binding a folder reads managed folder information and policy tag',
      () async {
        server.responses.add(soapEnvelope(_getFolderResponse));
        final service = server.service();

        final folder = await Folder.BindWithPropertySet(
          service,
          FolderId.fromUniqueId('AAMkFolder1'),
          PropertySet(BasePropertySet.IdOnly, [
            FolderSchema.DisplayName,
            FolderSchema.ManagedFolderInformation,
            FolderSchema.PolicyTag,
          ]),
        );

        final getFolder = _single(server.lastRequest, 'GetFolder');
        expect(
          _fieldUris(getFolder),
          containsAll(<String>[
            'folder:ManagedFolderInformation',
            'folder:PolicyTag',
          ]),
        );

        final ManagedFolderInformation info = folder.ManagedFolderInformation!;
        expect(info.CanDelete, isTrue);
        expect(info.CanRenameOrMove, isFalse);
        expect(info.MustDisplayComment, isTrue);
        expect(info.HasQuota, isTrue);
        expect(info.IsManagedFoldersRoot, isFalse);
        expect(info.ManagedFolderId, 'mf-001');
        expect(info.Comment, 'Kept for 1 year');
        expect(info.StorageQuota, 1024);
        expect(info.FolderSize, 512);
        expect(info.HomePage, 'https://contoso.com/projects');

        expect(folder.PolicyTag!.IsExplicit, isFalse);
        expect(folder.PolicyTag!.RetentionId!.value, _policyTagId);
      },
    );
  });

  group('PostItem', () {
    Future<PostItem> bindPostItem(ExchangeService service) {
      server.responses.add(soapEnvelope(_getPostItemResponse));
      return PostItem.BindWithItemId(service, ItemId.withUniqueId('AAMkPost1'));
    }

    test('binds a post item and parses its properties', () async {
      final service = server.service();
      final postItem = await bindPostItem(service);

      final getItem = _single(server.lastRequest, 'GetItem');
      expect(_single(getItem, 'BaseShape').innerText, 'AllProperties');
      expect(_single(getItem, 'ItemId').getAttribute('Id'), 'AAMkPost1');

      expect(postItem, isA<PostItem>());
      expect(postItem.Id!.UniqueId, 'AAMkPost1');
      expect(postItem.ItemClass, 'IPM.Post');
      expect(postItem.Subject, 'Team news');
      expect(postItem.Body.toString(), 'Hello team');
      expect(postItem.ConversationIndex, [0x01, 0x01, 0xD9]);
      expect(postItem.ConversationTopic, 'Team news');
      expect(postItem.InternetMessageId, '<post1@contoso.com>');
      expect(postItem.IsRead, isTrue);
      expect(postItem.PostedTime!.toUtc(), DateTime.utc(2026, 11, 30, 10, 15));
      expect(postItem.References, '<root@contoso.com>');
      expect(postItem.Sender!.Name, 'Alex Wilber');
      expect(postItem.From!.Name, 'Contoso News');
      expect(postItem.From!.Address, 'news@contoso.com');
      expect(postItem.Sender!.Address, 'alexw@contoso.com');
      expect(postItem.AllowedResponseActions, <ResponseActions>{
        ResponseActions.Reply,
        ResponseActions.Forward,
        ResponseActions.ReplyAll,
        ResponseActions.PostReply,
      });
      expect(
        PostItemSchema.Instance.contains(PostItemSchema.PostedTime),
        isTrue,
      );
    });

    test(
      'PostReply saves a PostReplyItem without a MessageDisposition',
      () async {
        final service = server.service();
        final postItem = await bindPostItem(service);

        server.responses.add(soapEnvelope(_createPostReplyResponse));
        final PostReply reply = postItem.CreatePostReply()
          ..Subject = 'RE: Team news'
          ..BodyPrefix = MessageBody.withText('Thanks!');
        final created = await reply.Save();

        final request = server.lastRequest;
        final createItem = _single(request, 'CreateItem');
        expect(createItem.namespaceUri, ewsMessagesNs);
        expect(createItem.getAttribute('MessageDisposition'), isNull);
        expect(elements(createItem, 'SavedItemFolderId'), isEmpty);

        final postReplyItem = _single(createItem, 'PostReplyItem');
        expect(postReplyItem.namespaceUri, ewsTypesNs);
        expect(_single(postReplyItem, 'Subject').innerText, 'RE: Team news');
        final referenceItemId = _single(postReplyItem, 'ReferenceItemId');
        expect(referenceItemId.getAttribute('Id'), 'AAMkPost1');
        expect(referenceItemId.getAttribute('ChangeKey'), 'CQAAABYAAAA3');
        final newBody = _single(postReplyItem, 'NewBodyContent');
        expect(newBody.innerText, 'Thanks!');
        // Schema order: Subject, ReferenceItemId, NewBodyContent.
        final childNames = postReplyItem.childElements
            .map((e) => e.localName)
            .toList();
        expect(childNames, ['Subject', 'ReferenceItemId', 'NewBodyContent']);

        expect(created, isA<PostItem>());
        expect(created.Id!.UniqueId, 'AAMkPostReply');
      },
    );

    test('PostReply.SaveWithWellKnownFolder targets the folder', () async {
      final service = server.service();
      final postItem = await bindPostItem(service);

      server.responses.add(soapEnvelope(_createPostReplyResponse));
      await postItem.CreatePostReply().SaveWithWellKnownFolder(
        WellKnownFolderName.Inbox,
      );

      final createItem = _single(server.lastRequest, 'CreateItem');
      final saved = _single(createItem, 'SavedItemFolderId');
      expect(
        _single(saved, 'DistinguishedFolderId').getAttribute('Id'),
        'inbox',
      );
    });

    test('PostItem.PostReply posts with the body prefix', () async {
      final service = server.service();
      final postItem = await bindPostItem(service);

      server.responses.add(soapEnvelope(_createPostReplyResponse));
      await postItem.PostReply(MessageBody.withText('+1'));

      final postReplyItem = _single(server.lastRequest, 'PostReplyItem');
      expect(_single(postReplyItem, 'NewBodyContent').innerText, '+1');
    });

    test('PostItem.Reply sends a ReplyToItem and saves a copy', () async {
      final service = server.service();
      final postItem = await bindPostItem(service);

      server.responses.add(soapEnvelope(_createEmptyResponse));
      await postItem.Reply(MessageBody.withText('Reply text'), false);

      final createItem = _single(server.lastRequest, 'CreateItem');
      expect(createItem.getAttribute('MessageDisposition'), 'SendAndSaveCopy');
      final replyToItem = _single(createItem, 'ReplyToItem');
      expect(
        _single(replyToItem, 'ReferenceItemId').getAttribute('Id'),
        'AAMkPost1',
      );
    });

    test('PostItem.Forward sends a ForwardItem to the recipients', () async {
      final service = server.service();
      final postItem = await bindPostItem(service);

      server.responses.add(soapEnvelope(_createEmptyResponse));
      await postItem.Forward(MessageBody.withText('FYI'), [
        EmailAddress(smtpAddress: 'meganb@contoso.com'),
      ]);

      final forwardItem = _single(server.lastRequest, 'ForwardItem');
      expect(
        _single(_single(forwardItem, 'ToRecipients'), 'EmailAddress').innerText,
        'meganb@contoso.com',
      );
    });
  });

  group('Response objects', () {
    test(
      'EmailMessage.SuppressReadReceipt creates a SuppressReadReceipt',
      () async {
        final service = server.service();
        final message = await bindMessage(service);

        server.responses.add(soapEnvelope(_createEmptyResponse));
        await message.SuppressReadReceipt();

        final createItem = _single(server.lastRequest, 'CreateItem');
        expect(createItem.getAttribute('MessageDisposition'), isNull);
        final suppress = _single(createItem, 'SuppressReadReceipt');
        expect(suppress.namespaceUri, ewsTypesNs);
        expect(
          _single(suppress, 'ReferenceItemId').getAttribute('Id'),
          'AAMkMsg1',
        );
      },
    );

    test('RemoveFromCalendar creates a RemoveItem', () async {
      final service = server.service();
      final message = await bindMessage(service);

      server.responses.add(soapEnvelope(_createEmptyResponse));
      final items = await RemoveFromCalendar(message)
          .InternalCreate(null, null);

      final createItem = _single(server.lastRequest, 'CreateItem');
      expect(createItem.getAttribute('MessageDisposition'), isNull);
      final removeItem = _single(createItem, 'RemoveItem');
      expect(
        _single(removeItem, 'ReferenceItemId').getAttribute('Id'),
        'AAMkMsg1',
      );
      expect(items, isEmpty);
    });

    test('response objects require a saved reference item', () async {
      final postItem = PostItem(server.service());
      expect(
        postItem.CreatePostReply,
        throwsA(isA<InvalidOperationException>()),
      );
      await expectLater(
        EmailMessage(server.service()).SuppressReadReceipt(),
        throwsA(isA<InvalidOperationException>()),
      );
      expect(server.requests, isEmpty);
    });
  });

  group('GetUserRetentionPolicyTagsRequest', () {
    test('writes an empty request and parses the tags', () async {
      server.nextResponse = soapEnvelope(_getRetentionTagsResponse);

      final response = await GetUserRetentionPolicyTagsRequest(server.service())
          .Execute();

      final request = server.lastRequest;
      final element = _single(request, 'GetUserRetentionPolicyTags');
      expect(element.namespaceUri, ewsMessagesNs);
      expect(element.childElements, isEmpty);

      expect(response.Result, ServiceResult.Success);
      final List<RetentionPolicyTag> tags = response.RetentionPolicyTags;
      expect(tags, hasLength(2));

      expect(tags[0].DisplayName, '1 Week Delete');
      expect(tags[0].RetentionId, Uuid(_policyTagId));
      expect(tags[0].RetentionPeriod, 7);
      expect(tags[0].Type, ElcFolderType.All);
      expect(
        tags[0].RetentionAction,
        RetentionActionType.DeleteAndAllowRecovery,
      );
      expect(tags[0].Description, 'Deletes items after a week');
      expect(tags[0].IsVisible, isTrue);
      expect(tags[0].OptedInto, isFalse);
      expect(tags[0].IsArchive, isFalse);

      expect(tags[1].DisplayName, 'Personal 1 year move to archive');
      expect(tags[1].Type, ElcFolderType.Personal);
      expect(tags[1].RetentionAction, RetentionActionType.MoveToArchive);
      expect(tags[1].Description, isNull);
      expect(tags[1].OptedInto, isTrue);
      expect(tags[1].IsArchive, isTrue);
    });

    test('requires Exchange 2013', () {
      expect(
        () => GetUserRetentionPolicyTagsRequest(
          server.service(ExchangeVersion.Exchange2010_SP2),
        ),
        throwsA(isA<ServiceVersionException>()),
      );
      expect(server.requests, isEmpty);
    });
  });

  group('GroupMemberPropertyDefinition', () {
    test('removing a contact group member deletes it by key', () async {
      server.responses.add(soapEnvelope(_getContactGroupResponse));
      final service = server.service();

      final group = await ContactGroup.BindWithPropertySet(
        service,
        ItemId.withUniqueId('AAMkDL1'),
        PropertySet(BasePropertySet.IdOnly, [ContactGroupSchema.Members]),
      );
      expect(group.Members.Count, 1);
      expect(group.Members[0].Key, 'AAAAAMemberKey1');

      group.Members.RemoveAt(0);
      server.responses.add(soapEnvelope(_updateContactGroupResponse));
      await group.Update(ConflictResolutionMode.AutoResolve);

      final updateItem = _single(server.lastRequest, 'UpdateItem');
      final deleteField = _single(updateItem, 'DeleteItemField');
      final indexed = _single(deleteField, 'IndexedFieldURI');
      expect(indexed.namespaceUri, ewsTypesNs);
      expect(
        indexed.getAttribute('FieldURI'),
        'distributionlist:Members:Member',
      );
      expect(indexed.getAttribute('FieldIndex'), 'AAAAAMemberKey1');
      expect(elements(updateItem, 'SetItemField'), isEmpty);
      expect(elements(updateItem, 'AppendToItemField'), isEmpty);
    });
  });

  group('Attachments and property definitions', () {
    test('AddItemAttachment creates a typed PostItem attachment', () {
      final message = EmailMessage(server.service());
      final GenericItemAttachment<PostItem> attachment =
          message.Attachments.AddItemAttachment<PostItem>();
      expect(attachment.Item, isA<PostItem>());
      attachment.Item!.Subject = 'Attached post';
      expect(attachment.Item!.Subject, 'Attached post');
      expect(message.Attachments.Count, 1);
      expect(message.Attachments[0], same(attachment));
    });

    test('AddItemAttachment rejects non-attachable item types', () {
      final message = EmailMessage(server.service());
      expect(
        () => message.Attachments.AddItemAttachment<MeetingRequest>(),
        throwsA(isA<InvalidOperationException>()),
      );
    });

    test('ListValuePropertyDefinition parses xs:list values', () {
      final definition = ListValuePropertyDefinition<String>(
        'Values',
        'item:Values',
        [PropertyDefinitionFlags.CanFind],
        ExchangeVersion.Exchange2013,
      );
      expect(definition.Parse('a b c'), 'a,b,c');
      expect(definition.Parse(null), isNull);
      expect(definition.Type, String);
    });

    test('GroupMemberPropertyDefinition writes an IndexedFieldURI', () {
      final definition = GroupMemberPropertyDefinition.withKey('Key1');
      expect(definition.Uri, 'distributionlist:Members:Member');
      expect(definition.GetXmlElementName(), 'IndexedFieldURI');
      expect(
        definition.GetPrintableName(),
        'distributionlist:Members:Member:Key1',
      );
      expect(definition.Type, String);
    });
  });

  group('Sparse and empty elements', () {
    test('empty collections and optional attributes parse cleanly', () async {
      server.responses.add(soapEnvelope(_getSparseMessageResponse));
      final message = await EmailMessage.Bind(
        server.service(),
        ItemId.withUniqueId('AAMkMsg2'),
        PropertySet(BasePropertySet.IdOnly, [
          ItemSchema.InternetMessageHeaders,
          ItemSchema.AllowedResponseActions,
          ItemSchema.NormalizedBody,
          EmailMessageSchema.VotingInformation,
          EmailMessageSchema.IsRead,
        ]),
      );

      // Like the C# API, an empty complex-property element leaves the
      // property unset.
      expect(message.InternetMessageHeaders, isNull);
      expect(message.AllowedResponseActions, isEmpty);
      expect(message.NormalizedBody!.BodyType, BodyType.Text);
      expect(message.NormalizedBody!.IsTruncated, isFalse);
      expect(message.NormalizedBody!.Text, 'plain');
      expect(message.VotingInformation!.UserOptions, isEmpty);
      expect(message.VotingInformation!.VotingResponse, isNull);
      // The element after the empty collections must still be read.
      expect(message.IsRead, isTrue);
    });

    test('managed folder information with an empty comment', () async {
      server.responses.add(soapEnvelope(_getSparseFolderResponse));
      final folder = await Folder.BindWithPropertySet(
        server.service(),
        FolderId.fromUniqueId('AAMkFolder2'),
        PropertySet(BasePropertySet.IdOnly, [
          FolderSchema.DisplayName,
          FolderSchema.ManagedFolderInformation,
        ]),
      );
      final info = folder.ManagedFolderInformation!;
      expect(info.CanDelete, isFalse);
      expect(info.Comment, isNull);
      expect(info.ManagedFolderId, 'mf-002');
      expect(info.HomePage, isNull);
      expect(info.StorageQuota, isNull);
      expect(folder.DisplayName, 'Archive');
    });

    test('empty retention policy tag list', () async {
      server.nextResponse = soapEnvelope(_getEmptyRetentionTagsResponse);
      final response = await GetUserRetentionPolicyTagsRequest(server.service())
          .Execute();
      expect(response.Result, ServiceResult.Success);
      expect(response.RetentionPolicyTags, isEmpty);
    });
  });

  group('MeetingCancellation', () {
    test('RemoveMeetingFromCalendar creates a RemoveItem', () async {
      server.responses.add(soapEnvelope(_getMeetingCancellationResponse));
      final service = server.service();
      final cancellation = await MeetingCancellation.Bind(
        service,
        ItemId.withUniqueId('AAMkCancel1'),
        PropertySet(BasePropertySet.IdOnly, [
          ItemSchema.Subject,
          ItemSchema.AllowedResponseActions,
        ]),
      );
      expect(cancellation.AllowedResponseActions, <ResponseActions>{
        ResponseActions.RemoveFromCalendar,
      });

      server.responses.add(soapEnvelope(_createRemoveItemResponse));
      final results = await cancellation.RemoveMeetingFromCalendar();

      final createItem = _single(server.lastRequest, 'CreateItem');
      expect(createItem.namespaceUri, ewsMessagesNs);
      expect(createItem.getAttribute('MessageDisposition'), isNull);
      final removeItem = _single(createItem, 'RemoveItem');
      expect(removeItem.namespaceUri, ewsTypesNs);
      final ref = _single(removeItem, 'ReferenceItemId');
      expect(ref.getAttribute('Id'), 'AAMkCancel1');
      expect(ref.getAttribute('ChangeKey'), 'DwAAABYAAAA1');
      expect(results.Appointment, isNotNull);
      expect(results.Appointment!.Id!.UniqueId, 'AAMkCal1');
    });
  });
}
