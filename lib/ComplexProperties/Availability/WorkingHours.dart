/*
 * Exchange Web Services Managed API
 *
 * Copyright (c) Microsoft Corporation
 * All rights reserved.
 *
 * MIT License
 *
 * Permission is hereby granted, free of charge, to any person obtaining a copy of this
 * software and associated documentation files (the "Software"), to deal in the Software
 * without restriction, including without limitation the rights to use, copy, modify, merge,
 * publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons
 * to whom the Software is furnished to do so, subject to the following conditions:
 *
 * The above copyright notice and this permission notice shall be included in all copies or
 * substantial portions of the Software.
 *
 * THE SOFTWARE IS PROVIDED *AS IS*, WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED,
 * INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR
 * PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE
 * FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR
 * OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER
 * DEALINGS IN THE SOFTWARE.
 */

import 'package:ews/ComplexProperties/Availability/WorkingPeriod.dart';
import 'package:ews/ComplexProperties/ComplexProperty.dart';
import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/DayOfTheWeek.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/misc/Availability/LegacyAvailabilityTimeZone.dart';
import 'package:ews/misc/TimeSpan.dart';
import 'package:timezone/timezone.dart' as tz;

/// <summary>
/// Represents the working hours for a specific time zone.
/// </summary>
class WorkingHours extends ComplexProperty {
  tz.Location? _timeZone;
  final List<DayOfTheWeek> _daysOfTheWeek = <DayOfTheWeek>[];
  TimeSpan _startTime = TimeSpan(0);
  TimeSpan _endTime = TimeSpan(0);

  /// <summary>
  /// Initializes a new instance of the <see cref="WorkingHours"/> class.
  /// </summary>
  WorkingHours() : super();

  /// <summary>
  /// Tries to read element from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <returns>True if appropriate element was read.</returns>
  @override
  Future<bool> TryReadElementFromXml(EwsServiceXmlReader reader) async {
    switch (reader.LocalName) {
      case XmlElementNames.TimeZone:
        LegacyAvailabilityTimeZone legacyTimeZone =
            LegacyAvailabilityTimeZone();
        await legacyTimeZone.LoadFromXml(reader, reader.LocalName);

        _timeZone = legacyTimeZone.ToTimeZoneInfo();

        return true;
      case XmlElementNames.WorkingPeriodArray:
        List<WorkingPeriod> workingPeriods = <WorkingPeriod>[];

        do {
          await reader.Read();

          if (reader.IsStartElementWithNamespace(
            XmlNamespace.Types,
            XmlElementNames.WorkingPeriod,
          )) {
            WorkingPeriod workingPeriod = WorkingPeriod();

            await workingPeriod.LoadFromXml(reader, reader.LocalName);

            workingPeriods.add(workingPeriod);
          }
        } while (!reader.IsEndElementWithNamespace(
          XmlNamespace.Types,
          XmlElementNames.WorkingPeriodArray,
        ));

        // Availability supports a structure that can technically represent different working
        // times for each day of the week. This is apparently how the information is stored in
        // Exchange. However, no client (Outlook, OWA) either will let you specify different
        // working times for each day of the week, and Outlook won't either honor that complex
        // structure if it happens to be in Exchange.
        // So here we'll do what Outlook and OWA do: we'll use the start and end times of the
        // first working period, but we'll use the week days of all the periods.
        _startTime = workingPeriods[0].StartTime;
        _endTime = workingPeriods[0].EndTime;

        for (WorkingPeriod workingPeriod in workingPeriods) {
          for (DayOfTheWeek dayOfWeek in workingPeriod.DaysOfWeek) {
            if (!_daysOfTheWeek.contains(dayOfWeek)) {
              _daysOfTheWeek.add(dayOfWeek);
            }
          }
        }

        return true;
      default:
        return false;
    }
  }

  /// <summary>
  /// Gets the time zone to which the working hours apply.
  /// </summary>
  tz.Location? get TimeZone => _timeZone;

  /// <summary>
  /// Gets the working days of the attendees.
  /// </summary>
  List<DayOfTheWeek> get DaysOfTheWeek => _daysOfTheWeek;

  /// <summary>
  /// Gets the time of the day the attendee starts working.
  /// </summary>
  TimeSpan get StartTime => _startTime;

  /// <summary>
  /// Gets the time of the day the attendee stops working.
  /// </summary>
  TimeSpan get EndTime => _endTime;
}
