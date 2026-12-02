import 'package:ews/ComplexProperties/DelegateUser.dart';
import 'package:ews/ComplexProperties/Mailbox.dart';
import 'package:ews/ComplexProperties/UserId.dart';
import 'package:ews/Core/Requests/AddDelegateRequest.dart';
import 'package:ews/Core/Requests/GetDelegateRequest.dart';
import 'package:ews/Core/Requests/RemoveDelegateRequest.dart';
import 'package:ews/Core/Requests/UpdateDelegateRequest.dart';
import 'package:ews/Enumerations/DelegateFolderPermissionLevel.dart';
import 'package:ews/Enumerations/ExchangeVersion.dart';
import 'package:ews/Enumerations/MeetingRequestsDeliveryScope.dart';
import 'package:ews/Enumerations/ServiceError.dart';
import 'package:ews/Enumerations/ServiceResult.dart';
import 'package:ews/Exceptions/ServiceResponseException.dart';
import 'package:ews/Exceptions/ServiceValidationException.dart';
import 'package:ews/Exceptions/ServiceVersionException.dart';
import 'package:test/test.dart';
import 'package:xml/xml.dart';

import '_fake_ews_server.dart';

String _delegateUserXml({
  required String sid,
  required String smtp,
  required String name,
  String? permissions,
  bool receiveCopies = false,
  bool viewPrivate = false,
}) =>
    '''
<m:DelegateUser>
  <t:UserId>
    <t:SID>$sid</t:SID>
    <t:PrimarySmtpAddress>$smtp</t:PrimarySmtpAddress>
    <t:DisplayName>$name</t:DisplayName>
  </t:UserId>
  ${permissions == null ? '' : '<t:DelegatePermissions>$permissions</t:DelegatePermissions>'}
  <t:ReceiveCopiesOfMeetingMessages>$receiveCopies</t:ReceiveCopiesOfMeetingMessages>
  <t:ViewPrivateItems>$viewPrivate</t:ViewPrivateItems>
</m:DelegateUser>''';

void main() {
  late FakeEwsServer server;

  setUp(() async {
    server = await FakeEwsServer.start();
  });

  tearDown(() => server.close());

  group('GetDelegate', () {
    test('writes request and parses delegates with permissions', () async {
      server.nextResponse = soapEnvelope('''
<m:GetDelegateResponse ResponseClass="Success">
  <m:ResponseCode>NoError</m:ResponseCode>
  <m:ResponseMessages>
    <m:DelegateUserResponseMessageType ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      ${_delegateUserXml(sid: 'S-1-5-21-1', smtp: 'assistant@contoso.com', name: 'Assistant', receiveCopies: true, permissions: '''
<t:CalendarFolderPermissionLevel>Editor</t:CalendarFolderPermissionLevel>
<t:TasksFolderPermissionLevel>Reviewer</t:TasksFolderPermissionLevel>
<t:InboxFolderPermissionLevel>Author</t:InboxFolderPermissionLevel>
<t:ContactsFolderPermissionLevel>None</t:ContactsFolderPermissionLevel>
<t:NotesFolderPermissionLevel>Custom</t:NotesFolderPermissionLevel>
<t:JournalFolderPermissionLevel>None</t:JournalFolderPermissionLevel>''')}
    </m:DelegateUserResponseMessageType>
    <m:DelegateUserResponseMessageType ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      ${_delegateUserXml(sid: 'S-1-5-21-2', smtp: 'deputy@contoso.com', name: 'Deputy', viewPrivate: true, permissions: '''
<t:CalendarFolderPermissionLevel>Reviewer</t:CalendarFolderPermissionLevel>''')}
    </m:DelegateUserResponseMessageType>
  </m:ResponseMessages>
  <m:DeliverMeetingRequests>DelegatesAndMe</m:DeliverMeetingRequests>
</m:GetDelegateResponse>''');

      final request = GetDelegateRequest(server.service())
        ..Mailbox = Mailbox.fromSmtpAddress('boss@contoso.com')
        ..IncludePermissions = true;
      request.UserIds.add(UserId.withSmtpAddress('assistant@contoso.com'));
      request.UserIds.add(UserId.withSmtpAddress('deputy@contoso.com'));

      final response = await request.Execute();

      // Request XML.
      final getDelegate = elements(server.lastRequest, 'GetDelegate').single;
      expect(getDelegate.namespaceUri, ewsMessagesNs);
      expect(getDelegate.getAttribute('IncludePermissions'), 'true');
      final mailbox = getDelegate.childElements.first;
      expect(mailbox.localName, 'Mailbox');
      expect(mailbox.namespaceUri, ewsMessagesNs);
      expect(
        elements(mailbox, 'EmailAddress').single.innerText,
        'boss@contoso.com',
      );
      final userIds = elements(getDelegate, 'UserIds').single;
      expect(userIds.namespaceUri, ewsMessagesNs);
      final ids = elements(userIds, 'UserId').toList();
      expect(ids, hasLength(2));
      expect(ids.first.namespaceUri, ewsTypesNs);
      expect(
        ids.map((e) => elements(e, 'PrimarySmtpAddress').single.innerText),
        ['assistant@contoso.com', 'deputy@contoso.com'],
      );

      // Parsed response.
      expect(response.Result, ServiceResult.Success);
      expect(response.ErrorCode, ServiceError.NoError);
      expect(
        response.MeetingRequestsDeliveryScope,
        MeetingRequestsDeliveryScope.DelegatesAndMe,
      );
      final users = response.DelegateUserResponses!;
      expect(users, hasLength(2));

      final first = users[0];
      expect(first.Result, ServiceResult.Success);
      final assistant = first.DelegateUser!;
      expect(assistant.UserId!.SID, 'S-1-5-21-1');
      expect(assistant.UserId!.PrimarySmtpAddress, 'assistant@contoso.com');
      expect(assistant.UserId!.DisplayName, 'Assistant');
      expect(
        assistant.Permissions.CalendarFolderPermissionLevel,
        DelegateFolderPermissionLevel.Editor,
      );
      expect(
        assistant.Permissions.TasksFolderPermissionLevel,
        DelegateFolderPermissionLevel.Reviewer,
      );
      expect(
        assistant.Permissions.InboxFolderPermissionLevel,
        DelegateFolderPermissionLevel.Author,
      );
      expect(
        assistant.Permissions.ContactsFolderPermissionLevel,
        DelegateFolderPermissionLevel.None,
      );
      expect(
        assistant.Permissions.NotesFolderPermissionLevel,
        DelegateFolderPermissionLevel.Custom,
      );
      expect(
        assistant.Permissions.JournalFolderPermissionLevel,
        DelegateFolderPermissionLevel.None,
      );
      expect(assistant.ReceiveCopiesOfMeetingMessages, isTrue);
      expect(assistant.ViewPrivateItems, isFalse);
      // A Custom level read from the server may be round-tripped by UpdateDelegate.
      expect(assistant.ValidateUpdateDelegate, returnsNormally);
      expect(
        assistant.ValidateAddDelegate,
        throwsA(isA<ServiceValidationException>()),
      );

      final deputy = users[1].DelegateUser!;
      expect(deputy.UserId!.PrimarySmtpAddress, 'deputy@contoso.com');
      expect(
        deputy.Permissions.CalendarFolderPermissionLevel,
        DelegateFolderPermissionLevel.Reviewer,
      );
      expect(
        deputy.Permissions.InboxFolderPermissionLevel,
        DelegateFolderPermissionLevel.None,
      );
      expect(deputy.ReceiveCopiesOfMeetingMessages, isFalse);
      expect(deputy.ViewPrivateItems, isTrue);
    });

    test('parses response without delegates', () async {
      server.nextResponse = soapEnvelope('''
<m:GetDelegateResponse ResponseClass="Success">
  <m:ResponseCode>NoError</m:ResponseCode>
  <m:DeliverMeetingRequests>DelegatesOnly</m:DeliverMeetingRequests>
</m:GetDelegateResponse>''');

      final request = GetDelegateRequest(server.service())
        ..Mailbox = Mailbox.fromSmtpAddress('boss@contoso.com');

      final response = await request.Execute();

      final getDelegate = elements(server.lastRequest, 'GetDelegate').single;
      expect(getDelegate.getAttribute('IncludePermissions'), 'false');
      expect(elements(getDelegate, 'UserIds'), isEmpty);

      expect(response.DelegateUserResponses, isEmpty);
      expect(
        response.MeetingRequestsDeliveryScope,
        MeetingRequestsDeliveryScope.DelegatesOnly,
      );
    });

    test('throws on a top-level error response', () async {
      server.nextResponse = soapEnvelope('''
<m:GetDelegateResponse ResponseClass="Error">
  <m:MessageText>The mailbox has no delegates.</m:MessageText>
  <m:ResponseCode>ErrorNotDelegate</m:ResponseCode>
  <m:DescriptiveLinkKey>0</m:DescriptiveLinkKey>
</m:GetDelegateResponse>''');

      final request = GetDelegateRequest(server.service())
        ..Mailbox = Mailbox.fromSmtpAddress('boss@contoso.com');

      await expectLater(
        request.Execute(),
        throwsA(
          isA<ServiceResponseException>().having(
            (e) => e.Response.ErrorCode,
            'ErrorCode',
            ServiceError.ErrorNotDelegate,
          ),
        ),
      );
    });

    test('defaults DeliverMeetingRequests to NoForward when absent', () async {
      server.nextResponse = soapEnvelope('''
<m:GetDelegateResponse ResponseClass="Success">
  <m:ResponseCode>NoError</m:ResponseCode>
  <m:ResponseMessages>
    <m:DelegateUserResponseMessageType ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      ${_delegateUserXml(sid: 'S-1-5-21-3', smtp: 'a@contoso.com', name: 'A')}
    </m:DelegateUserResponseMessageType>
  </m:ResponseMessages>
</m:GetDelegateResponse>''');

      final request = GetDelegateRequest(server.service())
        ..Mailbox = Mailbox.fromSmtpAddress('boss@contoso.com');
      final response = await request.Execute();

      final user = response.DelegateUserResponses!.single.DelegateUser!;
      expect(user.UserId!.PrimarySmtpAddress, 'a@contoso.com');
      expect(
        user.Permissions.CalendarFolderPermissionLevel,
        DelegateFolderPermissionLevel.None,
      );
      expect(
        response.MeetingRequestsDeliveryScope,
        MeetingRequestsDeliveryScope.NoForward,
      );
    });

    test('requires a mailbox', () async {
      final request = GetDelegateRequest(server.service());
      await expectLater(request.Execute(), throwsA(anything));
      expect(server.requests, isEmpty);
    });
  });

  group('AddDelegate', () {
    test('writes delegate users and loads results into them', () async {
      server.nextResponse = soapEnvelope('''
<m:AddDelegateResponse ResponseClass="Success">
  <m:ResponseCode>NoError</m:ResponseCode>
  <m:ResponseMessages>
    <m:DelegateUserResponseMessageType ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      ${_delegateUserXml(sid: 'S-1-5-21-9', smtp: 'assistant@contoso.com', name: 'Assistant', receiveCopies: true, permissions: '''
<t:CalendarFolderPermissionLevel>Editor</t:CalendarFolderPermissionLevel>
<t:TasksFolderPermissionLevel>None</t:TasksFolderPermissionLevel>
<t:InboxFolderPermissionLevel>Reviewer</t:InboxFolderPermissionLevel>
<t:ContactsFolderPermissionLevel>None</t:ContactsFolderPermissionLevel>
<t:NotesFolderPermissionLevel>None</t:NotesFolderPermissionLevel>
<t:JournalFolderPermissionLevel>None</t:JournalFolderPermissionLevel>''')}
    </m:DelegateUserResponseMessageType>
  </m:ResponseMessages>
</m:AddDelegateResponse>''');

      final delegate = DelegateUser.withSmtpAddress('assistant@contoso.com')
        ..ReceiveCopiesOfMeetingMessages = true;
      delegate.Permissions.CalendarFolderPermissionLevel =
          DelegateFolderPermissionLevel.Editor;
      delegate.Permissions.InboxFolderPermissionLevel =
          DelegateFolderPermissionLevel.Reviewer;

      final request = AddDelegateRequest(server.service())
        ..Mailbox = Mailbox.fromSmtpAddress('boss@contoso.com')
        ..MeetingRequestsDeliveryScope =
            MeetingRequestsDeliveryScope.DelegatesAndSendInformationToMe;
      request.DelegateUsers.add(delegate);

      final response = await request.Execute();

      // Request XML.
      final add = elements(server.lastRequest, 'AddDelegate').single;
      expect(add.namespaceUri, ewsMessagesNs);
      expect(add.childElements.map((e) => e.localName), [
        'Mailbox',
        'DelegateUsers',
        'DeliverMeetingRequests',
      ]);
      expect(add.childElements.map((e) => e.namespaceUri).toSet(), {
        ewsMessagesNs,
      });
      final delegateUser = elements(add, 'DelegateUser').single;
      expect(delegateUser.namespaceUri, ewsTypesNs);
      expect(delegateUser.childElements.map((e) => e.localName), [
        'UserId',
        'DelegatePermissions',
        'ReceiveCopiesOfMeetingMessages',
        'ViewPrivateItems',
      ]);
      expect(
        elements(delegateUser, 'PrimarySmtpAddress').single.innerText,
        'assistant@contoso.com',
      );
      final permissions = elements(delegateUser, 'DelegatePermissions').single;
      expect(permissions.namespaceUri, ewsTypesNs);
      expect(
        {for (final e in permissions.childElements) e.localName: e.innerText},
        {
          'CalendarFolderPermissionLevel': 'Editor',
          'TasksFolderPermissionLevel': 'None',
          'InboxFolderPermissionLevel': 'Reviewer',
          'ContactsFolderPermissionLevel': 'None',
          'NotesFolderPermissionLevel': 'None',
          'JournalFolderPermissionLevel': 'None',
        },
      );
      expect(
        elements(
          delegateUser,
          'ReceiveCopiesOfMeetingMessages',
        ).single.innerText,
        'true',
      );
      expect(
        elements(delegateUser, 'ViewPrivateItems').single.innerText,
        'false',
      );
      expect(
        elements(add, 'DeliverMeetingRequests').single.innerText,
        'DelegatesAndSendInformationToMe',
      );

      // Parsed response: the existing DelegateUser instance is updated.
      expect(response.Result, ServiceResult.Success);
      final results = response.DelegateUserResponses!;
      expect(results, hasLength(1));
      expect(identical(results.single.DelegateUser, delegate), isTrue);
      expect(delegate.UserId!.SID, 'S-1-5-21-9');
      expect(delegate.UserId!.DisplayName, 'Assistant');
    });

    test('rejects Custom permission levels', () async {
      final delegate = DelegateUser.withSmtpAddress('assistant@contoso.com');
      delegate.Permissions.TasksFolderPermissionLevel =
          DelegateFolderPermissionLevel.Custom;
      final request = AddDelegateRequest(server.service())
        ..Mailbox = Mailbox.fromSmtpAddress('boss@contoso.com');
      request.DelegateUsers.add(delegate);

      await expectLater(
        request.Execute(),
        throwsA(isA<ServiceValidationException>()),
      );
      expect(server.requests, isEmpty);
    });
    test('rejects NoForward before Exchange 2010 SP1', () async {
      final request =
          AddDelegateRequest(server.service(ExchangeVersion.Exchange2010))
            ..Mailbox = Mailbox.fromSmtpAddress('boss@contoso.com')
            ..MeetingRequestsDeliveryScope =
                MeetingRequestsDeliveryScope.NoForward;
      request.DelegateUsers.add(
        DelegateUser.withSmtpAddress('assistant@contoso.com'),
      );

      await expectLater(
        request.Execute(),
        throwsA(isA<ServiceVersionException>()),
      );
      expect(server.requests, isEmpty);
    });
  });

  test(
    'UpdateDelegate writes delegate users and parses per-user errors',
    () async {
      server.nextResponse = soapEnvelope('''
<m:UpdateDelegateResponse ResponseClass="Success">
  <m:ResponseCode>NoError</m:ResponseCode>
  <m:ResponseMessages>
    <m:DelegateUserResponseMessageType ResponseClass="Error">
      <m:MessageText>The delegate does not exist in the delegate list.</m:MessageText>
      <m:ResponseCode>ErrorDelegateNoUser</m:ResponseCode>
      <m:DescriptiveLinkKey>0</m:DescriptiveLinkKey>
    </m:DelegateUserResponseMessageType>
  </m:ResponseMessages>
</m:UpdateDelegateResponse>''');

      final delegate = DelegateUser.withSmtpAddress('nobody@contoso.com')
        ..ViewPrivateItems = true;
      final request = UpdateDelegateRequest(server.service())
        ..Mailbox = Mailbox.fromSmtpAddress('boss@contoso.com')
        ..MeetingRequestsDeliveryScope = MeetingRequestsDeliveryScope.NoForward;
      request.DelegateUsers.add(delegate);

      final response = await request.Execute();

      final update = elements(server.lastRequest, 'UpdateDelegate').single;
      expect(update.namespaceUri, ewsMessagesNs);
      expect(elements(update, 'ViewPrivateItems').single.innerText, 'true');
      expect(
        elements(update, 'DeliverMeetingRequests').single.innerText,
        'NoForward',
      );

      expect(response.Result, ServiceResult.Success);
      final result = response.DelegateUserResponses!.single;
      expect(result.Result, ServiceResult.Error);
      expect(result.ErrorCode, ServiceError.ErrorDelegateNoUser);
    },
  );

  test('RemoveDelegate writes user ids', () async {
    server.nextResponse = soapEnvelope('''
<m:RemoveDelegateResponse ResponseClass="Success">
  <m:ResponseCode>NoError</m:ResponseCode>
  <m:ResponseMessages>
    <m:DelegateUserResponseMessageType ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
    </m:DelegateUserResponseMessageType>
  </m:ResponseMessages>
</m:RemoveDelegateResponse>''');

    final request = RemoveDelegateRequest(server.service())
      ..Mailbox = Mailbox.fromSmtpAddress('boss@contoso.com');
    request.UserIds.add(UserId.withSmtpAddress('assistant@contoso.com'));

    final response = await request.Execute();

    final remove = elements(server.lastRequest, 'RemoveDelegate').single;
    expect(remove.namespaceUri, ewsMessagesNs);
    final userIds = elements(remove, 'UserIds').single;
    expect(userIds.namespaceUri, ewsMessagesNs);
    expect(
      elements(userIds, 'PrimarySmtpAddress').single.innerText,
      'assistant@contoso.com',
    );

    final result = response.DelegateUserResponses!.single;
    expect(result.Result, ServiceResult.Success);
    expect(result.DelegateUser, isNull);
  });
}
