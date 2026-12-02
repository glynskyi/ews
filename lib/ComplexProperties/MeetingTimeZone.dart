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

import 'package:ews/ComplexProperties/ComplexProperty.dart';
import 'package:ews/ComplexProperties/TimeChange.dart';
import 'package:ews/ComplexProperties/TimeZones/TimeZoneAdjustmentRule.dart';
import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/EwsServiceXmlWriter.dart';
import 'package:ews/Core/EwsUtilities.dart';
import 'package:ews/Core/XmlAttributeNames.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/DayOfTheWeek.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/misc/TimeSpan.dart';
import 'package:ews/misc/StringUtils.dart';
import 'package:timezone/standalone.dart';

/// <summary>
/// Represents a time zone in which a meeting is defined.
/// </summary>
class MeetingTimeZone extends ComplexProperty {
  String? _name;
  TimeSpan? _baseOffset;
  TimeChange? _standard;
  TimeChange? _daylight;

  /// <summary>
  /// Initializes a new instance of the <see cref="MeetingTimeZone"/> class.
  /// </summary>
  /// <param name="timeZone">The time zone used to initialize this instance.</param>
  MeetingTimeZone.fromTimeZone(TimeZone timeZone) {
    // Unfortunately, MeetingTimeZone does not support all the time transition types
    // supported by TimeZoneInfo. That leaves us unable to accurately convert TimeZoneInfo
    // into MeetingTimeZone. So we don't... Instead, we emit the time zone's Id and
    // hope the server will find a match (which it should).
    Name = timeZone.abbreviation;
  }

  /// <summary>
  /// Initializes a new instance of the <see cref="MeetingTimeZone"/> class.
  /// </summary>
  /// <param name="location">The time zone used to initialize this instance.</param>
  MeetingTimeZone.fromLocation(Location location) {
    // As in C#, only the time zone's Id is emitted and the server finds a match.
    Name = location.name;
  }

  /// <summary>
  /// Initializes a new instance of the <see cref="MeetingTimeZone"/> class.
  /// </summary>
  MeetingTimeZone();

  /// <summary>
  /// Initializes a new instance of the <see cref="MeetingTimeZone"/> class.
  /// </summary>
  /// <param name="name">The name of the time zone.</param>
  MeetingTimeZone.fromName(String name) {
    _name = name;
  }

  /// <summary>
  /// Tries to read element from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <returns>True if element was read.</returns>
  @override
  Future<bool> TryReadElementFromXml(EwsServiceXmlReader reader) async {
    switch (reader.LocalName) {
      case XmlElementNames.BaseOffset:
        _baseOffset = EwsUtilities.XSDurationToTimeSpan(
          (await reader.ReadElementValue<String>())!,
        );
        return true;
      case XmlElementNames.Standard:
        _standard = TimeChange();
        await _standard!.LoadFromXml(reader, reader.LocalName);
        return true;
      case XmlElementNames.Daylight:
        _daylight = TimeChange();
        await _daylight!.LoadFromXml(reader, reader.LocalName);
        return true;
      default:
        return false;
    }
  }

  /// <summary>
  /// Reads the attributes from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  @override
  void ReadAttributesFromXml(EwsServiceXmlReader reader) {
    _name = reader.ReadAttributeValue(XmlAttributeNames.TimeZoneName);
  }

  /// <summary>
  /// Writes the attributes to XML.
  /// </summary>
  /// <param name="writer">The writer.</param>
  @override
  void WriteAttributesToXml(EwsServiceXmlWriter writer) {
    writer.WriteAttributeValue(XmlAttributeNames.TimeZoneName, Name);
  }

  /// <summary>
  /// Writes elements to XML.
  /// </summary>
  /// <param name="writer">The writer.</param>
  @override
  void WriteElementsToXml(EwsServiceXmlWriter writer) {
    if (BaseOffset != null) {
      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.BaseOffset,
        EwsUtilities.TimeSpanToXSDuration(BaseOffset!),
      );
    }

    if (Standard != null) {
      Standard!.WriteToXml(writer, XmlElementNames.Standard);
    }

    if (Daylight != null) {
      Daylight!.WriteToXml(writer, XmlElementNames.Daylight);
    }
  }

  /// <summary>
  /// Converts this meeting time zone into a TimeZoneInfo structure.
  /// </summary>
  /// <returns>A timezone package Location, or null.</returns>
  /// <remarks>
  /// C# looks the name up with TimeZoneInfo.FindSystemTimeZoneById and returns null
  /// when no system time zone matches. Dart has no Windows time zone database: the
  /// name is looked up in the timezone package database (when initialized) and
  /// otherwise a Location named after the time zone is built from BaseOffset and the
  /// recurring Standard/Daylight time changes. Absolute-date changes cannot be
  /// expressed as recurring rules (the reason C# does not convert them), so then
  /// only the standard offset is used.
  /// </remarks>
  Location? ToTimeZoneInfo() {
    // MeetingTimeZone.ToTimeZoneInfo throws ArgumentNullException if name is null
    // TimeZoneName is optional, may not show in the response.
    if (StringUtils.IsNullOrEmpty(Name)) {
      return null;
    }

    try {
      return getLocation(Name!);
    } on Exception {
      // Could not find a time zone with that Id in the time zone database.
    } on Error {
      // The time zone database has not been initialized.
    }

    if (BaseOffset == null) {
      return null;
    }

    // MeetingTimeZone offsets are biases: positive for time zones behind UTC.
    final Duration standardOffset = Duration(
      milliseconds: -(BaseOffset!.time + (Standard?.Offset?.time ?? 0)),
    );

    final TimeZoneTransitionTime? toDaylight = _ToTransitionTime(Daylight);
    final TimeZoneTransitionTime? toStandard = _ToTransitionTime(Standard);
    final Duration daylightOffset = Duration(
      milliseconds: -(BaseOffset!.time + (Daylight?.Offset?.time ?? 0)),
    );

    final List<TimeZoneAdjustmentRule> rules =
        toDaylight != null &&
            toStandard != null &&
            daylightOffset != standardOffset
        ? [
            TimeZoneAdjustmentRule(
              null,
              null,
              standardOffset,
              daylightOffset - standardOffset,
              toDaylight,
              toStandard,
            ),
          ]
        : [];

    return TimeZoneRuleConverter.ToLocation(
      Name!,
      TimeZoneRuleSet(standardOffset, rules),
      standardName: Standard?.TimeZoneName ?? "Standard",
      daylightName: Daylight?.TimeZoneName ?? "Daylight",
    );
  }

  /// <summary>
  /// Converts a recurring time change into a transition time, or null.
  /// </summary>
  static TimeZoneTransitionTime? _ToTransitionTime(TimeChange? timeChange) {
    final recurrence = timeChange?.Recurrence;
    if (recurrence == null ||
        recurrence.Month == null ||
        recurrence.DayOfTheWeek == null ||
        recurrence.DayOfTheWeekIndex == null) {
      return null;
    }
    final dayOfTheWeek = recurrence.DayOfTheWeek!;
    if (dayOfTheWeek == DayOfTheWeek.Day ||
        dayOfTheWeek == DayOfTheWeek.Weekday ||
        dayOfTheWeek == DayOfTheWeek.WeekendDay) {
      return null;
    }
    final time = timeChange!.Time;
    return TimeZoneTransitionTime.CreateFloatingDateRule(
      Duration(
        hours: time?.Hours ?? 0,
        minutes: time?.Minutes ?? 0,
        seconds: time?.Seconds ?? 0,
      ),
      recurrence.Month!.index + 1,
      recurrence.DayOfTheWeekIndex!.index + 1,
      EwsUtilities.EwsToSystemDayOfWeek(dayOfTheWeek),
    );
  }

  /// <summary>
  /// Gets or sets the name of the time zone.
  /// </summary>
  String? get Name => _name;

  set Name(String? value) {
    if (CanSetFieldValue(_name, value)) {
      _name = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets the base offset of the time zone from the UTC time zone.
  /// </summary>
  TimeSpan? get BaseOffset => _baseOffset;

  set BaseOffset(TimeSpan? value) {
    if (CanSetFieldValue(_baseOffset, value)) {
      _baseOffset = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets a TimeChange defining when the time changes to Standard Time.
  /// </summary>
  TimeChange? get Standard => _standard;

  set Standard(TimeChange? value) {
    if (CanSetFieldValue(_standard, value)) {
      _standard = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets a TimeChange defining when the time changes to Daylight Saving Time.
  /// </summary>
  TimeChange? get Daylight => _daylight;

  set Daylight(TimeChange? value) {
    if (CanSetFieldValue(_daylight, value)) {
      _daylight = value;
      Changed();
    }
  }
}
