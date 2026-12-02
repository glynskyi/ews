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
import 'package:ews/Core/EwsUtilities.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/DayOfTheWeek.dart';
import 'package:ews/Exceptions/ArgumentException.dart';
import 'package:ews/misc/TimeSpan.dart';

/// <summary>
/// Represents a working period.
/// </summary>
class WorkingPeriod extends ComplexProperty {
  final List<DayOfTheWeek> _daysOfWeek = <DayOfTheWeek>[];
  TimeSpan _startTime = TimeSpan(0);
  TimeSpan _endTime = TimeSpan(0);

  /// <summary>
  /// Initializes a new instance of the <see cref="WorkingPeriod"/> class.
  /// </summary>
  WorkingPeriod() : super();

  /// <summary>
  /// Tries to read element from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <returns>True if appropriate element was read.</returns>
  @override
  Future<bool> TryReadElementFromXml(EwsServiceXmlReader reader) async {
    switch (reader.LocalName) {
      case XmlElementNames.DayOfWeek:
        _ParseEnumValueList(
          _daysOfWeek,
          (await reader.ReadElementValue<String>()) ?? "",
          ' ',
        );
        return true;
      case XmlElementNames.StartTimeInMinutes:
        _startTime = TimeSpan.fromUnitAndValue(
          TimeSpan.MINUTES,
          (await reader.ReadElementValue<int>())!,
        );
        return true;
      case XmlElementNames.EndTimeInMinutes:
        _endTime = TimeSpan.fromUnitAndValue(
          TimeSpan.MINUTES,
          (await reader.ReadElementValue<int>())!,
        );
        return true;
      default:
        return false;
    }
  }

  /// <summary>
  /// Parses an enum value list.
  /// </summary>
  /// <param name="list">The list.</param>
  /// <param name="value">The value.</param>
  /// <param name="separator">The separator.</param>
  static void _ParseEnumValueList(
    List<DayOfTheWeek> list,
    String value,
    String separator,
  ) {
    for (String enumValue in value.split(separator)) {
      if (enumValue.isEmpty) {
        continue;
      }

      DayOfTheWeek? day = EwsUtilities.Parse<DayOfTheWeek>(enumValue);
      if (day == null) {
        throw ArgumentException(
          "Requested value '$enumValue' was not found in DayOfTheWeek.",
        );
      }

      list.add(day);
    }
  }

  /// <summary>
  /// Gets a collection of work days.
  /// </summary>
  List<DayOfTheWeek> get DaysOfWeek => _daysOfWeek;

  /// <summary>
  /// Gets the start time of the period.
  /// </summary>
  TimeSpan get StartTime => _startTime;

  /// <summary>
  /// Gets the end time of the period.
  /// </summary>
  TimeSpan get EndTime => _endTime;
}
