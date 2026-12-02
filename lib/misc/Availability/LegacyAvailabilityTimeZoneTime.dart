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
import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/EwsServiceXmlWriter.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/DayOfTheWeek.dart' as enumerations;
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/Exceptions/ArgumentException.dart';
import 'package:ews/misc/TimeSpan.dart';

/// <summary>
/// Represents a custom time zone time change.
/// </summary>
class LegacyAvailabilityTimeZoneTime extends ComplexProperty {
  TimeSpan _delta = TimeSpan(0);
  int _year = 0;
  int _month = 0;
  int _dayOrder = 0;
  enumerations.DayOfTheWeek _dayOfTheWeek = enumerations.DayOfTheWeek.Sunday;
  TimeSpan _timeOfDay = TimeSpan(0);

  /// <summary>
  /// Initializes a new instance of the <see cref="LegacyAvailabilityTimeZoneTime"/> class.
  /// </summary>
  LegacyAvailabilityTimeZoneTime() : super();

  /// <summary>
  /// Initializes a new instance of the <see cref="LegacyAvailabilityTimeZoneTime"/> class
  /// from an observed transition. Dart has no TimeZoneInfo.TransitionTime, so the transition
  /// is given as the local wall-clock time (before the change) at which it occurs; it is
  /// mapped to a floating rule (the Nth, or last, given week day of the month).
  /// </summary>
  /// <param name="transitionWallTime">The local wall-clock time of the transition (components only).</param>
  /// <param name="delta">The offset used to initialize this instance.</param>
  LegacyAvailabilityTimeZoneTime.withTransition(
    DateTime transitionWallTime,
    TimeSpan delta,
  ) : super() {
    _delta = delta;

    // For floating rules, the mapping is direct.
    _year = 0;
    _month = transitionWallTime.month;
    _dayOfTheWeek = _SystemToEwsDayOfTheWeek(transitionWallTime.weekday);
    final daysInMonth = DateTime.utc(
      transitionWallTime.year,
      transitionWallTime.month + 1,
      0,
    ).day;
    _dayOrder = transitionWallTime.day + 7 > daysInMonth
        ? 5
        : ((transitionWallTime.day - 1) ~/ 7) + 1;
    _timeOfDay = TimeSpan(
      Duration(
        hours: transitionWallTime.hour,
        minutes: transitionWallTime.minute,
        seconds: transitionWallTime.second,
      ).inMilliseconds,
    );
  }

  /// <summary>
  /// Converts this instance to the local wall-clock date and time at which the
  /// transition occurs in the specified year (the Dart counterpart of
  /// TimeZoneInfo.TransitionTime). The returned value is a UTC DateTime whose
  /// components hold the local wall-clock time.
  /// </summary>
  /// <param name="year">The year.</param>
  /// <returns>The wall-clock date and time of the transition.</returns>
  DateTime ToTransitionDateTime(int year) {
    DateTime date;

    if (_year == 0) {
      if (_dayOrder < 1 || _dayOrder > 5) {
        throw ArgumentException("The week of the transition must be 1 to 5.");
      }

      final weekday = _EwsToSystemDayOfWeek(_dayOfTheWeek);
      if (_dayOrder == 5) {
        // Last occurrence of the week day in the month.
        date = DateTime.utc(year, _month + 1, 0);
        while (date.weekday != weekday) {
          date = DateTime.utc(date.year, date.month, date.day - 1);
        }
      } else {
        date = DateTime.utc(year, _month, 1);
        while (date.weekday != weekday) {
          date = DateTime.utc(date.year, date.month, date.day + 1);
        }
        date = DateTime.utc(
          date.year,
          date.month,
          date.day + 7 * (_dayOrder - 1),
        );
      }
    } else {
      // TimeZoneInfo doesn't support an actual year. Fixed date transitions occur at the same
      // date every year.
      date = DateTime.utc(year, _month, _dayOrder);
    }

    return date.add(Duration(milliseconds: _timeOfDay.time));
  }

  /// <summary>
  /// Convert EWS DayOfTheWeek enum to a Dart week day (DateTime.monday..DateTime.sunday).
  /// </summary>
  static int _EwsToSystemDayOfWeek(enumerations.DayOfTheWeek dayOfTheWeek) {
    if (dayOfTheWeek == enumerations.DayOfTheWeek.Day ||
        dayOfTheWeek == enumerations.DayOfTheWeek.Weekday ||
        dayOfTheWeek == enumerations.DayOfTheWeek.WeekendDay) {
      throw ArgumentException(
        "Cannot convert $dayOfTheWeek to System.DayOfWeek enum value",
      );
    }

    return dayOfTheWeek == enumerations.DayOfTheWeek.Sunday
        ? DateTime.sunday
        : dayOfTheWeek.index;
  }

  /// <summary>
  /// Convert a Dart week day to EWS DayOfTheWeek.
  /// </summary>
  static enumerations.DayOfTheWeek _SystemToEwsDayOfTheWeek(int weekday) {
    return enumerations.DayOfTheWeek.values[weekday % 7];
  }

  /// <summary>
  /// Tries to read element from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <returns>True if element was read.</returns>
  @override
  Future<bool> TryReadElementFromXml(EwsServiceXmlReader reader) async {
    switch (reader.LocalName) {
      case XmlElementNames.Bias:
        _delta = TimeSpan.fromUnitAndValue(
          TimeSpan.MINUTES,
          (await reader.ReadElementValue<int>())!,
        );
        return true;
      case XmlElementNames.Time:
        _timeOfDay = TimeSpan.parse((await reader.ReadElementValue<String>())!);
        return true;
      case XmlElementNames.DayOrder:
        _dayOrder = (await reader.ReadElementValue<int>())!;
        return true;
      case XmlElementNames.DayOfWeek:
        _dayOfTheWeek =
            (await reader.ReadElementValue<enumerations.DayOfTheWeek>())!;
        return true;
      case XmlElementNames.Month:
        _month = (await reader.ReadElementValue<int>())!;
        return true;
      case XmlElementNames.Year:
        _year = (await reader.ReadElementValue<int>())!;
        return true;
      default:
        return false;
    }
  }

  /// <summary>
  /// Writes the elements to XML.
  /// </summary>
  /// <param name="writer">The writer.</param>
  @override
  void WriteElementsToXml(EwsServiceXmlWriter writer) {
    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.Bias,
      _delta.getTotalMinutes().toInt(),
    );

    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.Time,
      TimeSpanToXSTime(_timeOfDay),
    );

    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.DayOrder,
      _dayOrder,
    );

    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.Month,
      _month,
    );

    // Only write DayOfWeek if this is a recurring time change
    if (Year == 0) {
      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.DayOfWeek,
        _dayOfTheWeek,
      );
    }

    // Only emit year if it's non zero, otherwise AS returns "Request is invalid"
    if (Year != 0) {
      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.Year,
        Year,
      );
    }
  }

  /// <summary>
  /// Converts the specified time span to its XSD representation (HH:mm:ss).
  /// </summary>
  /// <param name="timeSpan">The time span.</param>
  /// <returns>XSD time representation.</returns>
  static String TimeSpanToXSTime(TimeSpan timeSpan) {
    final duration = Duration(milliseconds: timeSpan.time);
    String twoDigits(int value) => value.toString().padLeft(2, '0');
    return "${twoDigits(duration.inHours)}:"
        "${twoDigits(duration.inMinutes % 60)}:"
        "${twoDigits(duration.inSeconds % 60)}";
  }

  /// <summary>
  /// Gets if current time presents DST transition time
  /// </summary>
  bool get HasTransitionTime => _month >= 1 && _month <= 12;

  /// <summary>
  /// Gets or sets the delta.
  /// </summary>
  TimeSpan get Delta => _delta;

  set Delta(TimeSpan value) => _delta = value;

  /// <summary>
  /// Gets or sets the time of day.
  /// </summary>
  TimeSpan get TimeOfDay => _timeOfDay;

  set TimeOfDay(TimeSpan value) => _timeOfDay = value;

  /// <summary>
  /// Gets or sets a value that represents:
  /// - The day of the month when Year is non zero,
  /// - The index of the week in the month if Year is equal to zero.
  /// </summary>
  int get DayOrder => _dayOrder;

  set DayOrder(int value) => _dayOrder = value;

  /// <summary>
  /// Gets or sets the month.
  /// </summary>
  int get Month => _month;

  set Month(int value) => _month = value;

  /// <summary>
  /// Gets or sets the day of the week.
  /// </summary>
  enumerations.DayOfTheWeek get DayOfTheWeek => _dayOfTheWeek;

  set DayOfTheWeek(enumerations.DayOfTheWeek value) => _dayOfTheWeek = value;

  /// <summary>
  /// Gets or sets the year. If Year is 0, the time change occurs every year according to a recurring pattern;
  /// otherwise, the time change occurs at the date specified by Day, Month, Year.
  /// </summary>
  int get Year => _year;

  set Year(int value) => _year = value;
}
