import 'package:ews/Exceptions/ServiceLocalException.dart';
import 'package:ews/Exceptions/ServiceValidationException.dart';
import 'package:ews/Exceptions/ServiceXmlDeserializationException.dart';
import 'package:ews/Exceptions/ServiceVersionException.dart';
import 'package:ews/ews.dart';
import 'package:test/test.dart';
import 'package:timezone/standalone.dart';
import 'package:xml/xml.dart' as xml;

import '_fake_ews_server.dart';

String getItemResponse(String itemXml) => soapEnvelope('''
<m:GetItemResponse>
  <m:ResponseMessages>
    <m:GetItemResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Items>$itemXml</m:Items>
    </m:GetItemResponseMessage>
  </m:ResponseMessages>
</m:GetItemResponse>''');

String calendarItem(String recurrenceXml) =>
    '''
<t:CalendarItem>
  <t:ItemId Id="AAMkAppt" ChangeKey="DwAAAB"/>
  <t:Subject>Standup</t:Subject>
  <t:Recurrence>$recurrenceXml</t:Recurrence>
  <t:AllowNewTimeProposal>true</t:AllowNewTimeProposal>
</t:CalendarItem>''';

String task(String recurrenceXml) =>
    '''
<t:Task>
  <t:ItemId Id="AAMkTask" ChangeKey="EwAAAB"/>
  <t:Subject>Water plants</t:Subject>
  <t:Recurrence>$recurrenceXml</t:Recurrence>
  <t:Status>InProgress</t:Status>
</t:Task>''';

String createItemResponse(String itemElement, String id) => soapEnvelope('''
<m:CreateItemResponse>
  <m:ResponseMessages>
    <m:CreateItemResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Items><t:$itemElement><t:ItemId Id="$id" ChangeKey="CK"/></t:$itemElement></m:Items>
    </m:CreateItemResponseMessage>
  </m:ResponseMessages>
</m:CreateItemResponse>''');

final propertySet = PropertySet.FirstClassProperties;

/// Returns the children of the single `t:Recurrence` element of the last
/// request as (local name -> element) pairs, in order.
List<xml.XmlElement> recurrenceChildren(FakeEwsServer server) {
  final recurrence = elements(server.lastRequest, 'Recurrence').single;
  expect(recurrence.name.namespaceUri, ewsTypesNs);
  return recurrence.childElements.toList();
}

List<String> childNames(xml.XmlElement element) =>
    element.childElements.map((e) => e.name.local).toList();

String childText(xml.XmlElement element, String name) =>
    element.childElements.singleWhere((e) => e.name.local == name).innerText;

void main() {
  late FakeEwsServer server;
  late ExchangeService service;

  setUp(() async {
    server = await FakeEwsServer.start();
    service = server.service();
  });

  tearDown(() => server.close());

  group('read appointment recurrence', () {
    Future<Appointment> bind(String recurrenceXml) {
      server.nextResponse = getItemResponse(calendarItem(recurrenceXml));
      return Appointment.BindWithItemIdAndPropertySet(
        service,
        ItemId.withUniqueId('AAMkAppt'),
        propertySet,
      );
    }

    test('DailyRecurrence with NoEndRecurrence', () async {
      final appointment = await bind(
        '''
<t:DailyRecurrence><t:Interval>2</t:Interval></t:DailyRecurrence>
<t:NoEndRecurrence><t:StartDate>2026-12-07-08:00</t:StartDate></t:NoEndRecurrence>''',
      );
      final recurrence = appointment.Recurrence;
      expect(recurrence, isA<DailyPattern>());
      final daily = recurrence as DailyPattern;
      expect(daily.Interval, 2);
      expect(daily.HasEnd, isFalse);
      expect(daily.StartDate!.year, 2026);
      expect(daily.StartDate!.month, 12);
      expect(daily.StartDate!.day, 7);
      expect(daily.IsRegenerationPattern, isFalse);
      // The element after t:Recurrence must still be read correctly.
      expect(appointment.AllowNewTimeProposal, isTrue);
    });

    test('WeeklyRecurrence with NumberedRecurrence', () async {
      final appointment = await bind('''
<t:WeeklyRecurrence>
  <t:Interval>1</t:Interval>
  <t:DaysOfWeek>Monday Wednesday Friday</t:DaysOfWeek>
  <t:FirstDayOfWeek>Sunday</t:FirstDayOfWeek>
</t:WeeklyRecurrence>
<t:NumberedRecurrence>
  <t:StartDate>2026-12-07Z</t:StartDate>
  <t:NumberOfOccurrences>10</t:NumberOfOccurrences>
</t:NumberedRecurrence>''');
      final weekly = appointment.Recurrence as WeeklyPattern;
      expect(weekly.Interval, 1);
      expect(weekly.DaysOfTheWeek.toList(), [
        DayOfTheWeek.Monday,
        DayOfTheWeek.Wednesday,
        DayOfTheWeek.Friday,
      ]);
      expect(weekly.DaysOfTheWeek.toString(), 'Monday,Wednesday,Friday');
      expect(weekly.FirstDayOfWeek, DayOfTheWeek.Sunday);
      expect(weekly.HasEnd, isTrue);
      expect(weekly.NumberOfOccurrences, 10);
      expect(weekly.EndDate, isNull);
      expect(appointment.AllowNewTimeProposal, isTrue);
    });

    test('RelativeMonthlyRecurrence with EndDateRecurrence', () async {
      final appointment = await bind('''
<t:RelativeMonthlyRecurrence>
  <t:Interval>3</t:Interval>
  <t:DaysOfWeek>Weekday</t:DaysOfWeek>
  <t:DayOfWeekIndex>Last</t:DayOfWeekIndex>
</t:RelativeMonthlyRecurrence>
<t:EndDateRecurrence>
  <t:StartDate>2026-12-31-05:00</t:StartDate>
  <t:EndDate>2027-12-31-05:00</t:EndDate>
</t:EndDateRecurrence>''');
      final monthly = appointment.Recurrence as RelativeMonthlyPattern;
      expect(monthly.Interval, 3);
      expect(monthly.DayOfTheWeek, DayOfTheWeek.Weekday);
      expect(monthly.DayOfTheWeekIndex, DayOfTheWeekIndex.Last);
      expect(monthly.StartDate!.day, 31);
      expect(monthly.EndDate!.year, 2027);
      expect(monthly.EndDate!.month, 12);
      expect(monthly.EndDate!.day, 31);
      expect(appointment.AllowNewTimeProposal, isTrue);
    });

    test('AbsoluteMonthlyRecurrence', () async {
      final appointment = await bind(
        '''
<t:AbsoluteMonthlyRecurrence>
  <t:Interval>1</t:Interval>
  <t:DayOfMonth>15</t:DayOfMonth>
</t:AbsoluteMonthlyRecurrence>
<t:NoEndRecurrence><t:StartDate>2026-12-15Z</t:StartDate></t:NoEndRecurrence>''',
      );
      final monthly = appointment.Recurrence as MonthlyPattern;
      expect(monthly.DayOfMonth, 15);
      expect(monthly.Interval, 1);
    });

    test('RelativeYearlyRecurrence', () async {
      final appointment = await bind('''
<t:RelativeYearlyRecurrence>
  <t:DaysOfWeek>Thursday</t:DaysOfWeek>
  <t:DayOfWeekIndex>Fourth</t:DayOfWeekIndex>
  <t:Month>November</t:Month>
</t:RelativeYearlyRecurrence>
<t:NumberedRecurrence>
  <t:StartDate>2026-11-26Z</t:StartDate>
  <t:NumberOfOccurrences>5</t:NumberOfOccurrences>
</t:NumberedRecurrence>''');
      final yearly = appointment.Recurrence as RelativeYearlyPattern;
      expect(yearly.DayOfTheWeek, DayOfTheWeek.Thursday);
      expect(yearly.DayOfTheWeekIndex, DayOfTheWeekIndex.Fourth);
      expect(yearly.Month, Month.November);
      expect(yearly.NumberOfOccurrences, 5);
    });

    test('AbsoluteYearlyRecurrence', () async {
      final appointment = await bind(
        '''
<t:AbsoluteYearlyRecurrence>
  <t:DayOfMonth>24</t:DayOfMonth>
  <t:Month>December</t:Month>
</t:AbsoluteYearlyRecurrence>
<t:NoEndRecurrence><t:StartDate>2026-12-24Z</t:StartDate></t:NoEndRecurrence>''',
      );
      final yearly = appointment.Recurrence as YearlyPattern;
      expect(yearly.DayOfMonth, 24);
      expect(yearly.Month, Month.December);
    });

    test('unknown pattern element is rejected', () async {
      await expectLater(
        bind(
          '''
<t:HourlyRecurrence><t:Interval>1</t:Interval></t:HourlyRecurrence>
<t:NoEndRecurrence><t:StartDate>2026-12-24Z</t:StartDate></t:NoEndRecurrence>''',
        ),
        throwsA(isA<ServiceXmlDeserializationException>()),
      );
    });
  });

  group('read task regeneration patterns', () {
    Future<Recurrence?> bindTask(String recurrenceXml) async {
      server.nextResponse = getItemResponse(task(recurrenceXml));
      final t = await Task.BindWithPropertySet(
        service,
        ItemId.withUniqueId('AAMkTask'),
        propertySet,
      );
      // The element after t:Recurrence must still be read correctly.
      expect(t.Status, TaskStatus.InProgress);
      return t.Recurrence;
    }

    const range =
        '<t:NoEndRecurrence><t:StartDate>2026-12-01Z</t:StartDate></t:NoEndRecurrence>';

    test('all regeneration patterns', () async {
      final daily = await bindTask(
        '<t:DailyRegeneration><t:Interval>3</t:Interval></t:DailyRegeneration>$range',
      );
      expect(daily, isA<DailyRegenerationPattern>());
      expect((daily as DailyRegenerationPattern).Interval, 3);
      expect(daily.IsRegenerationPattern, isTrue);

      final weekly = await bindTask(
        '<t:WeeklyRegeneration><t:Interval>2</t:Interval></t:WeeklyRegeneration>$range',
      );
      expect(weekly, isA<WeeklyRegenerationPattern>());
      expect((weekly as WeeklyRegenerationPattern).Interval, 2);

      final monthly = await bindTask(
        '<t:MonthlyRegeneration><t:Interval>4</t:Interval></t:MonthlyRegeneration>$range',
      );
      expect(monthly, isA<MonthlyRegenerationPattern>());
      expect((monthly as MonthlyRegenerationPattern).Interval, 4);

      final yearly = await bindTask(
        '<t:YearlyRegeneration><t:Interval>1</t:Interval></t:YearlyRegeneration>$range',
      );
      expect(yearly, isA<YearlyRegenerationPattern>());
      expect(yearly!.IsRegenerationPattern, isTrue);
    });
  });

  group('write recurrence', () {
    final start = TZDateTime.utc(2026, 12, 7);

    Future<List<xml.XmlElement>> saveAppointment(Recurrence recurrence) async {
      server.nextResponse = createItemResponse('CalendarItem', 'AAMkNew');
      final appointment = Appointment(service)
        ..Subject = 'Recurring'
        ..Recurrence = recurrence;
      await appointment.SaveWithSendInvitationsMode(
        SendInvitationsMode.SendToNone,
      );
      expect(elements(server.lastRequest, 'CreateItem'), hasLength(1));
      return recurrenceChildren(server);
    }

    test('WeeklyPattern with numbered range', () async {
      final pattern = WeeklyPattern.withStartDateAndIntervalAndDaysOfTheWeek(
        start,
        2,
        [DayOfTheWeek.Tuesday, DayOfTheWeek.Thursday],
      )..NumberOfOccurrences = 6;
      pattern.FirstDayOfWeek = DayOfTheWeek.Monday;

      final children = await saveAppointment(pattern);
      expect(children.map((e) => e.name.local), [
        'WeeklyRecurrence',
        'NumberedRecurrence',
      ]);
      final weekly = children[0];
      expect(weekly.name.namespaceUri, ewsTypesNs);
      expect(childNames(weekly), ['Interval', 'DaysOfWeek', 'FirstDayOfWeek']);
      expect(childText(weekly, 'Interval'), '2');
      expect(childText(weekly, 'DaysOfWeek'), 'Tuesday Thursday');
      expect(childText(weekly, 'FirstDayOfWeek'), 'Monday');
      expect(childNames(children[1]), ['StartDate', 'NumberOfOccurrences']);
      expect(childText(children[1], 'StartDate'), '2026-12-07Z');
      expect(childText(children[1], 'NumberOfOccurrences'), '6');
    });

    test('FirstDayOfWeek requires Exchange2010_SP1', () async {
      service = server.service(ExchangeVersion.Exchange2010);
      final pattern = WeeklyPattern.withStartDateAndIntervalAndDaysOfTheWeek(
        start,
        1,
        [DayOfTheWeek.Monday],
      )..FirstDayOfWeek = DayOfTheWeek.Monday;
      await expectLater(
        saveAppointment(pattern),
        throwsA(isA<ServiceVersionException>()),
      );
    });

    test('DailyPattern with end date range', () async {
      final pattern = DailyPattern.withStartDateAndInterval(start, 1)
        ..EndDate = TZDateTime.utc(2027, 1, 31);
      final children = await saveAppointment(pattern);
      expect(children.map((e) => e.name.local), [
        'DailyRecurrence',
        'EndDateRecurrence',
      ]);
      expect(childNames(children[0]), ['Interval']);
      expect(childNames(children[1]), ['StartDate', 'EndDate']);
      expect(childText(children[1], 'EndDate'), '2027-01-31Z');
    });

    test('RelativeMonthlyPattern with no end', () async {
      final pattern =
          RelativeMonthlyPattern.withStartDateAndIntervalAndDayOfTheWeek(
            start,
            1,
            DayOfTheWeek.WeekendDay,
            DayOfTheWeekIndex.First,
          );
      final children = await saveAppointment(pattern);
      expect(children.map((e) => e.name.local), [
        'RelativeMonthlyRecurrence',
        'NoEndRecurrence',
      ]);
      expect(childNames(children[0]), [
        'Interval',
        'DaysOfWeek',
        'DayOfWeekIndex',
      ]);
      expect(childText(children[0], 'DaysOfWeek'), 'WeekendDay');
      expect(childText(children[0], 'DayOfWeekIndex'), 'First');
    });

    test('YearlyPattern', () async {
      final pattern = YearlyPattern.withStartDateAndMonthAndDayOfMonth(
        start,
        Month.March,
        14,
      );
      final children = await saveAppointment(pattern);
      expect(children[0].name.local, 'AbsoluteYearlyRecurrence');
      expect(childNames(children[0]), ['DayOfMonth', 'Month']);
      expect(childText(children[0], 'DayOfMonth'), '14');
      expect(childText(children[0], 'Month'), 'March');
    });

    test('RelativeYearlyPattern', () async {
      final pattern =
          RelativeYearlyPattern.withStartDateAndMonthAndDayOfTheWeek(
            start,
            Month.May,
            DayOfTheWeek.Sunday,
            DayOfTheWeekIndex.Second,
          );
      final children = await saveAppointment(pattern);
      expect(children[0].name.local, 'RelativeYearlyRecurrence');
      expect(childNames(children[0]), [
        'DaysOfWeek',
        'DayOfWeekIndex',
        'Month',
      ]);
      expect(childText(children[0], 'DaysOfWeek'), 'Sunday');
      expect(childText(children[0], 'DayOfWeekIndex'), 'Second');
      expect(childText(children[0], 'Month'), 'May');
    });

    test('regeneration pattern is rejected for appointments', () {
      expect(
        () => Appointment(service).Recurrence =
            DailyRegenerationPattern.withStartDateAndInterval(start, 1),
        throwsA(isA<ServiceLocalException>()),
      );
    });

    test('task with WeeklyRegenerationPattern', () async {
      server.nextResponse = createItemResponse('Task', 'AAMkNewTask');
      final t = Task(service)
        ..Subject = 'Regenerate'
        ..Recurrence = WeeklyRegenerationPattern.withStartDateAndInterval(
          start,
          3,
        );
      await t.Save();
      final children = recurrenceChildren(server);
      expect(children.map((e) => e.name.local), [
        'WeeklyRegeneration',
        'NoEndRecurrence',
      ]);
      expect(childText(children[0], 'Interval'), '3');
    });
  });

  group('round trip', () {
    test('read pattern is written back unchanged', () async {
      server.nextResponse = getItemResponse(
        calendarItem('''
<t:WeeklyRecurrence>
  <t:Interval>1</t:Interval>
  <t:DaysOfWeek>Monday Friday</t:DaysOfWeek>
</t:WeeklyRecurrence>
<t:NumberedRecurrence>
  <t:StartDate>2026-12-07Z</t:StartDate>
  <t:NumberOfOccurrences>4</t:NumberOfOccurrences>
</t:NumberedRecurrence>'''),
      );
      final appointment = await Appointment.BindWithItemIdAndPropertySet(
        service,
        ItemId.withUniqueId('AAMkAppt'),
        propertySet,
      );
      final read = appointment.Recurrence as WeeklyPattern;

      server.nextResponse = createItemResponse('CalendarItem', 'AAMkCopy');
      final copy = Appointment(service)
        ..Subject = 'Copy'
        ..Recurrence = read;
      await copy.SaveWithSendInvitationsMode(SendInvitationsMode.SendToNone);

      final children = recurrenceChildren(server);
      expect(childNames(children[0]), ['Interval', 'DaysOfWeek']);
      expect(childText(children[0], 'DaysOfWeek'), 'Monday Friday');
      expect(childText(children[1], 'StartDate'), '2026-12-07Z');
      expect(childText(children[1], 'NumberOfOccurrences'), '4');

      final other = WeeklyPattern.withStartDateAndIntervalAndDaysOfTheWeek(
        TZDateTime.utc(2026, 12, 7),
        1,
        [DayOfTheWeek.Monday, DayOfTheWeek.Friday],
      )..NumberOfOccurrences = 4;
      expect(read.IsSame(other), isTrue);
    });
  });

  group('IsSame and validation', () {
    final start = TZDateTime.utc(2026, 12, 7);

    test('IsSame is false for different pattern types or values', () {
      final weekly = WeeklyPattern.withStartDateAndIntervalAndDaysOfTheWeek(
        start,
        1,
        [DayOfTheWeek.Monday],
      );
      final daily = DailyPattern.withStartDateAndInterval(start, 1);
      final yearly = YearlyPattern.withStartDateAndMonthAndDayOfMonth(
        start,
        Month.May,
        1,
      );
      final relYearly =
          RelativeYearlyPattern.withStartDateAndMonthAndDayOfTheWeek(
            start,
            Month.May,
            DayOfTheWeek.Monday,
            DayOfTheWeekIndex.First,
          );
      final relMonthly =
          RelativeMonthlyPattern.withStartDateAndIntervalAndDayOfTheWeek(
            start,
            1,
            DayOfTheWeek.Monday,
            DayOfTheWeekIndex.First,
          );
      expect(weekly.IsSame(daily), isFalse);
      expect(daily.IsSame(weekly), isFalse);
      expect(yearly.IsSame(relYearly), isFalse);
      expect(relYearly.IsSame(yearly), isFalse);
      expect(relMonthly.IsSame(daily), isFalse);
      expect(
        relMonthly.IsSame(
          RelativeMonthlyPattern.withStartDateAndIntervalAndDayOfTheWeek(
            start,
            1,
            DayOfTheWeek.Monday,
            DayOfTheWeekIndex.Last,
          ),
        ),
        isFalse,
      );
      expect(
        yearly.IsSame(
          YearlyPattern.withStartDateAndMonthAndDayOfMonth(start, Month.May, 1),
        ),
        isTrue,
      );
    });

    test('constructor argument checks', () {
      expect(
        () => DailyPattern.withStartDateAndInterval(start, 0),
        throwsA(anything),
      );
      expect(
        () => YearlyPattern.withStartDateAndMonthAndDayOfMonth(
          start,
          Month.May,
          32,
        ),
        throwsRangeError,
      );
    });

    test('InternalValidate rejects incomplete patterns', () {
      final weekly = WeeklyPattern()..StartDate = start;
      expect(
        () => weekly.InternalValidate(),
        throwsA(isA<ServiceValidationException>()),
      );
      final yearly = YearlyPattern()..StartDate = start;
      expect(
        () => yearly.InternalValidate(),
        throwsA(isA<ServiceValidationException>()),
      );
      final relYearly = RelativeYearlyPattern()..StartDate = start;
      expect(
        () => relYearly.InternalValidate(),
        throwsA(isA<ServiceValidationException>()),
      );
      final relMonthly = RelativeMonthlyPattern()..StartDate = start;
      expect(
        () => relMonthly.InternalValidate(),
        throwsA(isA<ServiceValidationException>()),
      );
      expect(
        () => DailyPattern().InternalValidate(),
        throwsA(isA<ServiceValidationException>()),
      );
      weekly.DaysOfTheWeek.Add(DayOfTheWeek.Friday);
      weekly.InternalValidate();
    });
  });

  group('DayOfTheWeekCollection', () {
    test('Add/Remove/Clear raise change and dedupe', () {
      final days = DayOfTheWeekCollection();
      var changes = 0;
      days.addOnChangeEvent((_) => changes++);
      days.Add(DayOfTheWeek.Monday);
      days.Add(DayOfTheWeek.Monday);
      days.AddRange([DayOfTheWeek.Tuesday, DayOfTheWeek.Monday]);
      expect(days.Count, 2);
      expect(days[1], DayOfTheWeek.Tuesday);
      expect(changes, 2);
      expect(days.Remove(DayOfTheWeek.Sunday), isFalse);
      expect(days.Remove(DayOfTheWeek.Monday), isTrue);
      days.RemoveAt(0);
      expect(() => days.RemoveAt(0), throwsRangeError);
      days.Clear();
      expect(changes, 4);
      expect(days.toString(), '');
    });

    test('WeeklyPattern notices collection changes', () {
      final pattern = WeeklyPattern();
      var changed = false;
      pattern.addOnChangeEvent((_) => changed = true);
      pattern.DaysOfTheWeek.Add(DayOfTheWeek.Saturday);
      expect(changed, isTrue);
    });
  });
}
