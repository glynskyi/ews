import 'package:ews/ComplexProperties/Availability/OofSettings.dart';
import 'package:ews/Core/Requests/GetUserAvailabilityRequest.dart';
import 'package:ews/Core/Requests/GetUserOofSettingsRequest.dart';
import 'package:ews/Core/Requests/SetUserOofSettingsRequest.dart';
import 'package:ews/Enumerations/AvailabilityData.dart';
import 'package:ews/Enumerations/ConflictType.dart';
import 'package:ews/Enumerations/DayOfTheWeek.dart';
import 'package:ews/Enumerations/ExchangeVersion.dart';
import 'package:ews/Enumerations/FreeBusyViewType.dart';
import 'package:ews/Enumerations/LegacyFreeBusyStatus.dart';
import 'package:ews/Enumerations/MeetingAttendeeType.dart';
import 'package:ews/Enumerations/OofExternalAudience.dart';
import 'package:ews/Enumerations/OofState.dart';
import 'package:ews/Enumerations/ServiceError.dart';
import 'package:ews/Enumerations/ServiceResult.dart';
import 'package:ews/Enumerations/SuggestionQuality.dart';
import 'package:ews/Exceptions/ArgumentException.dart';
import 'package:ews/Exceptions/ArgumentNullException.dart';
import 'package:ews/Exceptions/ServiceResponseException.dart';
import 'package:ews/misc/Availability/AttendeeInfo.dart';
import 'package:ews/misc/Availability/AvailabilityOptions.dart';
import 'package:ews/misc/Availability/LegacyAvailabilityTimeZone.dart';
import 'package:ews/misc/Availability/OofReply.dart';
import 'package:ews/misc/Availability/TimeWindow.dart';
import 'package:test/test.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:xml/xml.dart' as xml;

import '_fake_ews_server.dart';

final getUserOofSettingsResponse = soapEnvelope('''
<m:GetUserOofSettingsResponse>
  <m:ResponseMessage ResponseClass="Success">
    <m:ResponseCode>NoError</m:ResponseCode>
  </m:ResponseMessage>
  <t:OofSettings>
    <t:OofState>Scheduled</t:OofState>
    <t:ExternalAudience>Known</t:ExternalAudience>
    <t:Duration>
      <t:StartTime>2026-12-20T08:00:00Z</t:StartTime>
      <t:EndTime>2027-01-04T08:00:00Z</t:EndTime>
    </t:Duration>
    <t:InternalReply xml:lang="en-US">
      <t:Message>I am on vacation.</t:Message>
    </t:InternalReply>
    <t:ExternalReply xml:lang="de-DE">
      <t:Message/>
    </t:ExternalReply>
  </t:OofSettings>
  <m:AllowExternalOof>All</m:AllowExternalOof>
</m:GetUserOofSettingsResponse>''');

final getUserOofSettingsErrorResponse = soapEnvelope('''
<m:GetUserOofSettingsResponse>
  <m:ResponseMessage ResponseClass="Error">
    <m:MessageText>The SMTP address has no mailbox associated with it.</m:MessageText>
    <m:ResponseCode>ErrorMailRecipientNotFound</m:ResponseCode>
    <m:DescriptiveLinkKey>0</m:DescriptiveLinkKey>
  </m:ResponseMessage>
</m:GetUserOofSettingsResponse>''');

final setUserOofSettingsResponse = soapEnvelope('''
<m:SetUserOofSettingsResponse>
  <m:ResponseMessage ResponseClass="Success">
    <m:ResponseCode>NoError</m:ResponseCode>
  </m:ResponseMessage>
</m:SetUserOofSettingsResponse>''');

final getUserAvailabilityResponse = soapEnvelope('''
<m:GetUserAvailabilityResponse>
  <m:FreeBusyResponseArray>
    <m:FreeBusyResponse>
      <m:ResponseMessage ResponseClass="Success">
        <m:ResponseCode>NoError</m:ResponseCode>
      </m:ResponseMessage>
      <m:FreeBusyView>
        <t:FreeBusyViewType>DetailedMerged</t:FreeBusyViewType>
        <t:MergedFreeBusy>0022130045</t:MergedFreeBusy>
        <t:CalendarEventArray>
          <t:CalendarEvent>
            <t:StartTime>2026-12-07T10:00:00</t:StartTime>
            <t:EndTime>2026-12-07T11:00:00</t:EndTime>
            <t:BusyType>Busy</t:BusyType>
            <t:CalendarEventDetails>
              <t:ID>00000000ABCDEF</t:ID>
              <t:Subject>Planning</t:Subject>
              <t:Location>Room 1</t:Location>
              <t:IsMeeting>true</t:IsMeeting>
              <t:IsRecurring>false</t:IsRecurring>
              <t:IsException>false</t:IsException>
              <t:IsReminderSet>true</t:IsReminderSet>
              <t:IsPrivate>false</t:IsPrivate>
            </t:CalendarEventDetails>
          </t:CalendarEvent>
          <t:CalendarEvent>
            <t:StartTime>2026-12-07T13:00:00</t:StartTime>
            <t:EndTime>2026-12-07T13:30:00</t:EndTime>
            <t:BusyType>Tentative</t:BusyType>
          </t:CalendarEvent>
          <t:CalendarEvent>
            <t:StartTime>2026-12-08T00:00:00</t:StartTime>
            <t:EndTime>2026-12-09T00:00:00</t:EndTime>
            <t:BusyType>OOF</t:BusyType>
          </t:CalendarEvent>
        </t:CalendarEventArray>
        <t:WorkingHours>
          <t:TimeZone>
            <t:Bias>480</t:Bias>
            <t:StandardTime>
              <t:Bias>0</t:Bias>
              <t:Time>02:00:00</t:Time>
              <t:DayOrder>1</t:DayOrder>
              <t:Month>11</t:Month>
              <t:DayOfWeek>Sunday</t:DayOfWeek>
            </t:StandardTime>
            <t:DaylightTime>
              <t:Bias>-60</t:Bias>
              <t:Time>02:00:00</t:Time>
              <t:DayOrder>2</t:DayOrder>
              <t:Month>3</t:Month>
              <t:DayOfWeek>Sunday</t:DayOfWeek>
            </t:DaylightTime>
          </t:TimeZone>
          <t:WorkingPeriodArray>
            <t:WorkingPeriod>
              <t:DayOfWeek>Monday Tuesday Wednesday Thursday</t:DayOfWeek>
              <t:StartTimeInMinutes>480</t:StartTimeInMinutes>
              <t:EndTimeInMinutes>1020</t:EndTimeInMinutes>
            </t:WorkingPeriod>
            <t:WorkingPeriod>
              <t:DayOfWeek>Friday</t:DayOfWeek>
              <t:StartTimeInMinutes>480</t:StartTimeInMinutes>
              <t:EndTimeInMinutes>720</t:EndTimeInMinutes>
            </t:WorkingPeriod>
          </t:WorkingPeriodArray>
        </t:WorkingHours>
      </m:FreeBusyView>
    </m:FreeBusyResponse>
    <m:FreeBusyResponse>
      <m:ResponseMessage ResponseClass="Error">
        <m:MessageText>No mailbox with such guid.</m:MessageText>
        <m:ResponseCode>ErrorMailRecipientNotFound</m:ResponseCode>
        <m:DescriptiveLinkKey>0</m:DescriptiveLinkKey>
        <m:MessageXml>
          <t:Value Name="ErrorCode">5009</t:Value>
        </m:MessageXml>
      </m:ResponseMessage>
      <m:FreeBusyView>
        <t:FreeBusyViewType>None</t:FreeBusyViewType>
      </m:FreeBusyView>
    </m:FreeBusyResponse>
  </m:FreeBusyResponseArray>
  <m:SuggestionsResponse>
    <m:ResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
    </m:ResponseMessage>
    <m:SuggestionDayResultArray>
      <t:SuggestionDayResult>
        <t:Date>2026-12-07T00:00:00</t:Date>
        <t:DayQuality>Good</t:DayQuality>
        <t:SuggestionArray>
          <t:Suggestion>
            <t:MeetingTime>2026-12-07T08:00:00</t:MeetingTime>
            <t:IsWorkTime>true</t:IsWorkTime>
            <t:SuggestionQuality>Excellent</t:SuggestionQuality>
            <t:AttendeeConflictDataArray>
              <t:IndividualAttendeeConflictData>
                <t:BusyType>Free</t:BusyType>
              </t:IndividualAttendeeConflictData>
              <t:UnknownAttendeeConflictData/>
              <t:IndividualAttendeeConflictData>
                <t:BusyType>NoData</t:BusyType>
              </t:IndividualAttendeeConflictData>
              <t:GroupAttendeeConflictData>
                <t:NumberOfMembers>10</t:NumberOfMembers>
                <t:NumberOfMembersAvailable>7</t:NumberOfMembersAvailable>
                <t:NumberOfMembersWithConflict>2</t:NumberOfMembersWithConflict>
                <t:NumberOfMembersWithNoData>1</t:NumberOfMembersWithNoData>
              </t:GroupAttendeeConflictData>
              <t:TooBigGroupAttendeeConflictData/>
            </t:AttendeeConflictDataArray>
          </t:Suggestion>
          <t:Suggestion>
            <t:MeetingTime>2026-12-07T09:30:00</t:MeetingTime>
            <t:IsWorkTime>false</t:IsWorkTime>
            <t:SuggestionQuality>Poor</t:SuggestionQuality>
            <t:AttendeeConflictDataArray/>
          </t:Suggestion>
        </t:SuggestionArray>
      </t:SuggestionDayResult>
      <t:SuggestionDayResult>
        <t:Date>2026-12-08T00:00:00</t:Date>
        <t:DayQuality>Poor</t:DayQuality>
        <t:SuggestionArray/>
      </t:SuggestionDayResult>
    </m:SuggestionDayResultArray>
  </m:SuggestionsResponse>
</m:GetUserAvailabilityResponse>''');

final getUserAvailabilityFreeBusyOnlyResponse = soapEnvelope('''
<m:GetUserAvailabilityResponse>
  <m:FreeBusyResponseArray>
    <m:FreeBusyResponse>
      <m:ResponseMessage ResponseClass="Success">
        <m:ResponseCode>NoError</m:ResponseCode>
      </m:ResponseMessage>
      <m:FreeBusyView>
        <t:FreeBusyViewType>FreeBusy</t:FreeBusyViewType>
        <t:CalendarEventArray/>
        <t:WorkingHours>
          <t:TimeZone>
            <t:Bias>0</t:Bias>
            <t:StandardTime>
              <t:Bias>0</t:Bias>
              <t:Time>00:00:00</t:Time>
              <t:DayOrder>0</t:DayOrder>
              <t:Month>0</t:Month>
              <t:DayOfWeek>Sunday</t:DayOfWeek>
            </t:StandardTime>
            <t:DaylightTime>
              <t:Bias>0</t:Bias>
              <t:Time>00:00:00</t:Time>
              <t:DayOrder>0</t:DayOrder>
              <t:Month>0</t:Month>
              <t:DayOfWeek>Sunday</t:DayOfWeek>
            </t:DaylightTime>
          </t:TimeZone>
          <t:WorkingPeriodArray>
            <t:WorkingPeriod>
              <t:DayOfWeek>Monday Tuesday Wednesday Thursday Friday</t:DayOfWeek>
              <t:StartTimeInMinutes>540</t:StartTimeInMinutes>
              <t:EndTimeInMinutes>1080</t:EndTimeInMinutes>
            </t:WorkingPeriod>
          </t:WorkingPeriodArray>
        </t:WorkingHours>
      </m:FreeBusyView>
    </m:FreeBusyResponse>
    <m:FreeBusyResponse>
      <m:ResponseMessage ResponseClass="Success">
        <m:ResponseCode>NoError</m:ResponseCode>
      </m:ResponseMessage>
      <m:FreeBusyView>
        <t:FreeBusyViewType>FreeBusy</t:FreeBusyViewType>
        <t:CalendarEventArray xmlns="http://schemas.microsoft.com/exchange/services/2006/types" />
      </m:FreeBusyView>
    </m:FreeBusyResponse>
  </m:FreeBusyResponseArray>
</m:GetUserAvailabilityResponse>''');

final getUserAvailabilitySuggestionsErrorResponse = soapEnvelope('''
<m:GetUserAvailabilityResponse>
  <m:SuggestionsResponse>
    <m:ResponseMessage ResponseClass="Error">
      <m:MessageText>Unable to generate free/busy data.</m:MessageText>
      <m:ResponseCode>ErrorFreeBusyGenerationFailed</m:ResponseCode>
      <m:DescriptiveLinkKey>0</m:DescriptiveLinkKey>
    </m:ResponseMessage>
  </m:SuggestionsResponse>
</m:GetUserAvailabilityResponse>''');

xml.XmlElement single(xml.XmlNode node, String localName) =>
    elements(node, localName).single;

String text(xml.XmlNode node, String localName) =>
    single(node, localName).innerText;

void main() {
  late FakeEwsServer server;

  setUp(() async => server = await FakeEwsServer.start());
  tearDown(() => server.close());

  group('GetUserOofSettings', () {
    test('writes the mailbox and parses the OOF settings', () async {
      server.nextResponse = getUserOofSettingsResponse;
      final request = GetUserOofSettingsRequest(server.service())
        ..SmtpAddress = 'alice@contoso.com';

      final response = await request.Execute();

      final body = single(server.lastRequest, 'Body');
      final requestElement = single(body, 'GetUserOofSettingsRequest');
      expect(requestElement.namespaceUri, ewsMessagesNs);
      final mailbox = single(requestElement, 'Mailbox');
      expect(mailbox.namespaceUri, ewsTypesNs);
      final address = single(mailbox, 'Address');
      expect(address.namespaceUri, ewsTypesNs);
      expect(address.innerText, 'alice@contoso.com');

      expect(response.Result, ServiceResult.Success);
      expect(response.ErrorCode, ServiceError.NoError);
      final settings = response.OofSettings!;
      expect(settings.State, OofState.Scheduled);
      expect(settings.ExternalAudience, OofExternalAudience.Known);
      expect(settings.AllowExternalOof, OofExternalAudience.All);
      expect(settings.Duration!.StartTime, DateTime.utc(2026, 12, 20, 8));
      expect(settings.Duration!.EndTime, DateTime.utc(2027, 1, 4, 8));
      expect(settings.InternalReply!.Message, 'I am on vacation.');
      expect(settings.InternalReply!.Culture, 'en-US');
      expect(settings.ExternalReply!.Message, isNull);
      expect(settings.ExternalReply!.Culture, 'de-DE');
    });

    test('throws on an error response', () async {
      server.nextResponse = getUserOofSettingsErrorResponse;
      final request = GetUserOofSettingsRequest(server.service())
        ..SmtpAddress = 'nobody@contoso.com';

      await expectLater(
        request.Execute(),
        throwsA(
          isA<ServiceResponseException>().having(
            (e) => e.Response.ErrorCode,
            'ErrorCode',
            ServiceError.ErrorMailRecipientNotFound,
          ),
        ),
      );
    });

    test('requires an SMTP address', () async {
      final request = GetUserOofSettingsRequest(server.service());

      await expectLater(
        request.Execute(),
        throwsA(isA<ArgumentNullException>()),
      );
      expect(server.requests, isEmpty);
    });
  });

  group('SetUserOofSettings', () {
    test('writes scheduled OOF settings', () async {
      server.nextResponse = setUserOofSettingsResponse;
      final settings = OofSettings()
        ..State = OofState.Scheduled
        ..ExternalAudience = OofExternalAudience.All
        ..Duration = TimeWindow(
          DateTime.utc(2026, 12, 20, 8),
          DateTime.utc(2027, 1, 4, 8),
        )
        ..InternalReply = (OofReply.withMessage('Back in January.')
          ..Culture = 'en-US');
      final request = SetUserOofSettingsRequest(server.service())
        ..SmtpAddress = 'alice@contoso.com'
        ..OofSettings = settings;

      final response = await request.Execute();
      expect(response.Result, ServiceResult.Success);
      expect(response.ErrorCode, ServiceError.NoError);

      final requestElement = single(
        server.lastRequest,
        'SetUserOofSettingsRequest',
      );
      expect(requestElement.namespaceUri, ewsMessagesNs);
      final children = requestElement.childElements.toList();
      expect(children.map((e) => e.localName), ['Mailbox', 'UserOofSettings']);
      expect(text(children[0], 'Address'), 'alice@contoso.com');

      final userOofSettings = children[1];
      expect(userOofSettings.namespaceUri, ewsTypesNs);
      expect(userOofSettings.childElements.map((e) => e.localName), [
        'OofState',
        'ExternalAudience',
        'Duration',
        'InternalReply',
        'ExternalReply',
      ]);
      expect(text(userOofSettings, 'OofState'), 'Scheduled');
      expect(text(userOofSettings, 'ExternalAudience'), 'All');
      final duration = single(userOofSettings, 'Duration');
      expect(text(duration, 'StartTime'), '2026-12-20T08:00:00.000Z');
      expect(text(duration, 'EndTime'), '2027-01-04T08:00:00.000Z');

      final internalReply = single(userOofSettings, 'InternalReply');
      expect(
        internalReply.getAttribute(
          'lang',
          namespaceUri: 'http://www.w3.org/XML/1998/namespace',
        ),
        'en-US',
      );
      expect(text(internalReply, 'Message'), 'Back in January.');
      // A missing reply is emitted as an empty element.
      final externalReply = single(userOofSettings, 'ExternalReply');
      expect(externalReply.children, isEmpty);
    });

    test('omits the duration unless the state is Scheduled', () async {
      server.nextResponse = setUserOofSettingsResponse;
      final settings = OofSettings()
        ..State = OofState.Enabled
        ..ExternalAudience = OofExternalAudience.None
        ..Duration = TimeWindow(
          DateTime.utc(2026, 12, 20),
          DateTime.utc(2026, 12, 21),
        );
      final request = SetUserOofSettingsRequest(server.service())
        ..SmtpAddress = 'alice@contoso.com'
        ..OofSettings = settings;

      await request.Execute();

      final userOofSettings = single(server.lastRequest, 'UserOofSettings');
      expect(text(userOofSettings, 'OofState'), 'Enabled');
      expect(text(userOofSettings, 'ExternalAudience'), 'None');
      expect(elements(userOofSettings, 'Duration'), isEmpty);
    });

    test('validates that a scheduled state has a duration', () async {
      final request = SetUserOofSettingsRequest(server.service())
        ..SmtpAddress = 'alice@contoso.com'
        ..OofSettings = (OofSettings()..State = OofState.Scheduled);

      await expectLater(request.Execute(), throwsA(isA<ArgumentException>()));
      expect(server.requests, isEmpty);
    });
  });

  group('GetUserAvailability', () {
    test('writes free/busy and suggestion options and parses both', () async {
      server.nextResponse = getUserAvailabilityResponse;
      final request = GetUserAvailabilityRequest(server.service())
        ..Attendees = [
          AttendeeInfo.withSmtpAddress('alice@contoso.com'),
          AttendeeInfo.withSmtpAddress(
            'room@contoso.com',
            MeetingAttendeeType.Room,
            true,
          ),
        ]
        ..TimeWindow = TimeWindow(DateTime(2026, 12, 7), DateTime(2026, 12, 9))
        ..RequestedData = AvailabilityData.FreeBusyAndSuggestions
        ..Options = (AvailabilityOptions()
          ..RequestedFreeBusyView = FreeBusyViewType.DetailedMerged
          ..MergedFreeBusyInterval = 60
          ..MeetingDuration = 30
          ..MaximumNonWorkHoursSuggestionsPerDay = 2
          ..MinimumSuggestionQuality = SuggestionQuality.Good
          ..GlobalObjectId = 'goid-1');

      final results = await request.Execute();

      // Request XML.
      final requestElement = single(
        server.lastRequest,
        'GetUserAvailabilityRequest',
      );
      expect(requestElement.namespaceUri, ewsMessagesNs);
      expect(requestElement.childElements.map((e) => e.localName), [
        'MailboxDataArray',
        'FreeBusyViewOptions',
        'SuggestionsViewOptions',
      ]);
      // Against Exchange 2010+ the time zone goes in the SOAP header instead.
      expect(elements(requestElement, 'TimeZone'), isEmpty);

      final mailboxDataArray = single(requestElement, 'MailboxDataArray');
      expect(mailboxDataArray.namespaceUri, ewsMessagesNs);
      final mailboxData = elements(mailboxDataArray, 'MailboxData').toList();
      expect(mailboxData, hasLength(2));
      expect(mailboxData[0].namespaceUri, ewsTypesNs);
      expect(
        text(single(mailboxData[0], 'Email'), 'Address'),
        'alice@contoso.com',
      );
      expect(text(mailboxData[0], 'AttendeeType'), 'Required');
      expect(text(mailboxData[0], 'ExcludeConflicts'), 'false');
      expect(text(mailboxData[1], 'Address'), 'room@contoso.com');
      expect(text(mailboxData[1], 'AttendeeType'), 'Room');
      expect(text(mailboxData[1], 'ExcludeConflicts'), 'true');

      final freeBusyOptions = single(requestElement, 'FreeBusyViewOptions');
      expect(freeBusyOptions.namespaceUri, ewsTypesNs);
      expect(freeBusyOptions.childElements.map((e) => e.localName), [
        'TimeWindow',
        'MergedFreeBusyIntervalInMinutes',
        'RequestedView',
      ]);
      final timeWindow = single(freeBusyOptions, 'TimeWindow');
      expect(text(timeWindow, 'StartTime'), '2026-12-07T00:00:00');
      expect(text(timeWindow, 'EndTime'), '2026-12-09T00:00:00');
      expect(text(freeBusyOptions, 'MergedFreeBusyIntervalInMinutes'), '60');
      expect(text(freeBusyOptions, 'RequestedView'), 'DetailedMerged');

      final suggestionsOptions = single(
        requestElement,
        'SuggestionsViewOptions',
      );
      expect(suggestionsOptions.namespaceUri, ewsTypesNs);
      expect(suggestionsOptions.childElements.map((e) => e.localName), [
        'GoodThreshold',
        'MaximumResultsByDay',
        'MaximumNonWorkHourResultsByDay',
        'MeetingDurationInMinutes',
        'MinimumSuggestionQuality',
        'DetailedSuggestionsWindow',
        'GlobalObjectId',
      ]);
      expect(text(suggestionsOptions, 'GoodThreshold'), '25');
      expect(text(suggestionsOptions, 'MaximumResultsByDay'), '10');
      expect(text(suggestionsOptions, 'MaximumNonWorkHourResultsByDay'), '2');
      expect(text(suggestionsOptions, 'MeetingDurationInMinutes'), '30');
      expect(text(suggestionsOptions, 'MinimumSuggestionQuality'), 'Good');
      final detailedWindow = single(
        suggestionsOptions,
        'DetailedSuggestionsWindow',
      );
      expect(text(detailedWindow, 'StartTime'), '2026-12-07T00:00:00');
      expect(text(detailedWindow, 'EndTime'), '2026-12-09T00:00:00');
      expect(text(suggestionsOptions, 'GlobalObjectId'), 'goid-1');

      // Free/busy results.
      final attendees = results.AttendeesAvailability!;
      expect(attendees.Count, 2);

      final alice = attendees[0];
      expect(alice.Result, ServiceResult.Success);
      expect(alice.ViewType, FreeBusyViewType.DetailedMerged);
      expect(alice.MergedFreeBusyStatus, [
        LegacyFreeBusyStatus.Free,
        LegacyFreeBusyStatus.Free,
        LegacyFreeBusyStatus.Busy,
        LegacyFreeBusyStatus.Busy,
        LegacyFreeBusyStatus.Tentative,
        LegacyFreeBusyStatus.OOF,
        LegacyFreeBusyStatus.Free,
        LegacyFreeBusyStatus.Free,
        LegacyFreeBusyStatus.WorkingElsewhere,
        LegacyFreeBusyStatus.NoData,
      ]);
      expect(alice.CalendarEvents, hasLength(3));
      final planning = alice.CalendarEvents[0];
      expect(planning.StartTime, DateTime(2026, 12, 7, 10));
      expect(planning.EndTime, DateTime(2026, 12, 7, 11));
      expect(planning.FreeBusyStatus, LegacyFreeBusyStatus.Busy);
      final details = planning.Details!;
      expect(details.StoreId, '00000000ABCDEF');
      expect(details.Subject, 'Planning');
      expect(details.Location, 'Room 1');
      expect(details.IsMeeting, isTrue);
      expect(details.IsRecurring, isFalse);
      expect(details.IsException, isFalse);
      expect(details.IsReminderSet, isTrue);
      expect(details.IsPrivate, isFalse);
      final tentative = alice.CalendarEvents[1];
      expect(tentative.FreeBusyStatus, LegacyFreeBusyStatus.Tentative);
      expect(tentative.Details, isNull);
      final oof = alice.CalendarEvents[2];
      expect(oof.StartTime, DateTime(2026, 12, 8));
      expect(oof.FreeBusyStatus, LegacyFreeBusyStatus.OOF);

      final workingHours = alice.WorkingHours!;
      expect(
        workingHours.StartTime.time,
        const Duration(hours: 8).inMilliseconds,
      );
      expect(
        workingHours.EndTime.time,
        const Duration(hours: 17).inMilliseconds,
      );
      expect(workingHours.DaysOfTheWeek, [
        DayOfTheWeek.Monday,
        DayOfTheWeek.Tuesday,
        DayOfTheWeek.Wednesday,
        DayOfTheWeek.Thursday,
        DayOfTheWeek.Friday,
      ]);
      final pacific = workingHours.TimeZone!;
      int offsetAt(DateTime utc) =>
          pacific.timeZone(utc.millisecondsSinceEpoch).offset.inHours;
      expect(offsetAt(DateTime.utc(2026, 1, 15)), -8);
      expect(offsetAt(DateTime.utc(2026, 7, 15)), -7);
      // 2026-03-08 02:00 PST and 2026-11-01 02:00 PDT.
      expect(offsetAt(DateTime.utc(2026, 3, 8, 9, 59)), -8);
      expect(offsetAt(DateTime.utc(2026, 3, 8, 10)), -7);
      expect(offsetAt(DateTime.utc(2026, 11, 1, 8, 59)), -7);
      expect(offsetAt(DateTime.utc(2026, 11, 1, 9)), -8);

      final room = attendees[1];
      expect(room.Result, ServiceResult.Error);
      expect(room.ErrorCode, ServiceError.ErrorMailRecipientNotFound);
      expect(room.ErrorMessage, 'No mailbox with such guid.');
      expect(room.CalendarEvents, isEmpty);
      expect(room.WorkingHours, isNull);

      // Suggestions.
      final suggestions = results.Suggestions!;
      expect(suggestions, hasLength(2));
      final monday = suggestions[0];
      expect(monday.Date, DateTime(2026, 12, 7));
      expect(monday.Quality, SuggestionQuality.Good);
      expect(monday.TimeSuggestions, hasLength(2));

      final first = monday.TimeSuggestions[0];
      expect(first.MeetingTime, DateTime(2026, 12, 7, 8));
      expect(first.IsWorkTime, isTrue);
      expect(first.Quality, SuggestionQuality.Excellent);
      expect(first.Conflicts.map((c) => c.ConflictType), [
        ConflictType.IndividualAttendeeConflict,
        ConflictType.UnknownAttendeeConflict,
        ConflictType.IndividualAttendeeConflict,
        ConflictType.GroupConflict,
        ConflictType.GroupTooBigConflict,
      ]);
      expect(first.Conflicts[0].FreeBusyStatus, LegacyFreeBusyStatus.Free);
      expect(first.Conflicts[2].FreeBusyStatus, LegacyFreeBusyStatus.NoData);
      final group = first.Conflicts[3];
      expect(group.NumberOfMembers, 10);
      expect(group.NumberOfMembersAvailable, 7);
      expect(group.NumberOfMembersWithConflict, 2);
      expect(group.NumberOfMembersWithNoData, 1);

      final second = monday.TimeSuggestions[1];
      expect(second.MeetingTime, DateTime(2026, 12, 7, 9, 30));
      expect(second.IsWorkTime, isFalse);
      expect(second.Quality, SuggestionQuality.Poor);
      expect(second.Conflicts, isEmpty);

      expect(suggestions[1].Date, DateTime(2026, 12, 8));
      expect(suggestions[1].Quality, SuggestionQuality.Poor);
      expect(suggestions[1].TimeSuggestions, isEmpty);
    });

    test('free/busy only against Exchange 2007 SP1 writes the legacy time '
        'zone', () async {
      server.nextResponse = getUserAvailabilityFreeBusyOnlyResponse;
      final request =
          GetUserAvailabilityRequest(
              server.service(ExchangeVersion.Exchange2007_SP1),
            )
            ..Attendees = [
              AttendeeInfo.withSmtpAddress('alice@contoso.com'),
              AttendeeInfo.withSmtpAddress('bob@contoso.com'),
            ]
            ..TimeWindow = TimeWindow(
              DateTime(2026, 12, 7),
              DateTime(2026, 12, 8),
            )
            ..RequestedData = AvailabilityData.FreeBusy
            ..Options = (AvailabilityOptions()
              ..RequestedFreeBusyView = FreeBusyViewType.FreeBusy);

      final results = await request.Execute();

      final requestElement = single(
        server.lastRequest,
        'GetUserAvailabilityRequest',
      );
      expect(requestElement.childElements.map((e) => e.localName), [
        'TimeZone',
        'MailboxDataArray',
        'FreeBusyViewOptions',
      ]);
      final timeZone = requestElement.childElements.first;
      expect(timeZone.namespaceUri, ewsTypesNs);
      expect(timeZone.childElements.map((e) => e.localName), [
        'Bias',
        'StandardTime',
        'DaylightTime',
      ]);
      final year = DateTime.now().year;
      final januaryOffset = DateTime(year, 1, 1).timeZoneOffset;
      final julyOffset = DateTime(year, 7, 1).timeZoneOffset;
      final standardOffset = januaryOffset < julyOffset
          ? januaryOffset
          : julyOffset;
      expect(
        int.parse(timeZone.childElements.first.innerText),
        -standardOffset.inMinutes,
      );
      final standardTime = single(timeZone, 'StandardTime');
      expect(standardTime.childElements.map((e) => e.localName), [
        'Bias',
        'Time',
        'DayOrder',
        'Month',
        'DayOfWeek',
      ]);
      final daylightTime = single(timeZone, 'DaylightTime');
      expect(daylightTime.childElements.map((e) => e.localName), [
        'Bias',
        'Time',
        'DayOrder',
        'Month',
        'DayOfWeek',
      ]);
      expect(text(standardTime, 'Bias'), '0');
      expect(
        int.parse(text(daylightTime, 'Bias')),
        -(januaryOffset - julyOffset).abs().inMinutes,
      );

      expect(results.Suggestions, isNull);
      expect(results.AttendeesAvailability!.Count, 2);
      final bob = results.AttendeesAvailability![1];
      expect(bob.Result, ServiceResult.Success);
      expect(bob.ViewType, FreeBusyViewType.FreeBusy);
      expect(bob.CalendarEvents, isEmpty);
      expect(bob.WorkingHours, isNull);
      final alice = results.AttendeesAvailability![0];
      expect(alice.ViewType, FreeBusyViewType.FreeBusy);
      expect(alice.CalendarEvents, isEmpty);
      expect(alice.MergedFreeBusyStatus, isEmpty);
      final workingHours = alice.WorkingHours!;
      expect(
        workingHours.StartTime.time,
        const Duration(hours: 9).inMilliseconds,
      );
      expect(workingHours.DaysOfTheWeek, hasLength(5));
      expect(
        workingHours.TimeZone!
            .timeZone(DateTime.utc(2026, 7, 1).millisecondsSinceEpoch)
            .offset,
        Duration.zero,
      );
    });

    test('suggestions only writes the suggestion window and current meeting '
        'time and surfaces a suggestions error', () async {
      server.nextResponse = getUserAvailabilitySuggestionsErrorResponse;
      final request = GetUserAvailabilityRequest(server.service())
        ..Attendees = [AttendeeInfo.withSmtpAddress('alice@contoso.com')]
        ..TimeWindow = TimeWindow(DateTime(2026, 12, 7), DateTime(2026, 12, 14))
        ..RequestedData = AvailabilityData.Suggestions
        ..Options = (AvailabilityOptions()
          ..DetailedSuggestionsWindow = TimeWindow(
            DateTime(2026, 12, 10),
            DateTime(2026, 12, 11),
          )
          ..CurrentMeetingTime = DateTime.utc(2026, 12, 10, 15));

      final results = await request.Execute();

      final requestElement = single(
        server.lastRequest,
        'GetUserAvailabilityRequest',
      );
      expect(requestElement.childElements.map((e) => e.localName), [
        'MailboxDataArray',
        'SuggestionsViewOptions',
      ]);
      final suggestionsOptions = single(
        requestElement,
        'SuggestionsViewOptions',
      );
      expect(suggestionsOptions.childElements.map((e) => e.localName), [
        'GoodThreshold',
        'MaximumResultsByDay',
        'MaximumNonWorkHourResultsByDay',
        'MeetingDurationInMinutes',
        'MinimumSuggestionQuality',
        'DetailedSuggestionsWindow',
        // A null GlobalObjectId is not written.
        'CurrentMeetingTime',
      ]);
      expect(text(suggestionsOptions, 'MinimumSuggestionQuality'), 'Fair');
      final detailedWindow = single(
        suggestionsOptions,
        'DetailedSuggestionsWindow',
      );
      expect(detailedWindow.namespaceUri, ewsTypesNs);
      expect(text(detailedWindow, 'StartTime'), '2026-12-10T00:00:00');
      expect(text(detailedWindow, 'EndTime'), '2026-12-11T00:00:00');
      expect(
        DateTime.parse(text(suggestionsOptions, 'CurrentMeetingTime')),
        DateTime.utc(2026, 12, 10, 15),
      );

      expect(results.AttendeesAvailability, isNull);
      expect(
        () => results.Suggestions,
        throwsA(
          isA<ServiceResponseException>().having(
            (e) => e.Response.ErrorCode,
            'ErrorCode',
            ServiceError.ErrorFreeBusyGenerationFailed,
          ),
        ),
      );
    });

    test(
      'validates the merged free/busy interval against the window',
      () async {
        final request = GetUserAvailabilityRequest(server.service())
          ..Attendees = [AttendeeInfo.withSmtpAddress('alice@contoso.com')]
          ..TimeWindow = TimeWindow(
            DateTime(2026, 12, 7),
            DateTime(2026, 12, 7, 0, 10),
          )
          ..Options = AvailabilityOptions();

        await expectLater(request.Execute(), throwsA(isA<ArgumentException>()));
        expect(server.requests, isEmpty);
        expect(
          () => AvailabilityOptions().MeetingDuration = 10,
          throwsA(isA<ArgumentException>()),
        );
      },
    );
  });

  group('LegacyAvailabilityTimeZone', () {
    test('derives the current rule from a Location and round-trips', () {
      // A Location mirroring US Pacific time for 2026.
      final pst = tz.TimeZone(
        const Duration(hours: -8),
        isDst: false,
        abbreviation: 'PST',
      );
      final pdt = tz.TimeZone(
        const Duration(hours: -7),
        isDst: true,
        abbreviation: 'PDT',
      );
      final location = tz.Location(
        'Test/Pacific',
        [
          DateTime.utc(2026, 3, 8, 10).millisecondsSinceEpoch,
          DateTime.utc(2026, 11, 1, 9).millisecondsSinceEpoch,
        ],
        [1, 0],
        [pst, pdt],
      );

      final legacy = LegacyAvailabilityTimeZone.withLocation(
        location,
        DateTime.utc(2026, 6, 1),
      );
      expect(legacy.Bias.time, const Duration(hours: 8).inMilliseconds);
      expect(
        legacy.DaylightTime!.Delta.time,
        -const Duration(hours: 1).inMilliseconds,
      );
      expect(legacy.DaylightTime!.Month, 3);
      expect(legacy.DaylightTime!.DayOrder, 2);
      expect(legacy.DaylightTime!.DayOfTheWeek, DayOfTheWeek.Sunday);
      expect(
        legacy.DaylightTime!.TimeOfDay.time,
        const Duration(hours: 2).inMilliseconds,
      );
      expect(legacy.StandardTime!.Month, 11);
      expect(legacy.StandardTime!.DayOrder, 1);
      expect(
        legacy.StandardTime!.TimeOfDay.time,
        const Duration(hours: 2).inMilliseconds,
      );

      final roundTrip = legacy.ToTimeZoneInfo();
      int offsetAt(DateTime utc) =>
          roundTrip.timeZone(utc.millisecondsSinceEpoch).offset.inHours;
      expect(offsetAt(DateTime.utc(2030, 3, 10, 9, 59)), -8);
      expect(offsetAt(DateTime.utc(2030, 3, 10, 10)), -7);
      expect(offsetAt(DateTime.utc(2030, 11, 3, 9)), -8);
    });

    test('handles a southern hemisphere rule', () {
      // A Location mirroring Australia/Sydney: DST from the first Sunday of
      // October (02:00 standard) to the first Sunday of April (03:00 daylight).
      final aest = tz.TimeZone(
        const Duration(hours: 10),
        isDst: false,
        abbreviation: 'AEST',
      );
      final aedt = tz.TimeZone(
        const Duration(hours: 11),
        isDst: true,
        abbreviation: 'AEDT',
      );
      final location = tz.Location(
        'Test/Sydney',
        [
          DateTime.utc(2025, 10, 4, 16).millisecondsSinceEpoch,
          DateTime.utc(2026, 4, 4, 16).millisecondsSinceEpoch,
          DateTime.utc(2026, 10, 3, 16).millisecondsSinceEpoch,
        ],
        [1, 0, 1],
        [aest, aedt],
      );

      final legacy = LegacyAvailabilityTimeZone.withLocation(
        location,
        DateTime.utc(2026, 6, 1),
      );
      expect(legacy.Bias.time, -const Duration(hours: 10).inMilliseconds);
      expect(legacy.DaylightTime!.Month, 10);
      expect(legacy.DaylightTime!.DayOrder, 1);
      expect(legacy.DaylightTime!.DayOfTheWeek, DayOfTheWeek.Sunday);
      expect(
        legacy.DaylightTime!.TimeOfDay.time,
        const Duration(hours: 2).inMilliseconds,
      );
      expect(
        legacy.DaylightTime!.Delta.time,
        -const Duration(hours: 1).inMilliseconds,
      );
      expect(legacy.StandardTime!.Month, 4);
      expect(legacy.StandardTime!.DayOrder, 1);
      expect(
        legacy.StandardTime!.TimeOfDay.time,
        const Duration(hours: 3).inMilliseconds,
      );
      expect(legacy.StandardTime!.Delta.time, 0);

      final roundTrip = legacy.ToTimeZoneInfo();
      int offsetAt(DateTime utc) =>
          roundTrip.timeZone(utc.millisecondsSinceEpoch).offset.inHours;
      // 2030-04-07 03:00 AEDT and 2030-10-06 02:00 AEST.
      expect(offsetAt(DateTime.utc(2030, 1, 15)), 11);
      expect(offsetAt(DateTime.utc(2030, 4, 6, 15, 59)), 11);
      expect(offsetAt(DateTime.utc(2030, 4, 6, 16)), 10);
      expect(offsetAt(DateTime.utc(2030, 10, 5, 15, 59)), 10);
      expect(offsetAt(DateTime.utc(2030, 10, 5, 16)), 11);
    });

    test('a fixed offset time zone has no time changes', () {
      final legacy = LegacyAvailabilityTimeZone.withTimeZone(
        tz.TimeZone(const Duration(hours: 2), isDst: false, abbreviation: 'X'),
      );
      expect(legacy.Bias.time, -const Duration(hours: 2).inMilliseconds);
      expect(legacy.DaylightTime!.Delta.time, 0);
      expect(legacy.DaylightTime!.Month, 10);
      expect(legacy.StandardTime!.Month, 3);
      final location = legacy.ToTimeZoneInfo();
      expect(
        location
            .timeZone(DateTime.utc(2026, 7, 1).millisecondsSinceEpoch)
            .offset,
        const Duration(hours: 2),
      );
    });
  });
}
