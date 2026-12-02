import 'package:ews/ComplexProperties/TimeZones/AbsoluteDateTransition.dart';
import 'package:ews/ComplexProperties/TimeZones/AbsoluteDayOfMonthTransition.dart';
import 'package:ews/ComplexProperties/TimeZones/RelativeDayOfMonthTransition.dart';
import 'package:ews/ComplexProperties/TimeZones/TimeZoneAdjustmentRule.dart';
import 'package:ews/ComplexProperties/TimeZones/TimeZoneTransition.dart';
import 'package:ews/Core/EwsUtilities.dart';
import 'package:ews/Core/Requests/GetServerTimeZonesRequest.dart';
import 'package:ews/Exceptions/ArgumentException.dart';
import 'package:ews/Exceptions/ServiceLocalException.dart';
import 'package:ews/Exceptions/TimeZoneConversionException.dart';
import 'package:ews/PropertyDefinitions/ContainedPropertyDefinition.dart';
import 'package:ews/ews.dart';
import 'package:test/test.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:xml/xml.dart';

import '_fake_ews_server.dart';

/// Pacific Standard Time, as returned by GetServerTimeZones (Exchange 2010+).
const pacificDefinitionBody = '''
  <t:Periods>
    <t:Period Bias="PT8H" Name="Standard" Id="Std" />
    <t:Period Bias="PT7H" Name="Daylight" Id="Dlt/1" />
    <t:Period Bias="PT7H" Name="Daylight" Id="Dlt/2007" />
  </t:Periods>
  <t:TransitionsGroups>
    <t:TransitionsGroup Id="0">
      <t:RecurringDayTransition>
        <t:To Kind="Period">Dlt/1</t:To>
        <t:TimeOffset>PT2H</t:TimeOffset>
        <t:Month>4</t:Month>
        <t:DayOfWeek>Sunday</t:DayOfWeek>
        <t:Occurrence>1</t:Occurrence>
      </t:RecurringDayTransition>
      <t:RecurringDayTransition>
        <t:To Kind="Period">Std</t:To>
        <t:TimeOffset>PT2H</t:TimeOffset>
        <t:Month>10</t:Month>
        <t:DayOfWeek>Sunday</t:DayOfWeek>
        <t:Occurrence>-1</t:Occurrence>
      </t:RecurringDayTransition>
    </t:TransitionsGroup>
    <t:TransitionsGroup Id="1">
      <t:RecurringDayTransition>
        <t:To Kind="Period">Dlt/2007</t:To>
        <t:TimeOffset>PT2H</t:TimeOffset>
        <t:Month>3</t:Month>
        <t:DayOfWeek>Sunday</t:DayOfWeek>
        <t:Occurrence>2</t:Occurrence>
      </t:RecurringDayTransition>
      <t:RecurringDayTransition>
        <t:To Kind="Period">Std</t:To>
        <t:TimeOffset>PT2H</t:TimeOffset>
        <t:Month>11</t:Month>
        <t:DayOfWeek>Sunday</t:DayOfWeek>
        <t:Occurrence>1</t:Occurrence>
      </t:RecurringDayTransition>
    </t:TransitionsGroup>
  </t:TransitionsGroups>
  <t:Transitions>
    <t:Transition>
      <t:To Kind="Group">0</t:To>
    </t:Transition>
    <t:AbsoluteDateTransition>
      <t:To Kind="Group">1</t:To>
      <t:DateTime>2007-01-01T00:00:00</t:DateTime>
    </t:AbsoluteDateTransition>
  </t:Transitions>''';

/// Tokyo Standard Time: no daylight saving time.
const tokyoDefinitionBody = '''
  <t:Periods>
    <t:Period Bias="-PT9H" Name="Standard" Id="Std" />
  </t:Periods>
  <t:TransitionsGroups>
    <t:TransitionsGroup Id="0">
      <t:Transition>
        <t:To Kind="Period">Std</t:To>
      </t:Transition>
    </t:TransitionsGroup>
  </t:TransitionsGroups>
  <t:Transitions>
    <t:Transition>
      <t:To Kind="Group">0</t:To>
    </t:Transition>
  </t:Transitions>''';

String getServerTimeZonesResponse(String definitions) => soapEnvelope('''
<m:GetServerTimeZonesResponse>
  <m:ResponseMessages>
    <m:GetServerTimeZonesResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:TimeZoneDefinitions>$definitions</m:TimeZoneDefinitions>
    </m:GetServerTimeZonesResponseMessage>
  </m:ResponseMessages>
</m:GetServerTimeZonesResponse>''');

String getItemResponse(String itemXml) => soapEnvelope('''
<m:GetItemResponse>
  <m:ResponseMessages>
    <m:GetItemResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Items>$itemXml</m:Items>
    </m:GetItemResponseMessage>
  </m:ResponseMessages>
</m:GetItemResponse>''');

String createItemResponse(String id) => soapEnvelope('''
<m:CreateItemResponse>
  <m:ResponseMessages>
    <m:CreateItemResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Items><t:CalendarItem><t:ItemId Id="$id" ChangeKey="CK"/></t:CalendarItem></m:Items>
    </m:CreateItemResponseMessage>
  </m:ResponseMessages>
</m:CreateItemResponse>''');

Duration offsetAt(tz.Location location, DateTime utc) =>
    location.timeZone(utc.millisecondsSinceEpoch).offset;

/// Compares the UTC offsets of two locations every [step] between two years.
void expectSameOffsets(
  tz.Location expected,
  tz.Location actual,
  int fromYear,
  int toYear, {
  Duration step = const Duration(hours: 6),
}) {
  var instant = DateTime.utc(fromYear);
  final end = DateTime.utc(toYear + 1);
  while (instant.isBefore(end)) {
    final e = offsetAt(expected, instant);
    final a = offsetAt(actual, instant);
    if (e != a) {
      fail(
        'Offsets differ at $instant: expected $e (${expected.name}), got $a',
      );
    }
    instant = instant.add(step);
  }
}

Duration hours(int h) => Duration(hours: h);

void main() {
  late FakeEwsServer server;
  late ExchangeService service;

  setUpAll(tzdata.initializeTimeZones);

  setUp(() async {
    server = await FakeEwsServer.start();
    service = server.service();
  });

  tearDown(() => server.close());

  Future<List<TimeZoneDefinition>> getServerTimeZones(String body) async {
    server.nextResponse = getServerTimeZonesResponse(body);
    final request = GetServerTimeZonesRequest(service)
      ..Ids = ['Pacific Standard Time', 'Tokyo Standard Time'];
    return (await request.Execute())[0].TimeZones;
  }

  group('TimeZoneDefinition parsing', () {
    test('reads periods, transition groups and transitions', () async {
      final definitions = await getServerTimeZones(
        '<t:TimeZoneDefinition Id="Pacific Standard Time" '
        'Name="(UTC-08:00) Pacific Time (US &amp; Canada)">'
        '$pacificDefinitionBody</t:TimeZoneDefinition>',
      );

      final request = elements(server.lastRequest, 'GetServerTimeZones').single;
      expect(request.name.namespaceUri, ewsMessagesNs);
      expect(elements(request, 'Id').map((e) => e.innerText), [
        'Pacific Standard Time',
        'Tokyo Standard Time',
      ]);
      expect(elements(request, 'Id').first.name.namespaceUri, ewsTypesNs);

      expect(definitions, hasLength(1));
      final pacific = definitions.single;
      expect(pacific.Id, 'Pacific Standard Time');
      expect(pacific.Name, '(UTC-08:00) Pacific Time (US & Canada)');

      expect(pacific.Periods.keys, ['Std', 'Dlt/1', 'Dlt/2007']);
      expect(pacific.Periods['Std']!.Bias!.time, hours(8).inMilliseconds);
      expect(pacific.Periods['Std']!.IsStandardPeriod, isTrue);
      expect(pacific.Periods['Dlt/1']!.Bias!.time, hours(7).inMilliseconds);
      expect(pacific.Periods['Dlt/1']!.IsStandardPeriod, isFalse);

      expect(pacific.TransitionGroups.keys, ['0', '1']);
      final group1 = pacific.TransitionGroups['1']!;
      expect(group1.SupportsDaylight, isTrue);
      expect(group1.Transitions, hasLength(2));
      final toDaylight = group1.Transitions[0] as RelativeDayOfMonthTransition;
      expect(toDaylight.TargetPeriod!.Id, 'Dlt/2007');
      expect(toDaylight.Month, 3);
      expect(toDaylight.WeekIndex, 2);
      expect(toDaylight.DayOfTheWeek, DayOfTheWeek.Sunday);
      expect(toDaylight.TimeOffset!.time, hours(2).inMilliseconds);
      final toStandard =
          pacific.TransitionGroups['0']!.Transitions[1]
              as RelativeDayOfMonthTransition;
      expect(toStandard.WeekIndex, -1);
      expect(toStandard.TargetPeriod!.Id, 'Std');
      expect(
        group1.GetDaylightDelta().time,
        const Duration(hours: 1).inMilliseconds,
      );
      expect(
        group1.GetCustomTimeZoneCreationParams().BaseOffsetToUtc!.time,
        hours(-8).inMilliseconds,
      );
      expect(
        group1.GetCustomTimeZoneCreationParams().DaylightDisplayName,
        'Daylight',
      );

      // Validate() accepts the definition.
      pacific.Validate();
    });

    test('generates an Id when the definition has none', () async {
      final definitions = await getServerTimeZones(
        '<t:TimeZoneDefinition Name="Custom">$tokyoDefinitionBody'
        '</t:TimeZoneDefinition>',
      );
      expect(definitions.single.Id, startsWith('NoId_'));
    });

    test('rejects a transition to an unknown period', () async {
      await expectLater(
        getServerTimeZones(
          '<t:TimeZoneDefinition Id="Broken">${tokyoDefinitionBody.replaceFirst('<t:To Kind="Period">Std', '<t:To Kind="Period">Nope')}'
          '</t:TimeZoneDefinition>',
        ),
        throwsA(isA<ServiceLocalException>()),
      );
    });
  });

  group('TimeZoneDefinition to Location (ToTimeZoneInfo)', () {
    late TimeZoneDefinition pacific;

    setUp(() async {
      pacific = (await getServerTimeZones(
        '<t:TimeZoneDefinition Id="Pacific Standard Time" Name="Pacific">'
        '$pacificDefinitionBody</t:TimeZoneDefinition>',
      )).single;
    });

    test('applies each transition group in its own years', () {
      final location = pacific.ToTimeZoneInfo(service);
      expect(location.name, 'Pacific Standard Time');

      // Before 2007: first Sunday in April - last Sunday in October.
      expect(offsetAt(location, DateTime.utc(2006, 3, 20)), hours(-8));
      expect(
        offsetAt(location, DateTime.utc(2006, 4, 2, 9, 59)),
        hours(-8),
      ); // 01:59 PST
      expect(
        offsetAt(location, DateTime.utc(2006, 4, 2, 10)),
        hours(-7),
      ); // 02:00 PST -> 03:00 PDT
      expect(offsetAt(location, DateTime.utc(2006, 10, 29, 8, 59)), hours(-7));
      expect(offsetAt(location, DateTime.utc(2006, 10, 29, 9)), hours(-8));

      // From 2007: second Sunday in March - first Sunday in November.
      expect(offsetAt(location, DateTime.utc(2007, 3, 11, 9, 59)), hours(-8));
      expect(offsetAt(location, DateTime.utc(2007, 3, 11, 10)), hours(-7));
      expect(offsetAt(location, DateTime.utc(2026, 11, 1, 8, 59)), hours(-7));
      expect(offsetAt(location, DateTime.utc(2026, 11, 1, 9)), hours(-8));
      expect(offsetAt(location, DateTime.utc(2150, 7, 1)), hours(-7));

      final zone = location.timeZone(
        DateTime.utc(2026, 7, 1).millisecondsSinceEpoch,
      );
      expect(zone.isDst, isTrue);
      expect(zone.abbreviation, 'Daylight');
    });

    test('matches the IANA America/Los_Angeles rules', () {
      expectSameOffsets(
        tz.getLocation('America/Los_Angeles'),
        pacific.ToTimeZoneInfo(service),
        1990,
        2037,
      );
    });

    test(
      'a time zone without daylight saving time has a fixed offset',
      () async {
        final tokyo = (await getServerTimeZones(
          '<t:TimeZoneDefinition Id="Tokyo Standard Time" Name="Osaka">'
          '$tokyoDefinitionBody</t:TimeZoneDefinition>',
        )).single.ToTimeZoneInfo(service);
        expect(tokyo.name, 'Tokyo Standard Time');
        expect(tokyo.zones, hasLength(1));
        expect(offsetAt(tokyo, DateTime.utc(2026, 1, 1)), hours(9));
        expect(offsetAt(tokyo, DateTime.utc(2026, 7, 1)), hours(9));
      },
    );

    test('rejects an invalid definition', () {
      final definition = TimeZoneDefinition()..Id = 'Empty';
      expect(
        () => definition.ToTimeZoneInfo(service),
        throwsA(isA<ServiceLocalException>()),
      );
    });

    test('a fixed date transition becomes a fixed date rule', () {
      final transition = TimeZoneTransition.CreateTimeZoneTransition(
        pacific,
        pacific.Periods['Std']!,
        const TimeZoneTransitionTime.CreateFixedDateRule(
          Duration(hours: 2),
          3,
          21,
        ),
      );
      expect(transition, isA<AbsoluteDayOfMonthTransition>());
      final rule = transition.CreateTransitionTime();
      expect(rule.IsFixedDateRule, isTrue);
      expect(rule.Day, 21);
      expect(rule.GetOccurrence(2026), DateTime.utc(2026, 3, 21, 2));
    });
  });

  group('Location to TimeZoneDefinition (withLocation)', () {
    test('describes America/New_York with two recurring rules', () {
      final newYork = tz.getLocation('America/New_York');
      final definition = TimeZoneDefinition.withLocation(
        newYork,
        id: 'Eastern Standard Time',
        name: '(UTC-05:00) Eastern Time (US & Canada)',
        startYear: 2000,
      );
      definition.Validate();

      expect(definition.Id, 'Eastern Standard Time');
      expect(definition.TransitionGroups, hasLength(2));
      expect(definition.Periods.keys, [
        'Dlt/1',
        'Std/1',
        'Dlt/2007',
        'Std/2007',
      ]);
      expect(
        definition.Periods['Std/2007']!.Bias!.time,
        hours(5).inMilliseconds,
      );
      expect(
        definition.Periods['Dlt/2007']!.Bias!.time,
        hours(4).inMilliseconds,
      );

      final group = definition.TransitionGroups['1']!;
      final toDaylight = group.Transitions[0] as RelativeDayOfMonthTransition;
      final toStandard = group.Transitions[1] as RelativeDayOfMonthTransition;
      expect(toDaylight.Month, 3);
      expect(toDaylight.WeekIndex, 2);
      expect(toDaylight.DayOfTheWeek, DayOfTheWeek.Sunday);
      expect(toDaylight.TimeOffset!.time, hours(2).inMilliseconds);
      expect(toStandard.Month, 11);
      expect(toStandard.WeekIndex, 1);

      final oldGroup = definition.TransitionGroups['0']!;
      expect(
        (oldGroup.Transitions[0] as RelativeDayOfMonthTransition).Month,
        4,
      );
      expect(
        (oldGroup.Transitions[1] as RelativeDayOfMonthTransition).WeekIndex,
        -1,
      );

      expect(definition.TransitionGroups.length, 2);
      final absolute = definition.Transitions.last as AbsoluteDateTransition;
      expect(absolute.DateTime, DateTime(2007));

      expectSameOffsets(
        newYork,
        definition.ToTimeZoneInfo(service),
        2000,
        2037,
      );
    });

    test('round-trips European, southern hemisphere and irregular zones', () {
      for (final name in [
        'Europe/Berlin',
        'Europe/London',
        'Australia/Sydney',
        'America/Sao_Paulo',
        'Europe/Moscow',
        'Asia/Tehran',
        'America/Santiago',
        'Pacific/Apia',
      ]) {
        final location = tz.getLocation(name);
        final definition = TimeZoneDefinition.withLocation(
          location,
          startYear: 1990,
        );
        definition.Validate();
        expect(definition.Id, name);
        expectSameOffsets(
          location,
          definition.ToTimeZoneInfo(service),
          1990,
          2037,
        );
      }
    });

    test('Europe/Berlin uses last Sunday rules', () {
      final definition = TimeZoneDefinition.withLocation(
        tz.getLocation('Europe/Berlin'),
        startYear: 1996,
      );
      expect(definition.TransitionGroups, hasLength(1));
      expect(definition.Transitions.single.runtimeType, TimeZoneTransition);
      final group = definition.TransitionGroups['0']!;
      final toDaylight = group.Transitions[0] as RelativeDayOfMonthTransition;
      final toStandard = group.Transitions[1] as RelativeDayOfMonthTransition;
      expect(toDaylight.Month, 3);
      expect(toDaylight.WeekIndex, -1);
      expect(toDaylight.TimeOffset!.time, hours(2).inMilliseconds);
      expect(toStandard.Month, 10);
      expect(toStandard.WeekIndex, -1);
      // 03:00 CEST, the wall-clock time in the period being left.
      expect(toStandard.TimeOffset!.time, hours(3).inMilliseconds);
      expect(definition.Periods.values.map((p) => p.Bias!.time), [
        hours(-2).inMilliseconds,
        hours(-1).inMilliseconds,
      ]);
    });

    test('a zone without daylight saving time has a single period', () {
      final definition = TimeZoneDefinition.withLocation(
        tz.getLocation('Asia/Tokyo'),
      );
      definition.Validate();
      expect(definition.Periods.keys, ['Std']);
      expect(definition.Periods['Std']!.Bias!.time, hours(-9).inMilliseconds);
      expect(definition.TransitionGroups, hasLength(1));
      expect(definition.Transitions, hasLength(1));
    });

    test('withTimeZone uses a fixed offset', () {
      final definition = TimeZoneDefinition.withTimeZone(tz.TimeZone.UTC);
      definition.Validate();
      expect(definition.Id, 'UTC');
      expect(definition.Periods['Std']!.Bias!.time, 0);
      final location = definition.ToTimeZoneInfo(service);
      expect(offsetAt(location, DateTime.utc(2026, 7, 1)), Duration.zero);

      final fixed = TimeZoneDefinition.withTimeZone(
        const tz.TimeZone(
          Duration(hours: 5, minutes: 30),
          isDst: false,
          abbreviation: 'IST',
        ),
      );
      expect(
        fixed.Periods['Std']!.Bias!.time,
        -hours(5).inMilliseconds - 1800000,
      );
    });

    test('Exchange 2007 SP1 receives only the Id', () async {
      final service2007 = server.service(ExchangeVersion.Exchange2007_SP1)
        ..TimeZone = const tz.TimeZone(
          Duration(hours: -8),
          isDst: false,
          abbreviation: 'Pacific Standard Time',
        );
      server.nextResponse = createItemResponse('AAMk2007');
      final appointment = Appointment(service2007)
        ..Subject = 'Legacy'
        ..Start = DateTime(2026, 12, 7, 10)
        ..End = DateTime(2026, 12, 7, 11);
      appointment.PropertyBag[AppointmentSchema.StartTimeZone] = tz.getLocation(
        'America/Los_Angeles',
      );
      await appointment.SaveWithSendInvitationsMode(
        SendInvitationsMode.SendToNone,
      );

      // The simplified TimeZoneContext header is always sent to Exchange 2007 SP1.
      final header = elements(server.lastRequest, 'TimeZoneContext').single;
      final headerDefinition = elements(header, 'TimeZoneDefinition').single;
      expect(headerDefinition.getAttribute('Id'), 'Pacific Standard Time');
      expect(headerDefinition.getAttribute('Name'), isNull);
      expect(headerDefinition.childElements, isEmpty);

      final meetingTimeZone = elements(
        server.lastRequest,
        'MeetingTimeZone',
      ).single;
      expect(meetingTimeZone.name.namespaceUri, ewsTypesNs);
      expect(
        meetingTimeZone.getAttribute('TimeZoneName'),
        'America/Los_Angeles',
      );
      // Start is scoped to the meeting time zone: 10:00 PST.
      expect(
        elements(server.lastRequest, 'Start').single.innerText,
        '2026-12-07T18:00:00Z',
      );
    });
  });

  group('appointment StartTimeZone / EndTimeZone', () {
    String calendarItem(String startTimeZone, String endTimeZone) =>
        '''
<t:CalendarItem>
  <t:ItemId Id="AAMkAppt" ChangeKey="DwAAAB"/>
  <t:Subject>Planning</t:Subject>
  <t:Start>2026-12-07T18:00:00Z</t:Start>
  <t:End>2026-12-07T19:00:00Z</t:End>
  $startTimeZone
  $endTimeZone
</t:CalendarItem>''';

    test('reads both time zones as Locations', () async {
      server.nextResponse = getItemResponse(
        calendarItem(
          '<t:StartTimeZone Id="Pacific Standard Time" Name="Pacific">'
              '$pacificDefinitionBody</t:StartTimeZone>',
          '<t:EndTimeZone Id="Tokyo Standard Time" Name="Osaka">'
              '$tokyoDefinitionBody</t:EndTimeZone>',
        ),
      );
      final appointment = await Appointment.BindWithItemIdAndPropertySet(
        service,
        ItemId.withUniqueId('AAMkAppt'),
        PropertySet.FirstClassProperties,
      );

      expect(appointment.Start, DateTime.utc(2026, 12, 7, 18));
      final start = appointment.StartTimeZone!;
      final end = appointment.EndTimeZone!;
      expect(start.name, 'Pacific Standard Time');
      expect(offsetAt(start, DateTime.utc(2026, 12, 7)), hours(-8));
      expect(offsetAt(start, DateTime.utc(2026, 7, 1)), hours(-7));
      expect(end.name, 'Tokyo Standard Time');
      expect(offsetAt(end, DateTime.utc(2026, 7, 1)), hours(9));

      final local = tz.TZDateTime.from(appointment.Start!, start);
      expect(local.hour, 10);
    });

    test('writes both time zones and scopes Start/End to them', () async {
      server.nextResponse = getItemResponse(
        calendarItem(
          '<t:StartTimeZone Id="Pacific Standard Time" Name="Pacific">'
              '$pacificDefinitionBody</t:StartTimeZone>',
          '',
        ),
      );
      final pacific =
          (await Appointment.BindWithItemIdAndPropertySet(
                service,
                ItemId.withUniqueId('AAMkAppt'),
                PropertySet.FirstClassProperties,
              )).PropertyBag[AppointmentSchema.StartTimeZone]
              as tz.Location;

      server.nextResponse = createItemResponse('AAMkNew');
      final appointment = Appointment(service)
        ..Subject = 'Cross-zone flight'
        // Wall-clock (unspecified) times, scoped to each time zone.
        ..Start = DateTime(2026, 12, 7, 10)
        ..End = DateTime(2026, 12, 8, 6);
      appointment
        ..StartTimeZone = pacific
        ..EndTimeZone = tz.getLocation('Europe/Berlin');
      await appointment.SaveWithSendInvitationsMode(
        SendInvitationsMode.SendToNone,
      );

      final request = server.lastRequest;
      final calendarItemElement = elements(request, 'CalendarItem').single;
      // 10:00 PST = 18:00 UTC; 06:00 CET = 05:00 UTC.
      expect(
        elements(calendarItemElement, 'Start').single.innerText,
        '2026-12-07T18:00:00Z',
      );
      expect(
        elements(calendarItemElement, 'End').single.innerText,
        '2026-12-08T05:00:00Z',
      );

      final startTimeZone = elements(
        calendarItemElement,
        'StartTimeZone',
      ).single;
      expect(startTimeZone.name.namespaceUri, ewsTypesNs);
      expect(startTimeZone.getAttribute('Id'), 'Pacific Standard Time');
      expect(startTimeZone.getAttribute('Name'), 'Pacific Standard Time');
      expect(startTimeZone.childElements.map((e) => e.name.local), [
        'Periods',
        'TransitionsGroups',
        'Transitions',
      ]);
      for (final child in startTimeZone.descendantElements) {
        expect(child.name.namespaceUri, ewsTypesNs);
      }
      final periods = {
        for (final period in elements(startTimeZone, 'Period'))
          period.getAttribute('Id'): period,
      };
      expect(periods.keys, ['Dlt/1', 'Std/1', 'Dlt/2007', 'Std/2007']);
      expect(periods['Std/2007']!.getAttribute('Bias'), 'P0DT8H0M0.0S');
      expect(periods['Std/2007']!.getAttribute('Name'), 'Standard');
      expect(periods['Dlt/2007']!.getAttribute('Bias'), 'P0DT7H0M0.0S');
      final groups = elements(startTimeZone, 'TransitionsGroup').toList();
      expect(groups, hasLength(2));
      final recurring = elements(groups[1], 'RecurringDayTransition').first;
      expect(recurring.childElements.map((e) => e.name.local), [
        'To',
        'TimeOffset',
        'Month',
        'DayOfWeek',
        'Occurrence',
      ]);
      expect(elements(recurring, 'To').single.getAttribute('Kind'), 'Period');
      expect(elements(recurring, 'Month').single.innerText, '3');
      expect(elements(recurring, 'DayOfWeek').single.innerText, 'Sunday');
      expect(elements(recurring, 'Occurrence').single.innerText, '2');
      final transitions = elements(startTimeZone, 'Transitions').single;
      expect(transitions.childElements.map((e) => e.name.local), [
        'Transition',
        'AbsoluteDateTransition',
      ]);
      expect(
        elements(transitions, 'DateTime').single.innerText,
        '2007-01-01T00:00:00',
      );

      final endTimeZone = elements(calendarItemElement, 'EndTimeZone').single;
      expect(endTimeZone.getAttribute('Id'), 'Europe/Berlin');
      expect(
        elements(endTimeZone, 'Period').map((p) => p.getAttribute('Bias')),
        containsAll(['-P0DT1H0M0.0S', '-P0DT2H0M0.0S']),
      );
      expect(
        elements(endTimeZone, 'TimeOffset').first.innerText,
        'P0DT2H0M0.0S',
      );
      expect(elements(endTimeZone, 'Period'), isNotEmpty);

      // Round trip: the written definitions read back to the same rules.
      server.nextResponse = getItemResponse(
        calendarItem(startTimeZone.toXmlString(), endTimeZone.toXmlString()),
      );
      final reread = await Appointment.BindWithItemIdAndPropertySet(
        service,
        ItemId.withUniqueId('AAMkAppt'),
        PropertySet.FirstClassProperties,
      );
      expectSameOffsets(
        pacific,
        reread.PropertyBag[AppointmentSchema.StartTimeZone] as tz.Location,
        1990,
        2037,
      );
      expectSameOffsets(
        tz.getLocation('Europe/Berlin'),
        reread.PropertyBag[AppointmentSchema.EndTimeZone] as tz.Location,
        1990,
        2037,
      );
    });

    test(
      'reads the Exchange 2007 SP1 MeetingTimeZone into StartTimeZone',
      () async {
        final service2007 = server.service(ExchangeVersion.Exchange2007_SP1);
        server.nextResponse = getItemResponse('''
<t:CalendarItem>
  <t:ItemId Id="AAMkAppt" ChangeKey="DwAAAB"/>
  <t:Subject>Legacy</t:Subject>
  <t:MeetingTimeZone TimeZoneName="Pacific Standard Time">
    <t:BaseOffset>PT8H</t:BaseOffset>
    <t:Standard TimeZoneName="Pacific Standard Time">
      <t:Offset>PT0M</t:Offset>
      <t:RelativeYearlyRecurrence>
        <t:DaysOfWeek>Sunday</t:DaysOfWeek>
        <t:DayOfWeekIndex>First</t:DayOfWeekIndex>
        <t:Month>November</t:Month>
      </t:RelativeYearlyRecurrence>
      <t:Time>02:00:00</t:Time>
    </t:Standard>
    <t:Daylight TimeZoneName="Pacific Daylight Time">
      <t:Offset>-PT60M</t:Offset>
      <t:RelativeYearlyRecurrence>
        <t:DaysOfWeek>Sunday</t:DaysOfWeek>
        <t:DayOfWeekIndex>Second</t:DayOfWeekIndex>
        <t:Month>March</t:Month>
      </t:RelativeYearlyRecurrence>
      <t:Time>02:00:00</t:Time>
    </t:Daylight>
  </t:MeetingTimeZone>
</t:CalendarItem>''');
        final appointment = await Appointment.BindWithItemIdAndPropertySet(
          service2007,
          ItemId.withUniqueId('AAMkAppt'),
          PropertySet.FirstClassProperties,
        );
        final start =
            appointment.PropertyBag[AppointmentSchema.StartTimeZone]
                as tz.Location;
        expect(start.name, 'Pacific Standard Time');
        expectSameOffsets(
          tz.getLocation('America/Los_Angeles'),
          start,
          2007,
          2037,
        );
        expect(
          start
              .timeZone(DateTime.utc(2026, 7, 1).millisecondsSinceEpoch)
              .abbreviation,
          'Pacific Daylight Time',
        );
      },
    );

    test('MeetingTimeZone resolves IANA names from the database', () {
      final meetingTimeZone = MeetingTimeZone.fromName('Europe/Paris');
      expect(meetingTimeZone.ToTimeZoneInfo(), tz.getLocation('Europe/Paris'));
      expect(MeetingTimeZone().ToTimeZoneInfo(), isNull);
      expect(MeetingTimeZone.fromName('Unknown Zone').ToTimeZoneInfo(), isNull);
    });
  });

  group('service time zone', () {
    test(
      'TimeZoneContext header and scoping to the service time zone',
      () async {
        service.TimeZone = const tz.TimeZone(
          Duration(hours: 2),
          isDst: false,
          abbreviation: 'E. Europe Standard Time',
        );
        server.nextResponse = getServerTimeZonesResponse(
          '<t:TimeZoneDefinition Id="Tokyo Standard Time" Name="Osaka">'
          '$tokyoDefinitionBody</t:TimeZoneDefinition>',
        );
        // GetServerTimeZones emits the header (EmitTimeZoneHeader is false for it,
        // so only Exchange 2007 SP1 would); check the conversions instead.
        await (GetServerTimeZonesRequest(service)).Execute();
        expect(elements(server.lastRequest, 'TimeZoneContext'), isEmpty);

        // Reading: UTC strings are returned in the service's time zone.
        final read = service.ConvertUniversalDateTimeStringToLocalDateTime(
          '2026-12-07T08:00:00Z',
        )!;
        expect(read, isA<tz.TZDateTime>());
        expect(read.hour, 10);
        expect(read.toUtc(), DateTime.utc(2026, 12, 7, 8));
        expect(
          service.ConvertUniversalDateTimeStringToLocalDateTime(
            '2026-12-07T08:00:00',
          )!.toUtc(),
          DateTime.utc(2026, 12, 7, 8),
        );

        // Writing: plain DateTimes are wall-clock times in the service's time zone.
        expect(
          service.ConvertDateTimeToUniversalDateTimeString(
            DateTime(2026, 12, 7, 10),
          ),
          '2026-12-07T08:00:00.000Z',
        );
        expect(
          service.ConvertDateTimeToUniversalDateTimeString(
            DateTime.utc(2026, 12, 7, 10),
          ),
          '2026-12-07T10:00:00.000Z',
        );
        expect(
          service.ConvertDateTimeToUniversalDateTimeString(
            tz.TZDateTime(tz.getLocation('Asia/Tokyo'), 2026, 12, 7, 10),
          ),
          '2026-12-07T01:00:00.000Z',
        );

        final definition = service.TimeZoneDefinition;
        expect(definition.Id, 'E. Europe Standard Time');
        expect(definition.Periods['Std']!.Bias!.time, hours(-2).inMilliseconds);
      },
    );

    test('the header is written for requests that need it', () async {
      final service2007 = server.service(ExchangeVersion.Exchange2007_SP1);
      server.nextResponse = createItemResponse('AAMk');
      await (Appointment(service2007)..Subject = 'No zone')
          .SaveWithSendInvitationsMode(SendInvitationsMode.SendToNone);
      // Without a service time zone, no header is written.
      expect(elements(server.lastRequest, 'TimeZoneContext'), isEmpty);

      service2007.TimeZone = tz.TimeZone.UTC;
      server.nextResponse = createItemResponse('AAMk');
      await (Appointment(service2007)..Subject = 'UTC')
          .SaveWithSendInvitationsMode(SendInvitationsMode.SendToNone);
      final header = elements(server.lastRequest, 'TimeZoneContext').single;
      expect(header.name.namespaceUri, ewsTypesNs);
      final headerDefinition = header.childElements.single;
      expect(headerDefinition.name.local, 'TimeZoneDefinition');
      expect(headerDefinition.getAttribute('Id'), 'UTC');
      expect(
        elements(
          server.lastRequest,
          'Header',
        ).single.childElements.map((e) => e.name.local),
        containsAllInOrder(['RequestServerVersion', 'TimeZoneContext']),
      );
    });

    test('without a time zone, dates are read as UTC', () {
      final read = service.ConvertUniversalDateTimeStringToLocalDateTime(
        '2026-12-07T08:00:00Z',
      )!;
      expect(read.isUtc, isTrue);
      expect(read, DateTime.utc(2026, 12, 7, 8));
      expect(
        service.ConvertDateTimeToUniversalDateTimeString(
          DateTime(2026, 12, 7, 10),
        ),
        service.ConvertDateTimeToUniversalDateTimeString(
          DateTime(2026, 12, 7, 10).toUtc(),
        ),
      );
    });
  });

  group('EwsUtilities date helpers', () {
    test('ConvertTime between locations', () {
      final berlin = tz.getLocation('Europe/Berlin');
      final converted = EwsUtilities.ConvertTime(
        DateTime(2026, 7, 1, 12),
        berlin,
        tz.UTC,
      );
      expect(converted, DateTime.utc(2026, 7, 1, 10));
      expect(converted.isUtc, isTrue);

      final tokyo = EwsUtilities.ConvertTime(
        DateTime.utc(2026, 7, 1, 10),
        tz.UTC,
        tz.getLocation('Asia/Tokyo'),
      );
      expect(tokyo, isA<tz.TZDateTime>());
      expect(tokyo.hour, 19);

      expect(
        () => EwsUtilities.ConvertTime(
          DateTime.utc(2026, 7, 1, 10),
          berlin,
          tz.UTC,
        ),
        throwsA(isA<TimeZoneConversionException>()),
      );
    });

    test('DateTimeToXSDate and DateTimeToXSDateTime follow the kind', () {
      expect(
        EwsUtilities.DateTimeToXSDate(DateTime.utc(2026, 12, 7)),
        '2026-12-07Z',
      );
      expect(
        EwsUtilities.DateTimeToXSDate(DateTime(2026, 12, 7)),
        '2026-12-07',
      );
      expect(
        EwsUtilities.DateTimeToXSDate(
          tz.TZDateTime(tz.getLocation('America/New_York'), 2026, 12, 7),
        ),
        '2026-12-07-05:00',
      );
      expect(
        EwsUtilities.DateTimeToXSDateTime(DateTime.utc(2026, 12, 7, 8, 30)),
        '2026-12-07T08:30:00Z',
      );
      expect(
        EwsUtilities.DateTimeToXSDateTime(DateTime(2026, 12, 7, 8, 30, 0, 250)),
        '2026-12-07T08:30:00.250',
      );
      expect(
        EwsUtilities.DateTimeToXSDateTime(
          tz.TZDateTime(tz.getLocation('Asia/Kolkata'), 2026, 12, 7, 8),
        ),
        '2026-12-07T08:00:00+05:30',
      );
    });

    test('day of week conversions', () {
      expect(
        EwsUtilities.EwsToSystemDayOfWeek(DayOfTheWeek.Sunday),
        DateTime.sunday,
      );
      expect(
        EwsUtilities.EwsToSystemDayOfWeek(DayOfTheWeek.Monday),
        DateTime.monday,
      );
      expect(
        EwsUtilities.SystemToEwsDayOfTheWeek(DateTime.sunday),
        DayOfTheWeek.Sunday,
      );
      expect(
        EwsUtilities.SystemToEwsDayOfTheWeek(DateTime.saturday),
        DayOfTheWeek.Saturday,
      );
      expect(
        () => EwsUtilities.EwsToSystemDayOfWeek(DayOfTheWeek.Weekday),
        throwsA(isA<ArgumentException>()),
      );
    });

    test('Parse fallbacks', () {
      expect(EwsUtilities.Parse<int?>('42'), 42);
      expect(EwsUtilities.Parse<bool?>('true'), isTrue);
      expect(EwsUtilities.Parse<Object>('text'), 'text');
      expect(EwsUtilities.Parse<dynamic>('text'), 'text');
      expect(EwsUtilities.Parse<num>('1.5'), 1.5);
      expect(
        EwsUtilities.Parse<TimeSpan>('PT2H')!.time,
        hours(2).inMilliseconds,
      );
      expect(
        EwsUtilities.Parse<DateTime?>('2026-12-07T08:00:00Z'),
        DateTime.utc(2026, 12, 7, 8),
      );
    });
  });

  test('ContainedPropertyDefinition.withFlags keeps the contained element', () {
    final definition = ContainedPropertyDefinition<EmailAddress>.withFlags(
      'Organizer',
      'Mailbox',
      [PropertyDefinitionFlags.CanSet],
      ExchangeVersion.Exchange2007_SP1,
      () => EmailAddress(),
    );
    expect(definition.XmlElementName, 'Organizer');
    expect(definition.containedXmlElementName, 'Mailbox');
  });

  test('adjustment rules describe their own daylight saving time', () {
    const rule = TimeZoneAdjustmentRule(
      null,
      null,
      Duration(hours: 10),
      Duration(hours: 1),
      // First Sunday of October - first Sunday of April (Sydney).
      TimeZoneTransitionTime.CreateFloatingDateRule(
        Duration(hours: 2),
        10,
        1,
        DateTime.sunday,
      ),
      TimeZoneTransitionTime.CreateFloatingDateRule(
        Duration(hours: 3),
        4,
        1,
        DateTime.sunday,
      ),
    );
    expect(rule.IsDaylightSavingTime(DateTime.utc(2026, 1, 15)), isTrue);
    expect(rule.IsDaylightSavingTime(DateTime.utc(2026, 7, 15)), isFalse);
    expect(
      TimeZoneTransitionTime.CreateFloatingDateRule(
        Duration.zero,
        2,
        5,
        DateTime.saturday,
      ).GetOccurrence(2026),
      DateTime.utc(2026, 2, 28),
    );
  });
}
