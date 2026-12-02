import 'package:ews/Exceptions/ArgumentException.dart';
import 'package:ews/Exceptions/InvalidOperationException.dart';
import 'package:ews/ews.dart';
import 'package:test/test.dart';
import 'package:xml/xml.dart' as xml;

import '_fake_ews_server.dart';

const _meetingRequestId = 'AAMkMtgReq1';
const _meetingRequestChangeKey = 'CwAAABYAAAAreq';
const _appointmentId = 'AAMkCal1';
const _appointmentChangeKey = 'DwAAABYAAAAcal';

const _getMeetingRequestResponse =
    '''
<m:GetItemResponse>
  <m:ResponseMessages>
    <m:GetItemResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Items>
        <t:MeetingRequest>
          <t:ItemId Id="$_meetingRequestId" ChangeKey="$_meetingRequestChangeKey"/>
          <t:Subject>Quarterly planning</t:Subject>
          <t:Sender>
            <t:Mailbox>
              <t:Name>Alice Organizer</t:Name>
              <t:EmailAddress>alice@contoso.com</t:EmailAddress>
              <t:RoutingType>SMTP</t:RoutingType>
            </t:Mailbox>
          </t:Sender>
          <t:From>
            <t:Mailbox>
              <t:Name>Alice Organizer</t:Name>
              <t:EmailAddress>alice@contoso.com</t:EmailAddress>
              <t:RoutingType>SMTP</t:RoutingType>
            </t:Mailbox>
          </t:From>
          <t:IsRead>false</t:IsRead>
          <t:ReceivedBy>
            <t:Mailbox>
              <t:Name>Bob Attendee</t:Name>
              <t:EmailAddress>bob@contoso.com</t:EmailAddress>
              <t:RoutingType>SMTP</t:RoutingType>
            </t:Mailbox>
          </t:ReceivedBy>
          <t:ReceivedRepresenting>
            <t:Mailbox>
              <t:Name>Bob Attendee</t:Name>
              <t:EmailAddress>bob@contoso.com</t:EmailAddress>
              <t:RoutingType>SMTP</t:RoutingType>
            </t:Mailbox>
          </t:ReceivedRepresenting>
          <t:AssociatedCalendarItemId Id="$_appointmentId" ChangeKey="$_appointmentChangeKey"/>
          <t:IsDelegated>false</t:IsDelegated>
          <t:IsOutOfDate>false</t:IsOutOfDate>
          <t:HasBeenProcessed>true</t:HasBeenProcessed>
          <t:ResponseType>NoResponseReceived</t:ResponseType>
          <t:MeetingRequestType>NewMeetingRequest</t:MeetingRequestType>
          <t:IntendedFreeBusyStatus>Busy</t:IntendedFreeBusyStatus>
          <t:Start>2026-12-07T15:00:00Z</t:Start>
          <t:End>2026-12-07T16:30:00Z</t:End>
          <t:IsAllDayEvent>false</t:IsAllDayEvent>
          <t:LegacyFreeBusyStatus>Tentative</t:LegacyFreeBusyStatus>
          <t:Location>Room 42</t:Location>
          <t:IsMeeting>true</t:IsMeeting>
          <t:IsCancelled>false</t:IsCancelled>
          <t:IsRecurring>false</t:IsRecurring>
          <t:MeetingRequestWasSent>false</t:MeetingRequestWasSent>
          <t:CalendarItemType>Single</t:CalendarItemType>
          <t:MyResponseType>NoResponseReceived</t:MyResponseType>
          <t:Organizer>
            <t:Mailbox>
              <t:Name>Alice Organizer</t:Name>
              <t:EmailAddress>alice@contoso.com</t:EmailAddress>
              <t:RoutingType>SMTP</t:RoutingType>
            </t:Mailbox>
          </t:Organizer>
          <t:Duration>PT1H30M</t:Duration>
          <t:AppointmentSequenceNumber>0</t:AppointmentSequenceNumber>
        </t:MeetingRequest>
      </m:Items>
    </m:GetItemResponseMessage>
  </m:ResponseMessages>
</m:GetItemResponse>''';

const _getAppointmentResponse =
    '''
<m:GetItemResponse>
  <m:ResponseMessages>
    <m:GetItemResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Items>
        <t:CalendarItem>
          <t:ItemId Id="$_appointmentId" ChangeKey="$_appointmentChangeKey"/>
          <t:Subject>Weekly sync</t:Subject>
          <t:Start>2026-12-07T15:00:00Z</t:Start>
          <t:End>2026-12-07T16:00:00Z</t:End>
          <t:OriginalStart>2026-12-07T15:00:00Z</t:OriginalStart>
          <t:IsAllDayEvent>false</t:IsAllDayEvent>
          <t:LegacyFreeBusyStatus>Busy</t:LegacyFreeBusyStatus>
          <t:Location>Room 7</t:Location>
          <t:IsMeeting>true</t:IsMeeting>
          <t:IsRecurring>false</t:IsRecurring>
          <t:CalendarItemType>RecurringMaster</t:CalendarItemType>
          <t:MyResponseType>Organizer</t:MyResponseType>
          <t:FirstOccurrence>
            <t:ItemId Id="AAMkOcc1" ChangeKey="DwAAABYAAAAo1"/>
            <t:Start>2026-12-07T15:00:00Z</t:Start>
            <t:End>2026-12-07T16:00:00Z</t:End>
            <t:OriginalStart>2026-12-07T15:00:00Z</t:OriginalStart>
          </t:FirstOccurrence>
          <t:LastOccurrence>
            <t:ItemId Id="AAMkOcc9" ChangeKey="DwAAABYAAAAo9"/>
            <t:Start>2027-02-01T15:00:00Z</t:Start>
            <t:End>2027-02-01T16:00:00Z</t:End>
            <t:OriginalStart>2027-02-01T15:00:00Z</t:OriginalStart>
          </t:LastOccurrence>
          <t:ModifiedOccurrences>
            <t:Occurrence>
              <t:ItemId Id="AAMkOcc3" ChangeKey="DwAAABYAAAAo3"/>
              <t:Start>2026-12-21T17:00:00Z</t:Start>
              <t:End>2026-12-21T18:00:00Z</t:End>
              <t:OriginalStart>2026-12-21T15:00:00Z</t:OriginalStart>
            </t:Occurrence>
          </t:ModifiedOccurrences>
          <t:DeletedOccurrences>
            <t:DeletedOccurrence>
              <t:Start>2026-12-28T15:00:00Z</t:Start>
            </t:DeletedOccurrence>
          </t:DeletedOccurrences>
        </t:CalendarItem>
      </m:Items>
    </m:GetItemResponseMessage>
  </m:ResponseMessages>
</m:GetItemResponse>''';

/// CreateItem response for a response object. [items] is the content of
/// m:Items (Exchange returns the updated calendar item and/or the saved
/// response message, or nothing when the response is only sent).
String _createItemResponse([String items = '']) => soapEnvelope('''
<m:CreateItemResponse>
  <m:ResponseMessages>
    <m:CreateItemResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Items>$items</m:Items>
    </m:CreateItemResponseMessage>
  </m:ResponseMessages>
</m:CreateItemResponse>''');

xml.XmlElement _single(xml.XmlNode node, String localName) {
  final found = elements(node, localName).toList();
  expect(found, hasLength(1), reason: 'expected exactly one <$localName>');
  return found.single;
}

/// Local names of the element children of [element], in order.
List<String> _childNames(xml.XmlElement element) =>
    element.childElements.map((e) => e.name.local).toList();

void main() {
  late FakeEwsServer server;

  setUp(() async {
    server = await FakeEwsServer.start();
  });

  tearDown(() async {
    await server.close();
  });

  Future<MeetingRequest> bindMeetingRequest(ExchangeService service) {
    server.responses.add(soapEnvelope(_getMeetingRequestResponse));
    return MeetingRequest.Bind(service, ItemId.withUniqueId(_meetingRequestId));
  }

  Future<Appointment> bindAppointment(ExchangeService service) {
    server.responses.add(soapEnvelope(_getAppointmentResponse));
    return Appointment.BindWithItemId(
      service,
      ItemId.withUniqueId(_appointmentId),
    );
  }

  /// Checks the CreateItem request written for a calendar response object and
  /// returns the response object element (AcceptItem, DeclineItem, ...).
  xml.XmlElement expectResponseObject(
    String elementName,
    String messageDisposition,
    String referenceId,
    String referenceChangeKey,
  ) {
    final request = server.lastRequest;
    final createItem = _single(request, 'CreateItem');
    expect(createItem.namespaceUri, ewsMessagesNs);
    expect(createItem.getAttribute('MessageDisposition'), messageDisposition);
    expect(createItem.getAttribute('SendMeetingInvitations'), isNull);

    final items = _single(createItem, 'Items');
    expect(items.namespaceUri, ewsMessagesNs);
    expect(_childNames(items), [elementName]);

    final responseObject = items.childElements.single;
    expect(responseObject.namespaceUri, ewsTypesNs);
    final reference = _single(responseObject, 'ReferenceItemId');
    expect(reference.namespaceUri, ewsTypesNs);
    expect(reference.getAttribute('Id'), referenceId);
    expect(reference.getAttribute('ChangeKey'), referenceChangeKey);
    return responseObject;
  }

  group('MeetingRequest', () {
    test('binding reads the newly enabled meeting properties', () async {
      final service = server.service();
      final request = await bindMeetingRequest(service);

      final getItem = _single(server.lastRequest, 'GetItem');
      expect(_single(getItem, 'ItemId').getAttribute('Id'), _meetingRequestId);

      expect(request.Subject, 'Quarterly planning');
      expect(request.MeetingRequestType, MeetingRequestType.NewMeetingRequest);
      expect(request.IntendedFreeBusyStatus, LegacyFreeBusyStatus.Busy);
      expect(request.LegacyFreeBusyStatus, LegacyFreeBusyStatus.Tentative);
      expect(request.Start!.toUtc(), DateTime.utc(2026, 12, 7, 15));
      expect(request.End!.toUtc(), DateTime.utc(2026, 12, 7, 16, 30));
      expect(request.Duration!.getTotalMinutes(), 90);
      expect(request.Organizer!.Address, 'alice@contoso.com');
      expect(request.Organizer!.Name, 'Alice Organizer');
      expect(request.Location, 'Room 42');
      expect(request.IsMeeting, isTrue);
      expect(request.AssociatedAppointmentId!.UniqueId, _appointmentId);

      // EmailMessageSchema properties enabled alongside.
      expect(request.From!.Address, 'alice@contoso.com');
      expect(request.ReceivedBy!.Address, 'bob@contoso.com');
      expect(request.ReceivedRepresenting!.Name, 'Bob Attendee');
    });

    test('Accept(true) sends an AcceptItem and saves a copy', () async {
      final service = server.service();
      final request = await bindMeetingRequest(service);

      server.responses.add(
        _createItemResponse('''
<t:CalendarItem>
  <t:ItemId Id="$_appointmentId" ChangeKey="DwAAABYAAAAnew"/>
</t:CalendarItem>'''),
      );
      final results = await request.Accept(true);

      final accept = expectResponseObject(
        'AcceptItem',
        'SendAndSaveCopy',
        _meetingRequestId,
        _meetingRequestChangeKey,
      );
      expect(_childNames(accept), ['ReferenceItemId']);
      // No SavedItemFolderId: the copy goes to Sent Items.
      expect(elements(server.lastRequest, 'SavedItemFolderId'), isEmpty);

      expect(results.Appointment, isNotNull);
      expect(results.Appointment!.Id!.UniqueId, _appointmentId);
      expect(results.Appointment!.Id!.ChangeKey, 'DwAAABYAAAAnew');
      expect(results.MeetingResponse, isNull);
    });

    test(
      'AcceptTentatively(false) saves a TentativelyAcceptItem draft',
      () async {
        final service = server.service();
        final request = await bindMeetingRequest(service);

        server.responses.add(
          _createItemResponse('''
<t:MeetingResponse>
  <t:ItemId Id="AAMkDraftResp" ChangeKey="CwAAABYAAAAdraft"/>
</t:MeetingResponse>'''),
        );
        final results = await request.AcceptTentatively(false);

        expectResponseObject(
          'TentativelyAcceptItem',
          'SaveOnly',
          _meetingRequestId,
          _meetingRequestChangeKey,
        );
        expect(results.MeetingResponse, isNotNull);
        expect(results.MeetingResponse!.Id!.UniqueId, 'AAMkDraftResp');
        expect(results.Appointment, isNull);
      },
    );

    test('Decline(true) sends a DeclineItem', () async {
      final service = server.service();
      final request = await bindMeetingRequest(service);

      server.responses.add(_createItemResponse());
      final results = await request.Decline(true);

      final decline = expectResponseObject(
        'DeclineItem',
        'SendAndSaveCopy',
        _meetingRequestId,
        _meetingRequestChangeKey,
      );
      expect(_childNames(decline), ['ReferenceItemId']);
      expect(results.Appointment, isNull);
      expect(results.MeetingRequest, isNull);
      expect(results.MeetingResponse, isNull);
      expect(results.MeetingCancellation, isNull);
    });

    test(
      'a customized accept message writes body and sensitivity in schema order',
      () async {
        final service = server.service();
        final request = await bindMeetingRequest(service);

        final accept = request.CreateAcceptMessage(false);
        expect(accept.Tentative, isFalse);
        accept.Body = MessageBody.withText('See you there', BodyType.Text);
        accept.Sensitivity = Sensitivity.Private;
        accept.IsReadReceiptRequested = true;

        server.responses.add(
          _createItemResponse('''
<t:MeetingResponse>
  <t:ItemId Id="AAMkDraftResp" ChangeKey="CwAAABYAAAAdraft"/>
</t:MeetingResponse>'''),
        );
        final results = await accept.SaveCalendarResponseWithWellKnownFolder(
          WellKnownFolderName.Drafts,
        );

        final acceptItem = expectResponseObject(
          'AcceptItem',
          'SaveOnly',
          _meetingRequestId,
          _meetingRequestChangeKey,
        );
        expect(_childNames(acceptItem), [
          'Sensitivity',
          'Body',
          'IsReadReceiptRequested',
          'ReferenceItemId',
        ]);
        expect(_single(acceptItem, 'Sensitivity').innerText, 'Private');
        final body = _single(acceptItem, 'Body');
        expect(body.getAttribute('BodyType'), 'Text');
        expect(body.innerText, 'See you there');

        final savedFolder = _single(server.lastRequest, 'SavedItemFolderId');
        expect(savedFolder.namespaceUri, ewsMessagesNs);
        expect(
          _single(savedFolder, 'DistinguishedFolderId').getAttribute('Id'),
          'drafts',
        );
        expect(results.MeetingResponse!.Id!.UniqueId, 'AAMkDraftResp');
      },
    );

    test('an unsaved meeting request cannot be responded to', () {
      final service = server.service();
      expect(
        () => MeetingRequest(service).Accept(true),
        throwsA(isA<InvalidOperationException>()),
      );
    });
  });

  group('Appointment', () {
    test('binding reads occurrences and free/busy status', () async {
      final service = server.service();
      final appointment = await bindAppointment(service);

      expect(appointment.LegacyFreeBusyStatus, LegacyFreeBusyStatus.Busy);
      expect(appointment.OriginalStart!.toUtc(), DateTime.utc(2026, 12, 7, 15));
      expect(appointment.FirstOccurrence!.ItemId!.UniqueId, 'AAMkOcc1');
      expect(appointment.LastOccurrence!.ItemId!.UniqueId, 'AAMkOcc9');
      expect(
        appointment.LastOccurrence!.Start!.toUtc(),
        DateTime.utc(2027, 2, 1, 15),
      );
      expect(appointment.ModifiedOccurrences!.Count, 1);
      final modified = appointment.ModifiedOccurrences!.Items.single;
      expect(modified.ItemId!.UniqueId, 'AAMkOcc3');
      expect(modified.OriginalStart!.toUtc(), DateTime.utc(2026, 12, 21, 15));
      expect(appointment.DeletedOccurrences!.Count, 1);
      expect(
        appointment.DeletedOccurrences!.Items.single.OriginalStart!.toUtc(),
        DateTime.utc(2026, 12, 28, 15),
      );
    });

    test(
      'Accept(true) and AcceptTentatively(true) on an appointment',
      () async {
        final service = server.service();
        final appointment = await bindAppointment(service);

        server.responses.add(_createItemResponse());
        await appointment.Accept(true);
        expectResponseObject(
          'AcceptItem',
          'SendAndSaveCopy',
          _appointmentId,
          _appointmentChangeKey,
        );

        server.responses.add(_createItemResponse());
        await appointment.AcceptTentatively(true);
        expectResponseObject(
          'TentativelyAcceptItem',
          'SendAndSaveCopy',
          _appointmentId,
          _appointmentChangeKey,
        );
      },
    );

    test('Decline(false) saves a DeclineItem draft', () async {
      final service = server.service();
      final appointment = await bindAppointment(service);

      server.responses.add(
        _createItemResponse('''
<t:MeetingResponse>
  <t:ItemId Id="AAMkDeclineDraft" ChangeKey="CwAAABYAAAAdecl"/>
</t:MeetingResponse>'''),
      );
      final results = await appointment.Decline(false);

      expectResponseObject(
        'DeclineItem',
        'SaveOnly',
        _appointmentId,
        _appointmentChangeKey,
      );
      expect(results.MeetingResponse!.Id!.UniqueId, 'AAMkDeclineDraft');
    });

    test('CancelMeeting() sends a CancelCalendarItem', () async {
      final service = server.service();
      final appointment = await bindAppointment(service);

      server.responses.add(
        _createItemResponse('''
<t:CalendarItem>
  <t:ItemId Id="$_appointmentId" ChangeKey="DwAAABYAAAAcanc"/>
</t:CalendarItem>'''),
      );
      final results = await appointment.CancelMeeting();

      final cancel = expectResponseObject(
        'CancelCalendarItem',
        'SendAndSaveCopy',
        _appointmentId,
        _appointmentChangeKey,
      );
      expect(_childNames(cancel), ['ReferenceItemId']);
      expect(results.Appointment!.Id!.ChangeKey, 'DwAAABYAAAAcanc');
    });

    test(
      'CancelMeetingWithMessageText writes NewBodyContent as HTML',
      () async {
        final service = server.service();
        final appointment = await bindAppointment(service);

        server.responses.add(_createItemResponse());
        await appointment.CancelMeetingWithMessageText('Sorry, cancelled.');

        final cancel = expectResponseObject(
          'CancelCalendarItem',
          'SendAndSaveCopy',
          _appointmentId,
          _appointmentChangeKey,
        );
        expect(_childNames(cancel), ['ReferenceItemId', 'NewBodyContent']);
        final body = _single(cancel, 'NewBodyContent');
        expect(body.namespaceUri, ewsTypesNs);
        expect(body.getAttribute('BodyType'), 'HTML');
        expect(body.innerText, 'Sorry, cancelled.');
      },
    );

    test('CreateCancelMeetingMessage can be sent without a copy', () async {
      final service = server.service();
      final appointment = await bindAppointment(service);

      final cancel = appointment.CreateCancelMeetingMessage();
      cancel.Body = MessageBody.withText('Moved online', BodyType.Text);
      server.responses.add(_createItemResponse());
      await cancel.Send();

      final element = expectResponseObject(
        'CancelCalendarItem',
        'SendOnly',
        _appointmentId,
        _appointmentChangeKey,
      );
      expect(
        _single(element, 'NewBodyContent').getAttribute('BodyType'),
        'Text',
      );
    });

    test(
      'Forward writes a ForwardItem with recipients and body prefix',
      () async {
        final service = server.service();
        final appointment = await bindAppointment(service);

        server.responses.add(_createItemResponse());
        await appointment.Forward(MessageBody.withText('FYI', BodyType.Text), [
          EmailAddress(smtpAddress: 'carol@contoso.com'),
        ]);

        final forward = expectResponseObject(
          'ForwardItem',
          'SendAndSaveCopy',
          _appointmentId,
          _appointmentChangeKey,
        );
        expect(_childNames(forward), [
          'ToRecipients',
          'ReferenceItemId',
          'NewBodyContent',
        ]);
        expect(
          _single(_single(forward, 'ToRecipients'), 'EmailAddress').innerText,
          'carol@contoso.com',
        );
        expect(_single(forward, 'NewBodyContent').innerText, 'FYI');
      },
    );

    test('Reply(replyAll: true) writes a ReplyAllToItem', () async {
      final service = server.service();
      final appointment = await bindAppointment(service);

      server.responses.add(_createItemResponse());
      await appointment.Reply(MessageBody.withText('Thanks'), true);

      expectResponseObject(
        'ReplyAllToItem',
        'SendAndSaveCopy',
        _appointmentId,
        _appointmentChangeKey,
      );
    });

    test(
      'server errors from a response object surface to the caller',
      () async {
        final service = server.service();
        final appointment = await bindAppointment(service);

        server.responses.add(
          soapEnvelope('''
<m:CreateItemResponse>
  <m:ResponseMessages>
    <m:CreateItemResponseMessage ResponseClass="Error">
      <m:MessageText>The meeting is in the past.</m:MessageText>
      <m:ResponseCode>ErrorCalendarMeetingRequestIsOutOfDate</m:ResponseCode>
      <m:DescriptiveLinkKey>0</m:DescriptiveLinkKey>
      <m:Items/>
    </m:CreateItemResponseMessage>
  </m:ResponseMessages>
</m:CreateItemResponse>'''),
        );
        await expectLater(
          appointment.Accept(true),
          throwsA(isA<ServiceResponseException>()),
        );
      },
    );

    test('BindToOccurrence writes an OccurrenceItemId', () async {
      final service = server.service();
      server.responses.add(soapEnvelope(_getAppointmentResponse));

      await Appointment.BindToOccurrence(
        service,
        ItemId.withUniqueId('AAMkMaster'),
        3,
      );

      final itemIds = _single(
        _single(server.lastRequest, 'GetItem'),
        'ItemIds',
      );
      expect(_childNames(itemIds), ['OccurrenceItemId']);
      final occurrence = itemIds.childElements.single;
      expect(occurrence.namespaceUri, ewsTypesNs);
      expect(occurrence.getAttribute('RecurringMasterId'), 'AAMkMaster');
      expect(occurrence.getAttribute('InstanceIndex'), '3');

      expect(
        () => AppointmentOccurrenceId('AAMkMaster', 0),
        throwsA(isA<ArgumentException>()),
      );
    });

    test('BindToRecurringMaster writes a RecurringMasterItemId', () async {
      final service = server.service();
      server.responses.add(soapEnvelope(_getAppointmentResponse));

      await Appointment.BindToRecurringMasterWithPropertySet(
        service,
        ItemId.withUniqueId('AAMkOcc3'),
        PropertySet.IdOnly,
      );

      final itemIds = _single(
        _single(server.lastRequest, 'GetItem'),
        'ItemIds',
      );
      expect(_childNames(itemIds), ['RecurringMasterItemId']);
      expect(
        itemIds.childElements.single.getAttribute('OccurrenceId'),
        'AAMkOcc3',
      );
      expect(
        RecurringAppointmentMasterId('x').GetXmlElementName(),
        'RecurringMasterItemId',
      );
    });

    test(
      'DeleteWithSendCancellationsMode sets SendMeetingCancellations',
      () async {
        final service = server.service();
        final appointment = await bindAppointment(service);

        server.responses.add(
          soapEnvelope('''
<m:DeleteItemResponse>
  <m:ResponseMessages>
    <m:DeleteItemResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
    </m:DeleteItemResponseMessage>
  </m:ResponseMessages>
</m:DeleteItemResponse>'''),
        );
        await appointment.DeleteWithSendCancellationsMode(
          DeleteMode.MoveToDeletedItems,
          SendCancellationsMode.SendOnlyToAll,
        );

        final deleteItem = _single(server.lastRequest, 'DeleteItem');
        expect(deleteItem.getAttribute('DeleteType'), 'MoveToDeletedItems');
        expect(
          deleteItem.getAttribute('SendMeetingCancellations'),
          'SendOnlyToAll',
        );
      },
    );

    test(
      'UpdateWithSendInvitationsOrCancellationsMode sets the invitations mode',
      () async {
        final service = server.service();
        final appointment = await bindAppointment(service);
        appointment.Location = 'Room 8';
        appointment.LegacyFreeBusyStatus = LegacyFreeBusyStatus.OOF;

        server.responses.add(
          soapEnvelope('''
<m:UpdateItemResponse>
  <m:ResponseMessages>
    <m:UpdateItemResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Items>
        <t:CalendarItem>
          <t:ItemId Id="$_appointmentId" ChangeKey="DwAAABYAAAAupd"/>
        </t:CalendarItem>
      </m:Items>
      <m:ConflictResults><t:Count>0</t:Count></m:ConflictResults>
    </m:UpdateItemResponseMessage>
  </m:ResponseMessages>
</m:UpdateItemResponse>'''),
        );
        await appointment.UpdateWithSendInvitationsOrCancellationsMode(
          ConflictResolutionMode.AlwaysOverwrite,
          SendInvitationsOrCancellationsMode.SendToChangedAndSaveCopy,
        );

        final updateItem = _single(server.lastRequest, 'UpdateItem');
        expect(
          updateItem.getAttribute('ConflictResolution'),
          'AlwaysOverwrite',
        );
        expect(
          updateItem.getAttribute('SendMeetingInvitationsOrCancellations'),
          'SendToChangedAndSaveCopy',
        );
        final uris = elements(
          updateItem,
          'FieldURI',
        ).map((e) => e.getAttribute('FieldURI')).toList();
        expect(
          uris,
          containsAll(['calendar:Location', 'calendar:LegacyFreeBusyStatus']),
        );
        expect(_single(updateItem, 'LegacyFreeBusyStatus').innerText, 'OOF');
        expect(appointment.Id!.ChangeKey, 'DwAAABYAAAAupd');
      },
    );
  });

  group('meeting messages', () {
    test('MeetingResponse reads Start, End and the proposed times', () async {
      final service = server.service();
      server.responses.add(
        soapEnvelope('''
<m:GetItemResponse>
  <m:ResponseMessages>
    <m:GetItemResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Items>
        <t:MeetingResponse>
          <t:ItemId Id="AAMkResp1" ChangeKey="CwAAABYAAAAresp"/>
          <t:Subject>Tentative: Quarterly planning</t:Subject>
          <t:ResponseType>Tentative</t:ResponseType>
          <t:Start>2026-12-07T15:00:00Z</t:Start>
          <t:End>2026-12-07T16:30:00Z</t:End>
          <t:Location>Room 42</t:Location>
          <t:CalendarItemType>Single</t:CalendarItemType>
          <t:ProposedStart>2026-12-08T09:00:00Z</t:ProposedStart>
          <t:ProposedEnd>2026-12-08T10:30:00Z</t:ProposedEnd>
        </t:MeetingResponse>
      </m:Items>
    </m:GetItemResponseMessage>
  </m:ResponseMessages>
</m:GetItemResponse>'''),
      );

      final response = await MeetingResponse.BindWithItemId(
        service,
        ItemId.withUniqueId('AAMkResp1'),
      );
      expect(response.ResponseType, MeetingResponseType.Tentative);
      expect(response.Start!.toUtc(), DateTime.utc(2026, 12, 7, 15));
      expect(response.End!.toUtc(), DateTime.utc(2026, 12, 7, 16, 30));
      expect(response.ProposedStart!.toUtc(), DateTime.utc(2026, 12, 8, 9));
      expect(response.ProposedEnd!.toUtc(), DateTime.utc(2026, 12, 8, 10, 30));
      expect(response.Location, 'Room 42');
    });

    test('MeetingCancellation reads Start, End and Location', () async {
      final service = server.service();
      server.responses.add(
        soapEnvelope('''
<m:GetItemResponse>
  <m:ResponseMessages>
    <m:GetItemResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Items>
        <t:MeetingCancellation>
          <t:ItemId Id="AAMkCancel1" ChangeKey="CwAAABYAAAAcanc"/>
          <t:Subject>Canceled: Weekly sync</t:Subject>
          <t:Start>2026-12-07T15:00:00Z</t:Start>
          <t:End>2026-12-07T16:00:00Z</t:End>
          <t:Location>Room 7</t:Location>
          <t:CalendarItemType>Single</t:CalendarItemType>
        </t:MeetingCancellation>
      </m:Items>
    </m:GetItemResponseMessage>
  </m:ResponseMessages>
</m:GetItemResponse>'''),
      );

      final cancellation = await MeetingCancellation.BindWithItemId(
        service,
        ItemId.withUniqueId('AAMkCancel1'),
      );
      expect(cancellation.Start!.toUtc(), DateTime.utc(2026, 12, 7, 15));
      expect(cancellation.End!.toUtc(), DateTime.utc(2026, 12, 7, 16));
      expect(cancellation.Location, 'Room 7');

      server.responses.add(_createItemResponse());
      await cancellation.RemoveMeetingFromCalendar();
      final createItem = _single(server.lastRequest, 'CreateItem');
      expect(createItem.getAttribute('MessageDisposition'), isNull);
      expect(
        _single(
          _single(createItem, 'RemoveItem'),
          'ReferenceItemId',
        ).getAttribute('Id'),
        'AAMkCancel1',
      );
    });
  });
}
