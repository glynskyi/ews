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
import 'package:ews/ComplexProperties/Recurrence/DayOfTheWeekCollection.dart';
import 'package:ews/ComplexProperties/Recurrence/Patterns/Recurrence.IntervalPattern.dart';
import 'package:ews/ComplexProperties/Recurrence/Patterns/Recurrence.dart';
import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/EwsServiceXmlWriter.dart';
import 'package:ews/Core/EwsUtilities.dart';
import 'package:ews/Core/ExchangeService.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/DayOfTheWeek.dart';
import 'package:ews/Enumerations/ExchangeVersion.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/Exceptions/ServiceValidationException.dart';

/// <summary>
/// Represents a recurrence pattern where each occurrence happens on specific days a specific number of weeks after the previous one.
/// </summary>
class WeeklyPattern extends IntervalPattern {
  final DayOfTheWeekCollection _daysOfTheWeek = DayOfTheWeekCollection();

  /// <remarks>
  /// C# uses System.DayOfWeek here; Dart has no such enum, so the matching
  /// Sunday..Saturday values of <see cref="DayOfTheWeek"/> are used instead.
  /// </remarks>
  DayOfTheWeek? _firstDayOfWeek;

  /// <summary>
  /// Initializes a new instance of the <see cref="WeeklyPattern"/> class.
  /// </summary>
  WeeklyPattern() : super() {
    _daysOfTheWeek.addOnChangeEvent(_DaysOfTheWeekChanged);
  }

  /// <summary>
  /// Initializes a new instance of the <see cref="WeeklyPattern"/> class.
  /// </summary>
  /// <param name="startDate">The date and time when the recurrence starts.</param>
  /// <param name="interval">The number of weeks between each occurrence.</param>
  /// <param name="daysOfTheWeek">The days of the week when occurrences happen.</param>
  WeeklyPattern.withStartDateAndIntervalAndDaysOfTheWeek(
    super.startDate,
    super.interval,
    List<DayOfTheWeek> daysOfTheWeek,
  ) : super.withStartDateAndInterval() {
    _daysOfTheWeek.AddRange(daysOfTheWeek);
    _daysOfTheWeek.addOnChangeEvent(_DaysOfTheWeekChanged);
  }

  /// <summary>
  /// Change event handler.
  /// </summary>
  /// <param name="complexProperty">The complex property.</param>
  void _DaysOfTheWeekChanged(ComplexProperty complexProperty) {
    Changed();
  }

  /// <summary>
  /// Gets the name of the XML element.
  /// </summary>
  /// <value>The name of the XML element.</value>
  @override
  String get XmlElementName => XmlElementNames.WeeklyRecurrence;

  /// <summary>
  /// Write properties to XML.
  /// </summary>
  /// <param name="writer">The writer.</param>
  @override
  void InternalWritePropertiesToXml(EwsServiceXmlWriter writer) {
    super.InternalWritePropertiesToXml(writer);

    DaysOfTheWeek.WriteToXml(writer, XmlElementNames.DaysOfWeek);

    if (_firstDayOfWeek != null) {
      //  We only allow the "FirstDayOfWeek" parameter for the Exchange2010_SP1 schema
      //  version.
      //
      EwsUtilities.ValidatePropertyVersion(
        writer.Service as ExchangeService,
        ExchangeVersion.Exchange2010_SP1,
        "FirstDayOfWeek",
      );

      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.FirstDayOfWeek,
        _firstDayOfWeek,
      );
    }
  }

  /// <summary>
  /// Tries to read element from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <returns>True if appropriate element was read.</returns>
  @override
  Future<bool> TryReadElementFromXml(EwsServiceXmlReader reader) async {
    if (await super.TryReadElementFromXml(reader)) {
      return true;
    } else {
      switch (reader.LocalName) {
        case XmlElementNames.DaysOfWeek:
          await DaysOfTheWeek.LoadFromXml(reader, reader.LocalName);
          return true;
        case XmlElementNames.FirstDayOfWeek:
          FirstDayOfWeek =
              (await reader.ReadElementValueWithNamespace<DayOfTheWeek>(
                XmlNamespace.Types,
                XmlElementNames.FirstDayOfWeek,
              ))!;
          return true;
        default:
          return false;
      }
    }
  }

  /// <summary>
  /// Validates this instance.
  /// </summary>
  @override
  void InternalValidate() {
    super.InternalValidate();

    if (DaysOfTheWeek.Count == 0) {
      throw ServiceValidationException("Strings.DaysOfTheWeekNotSpecified");
    }
  }

  /// <summary>
  /// Checks if two recurrence objects are identical.
  /// </summary>
  /// <param name="otherRecurrence">The recurrence to compare this one to.</param>
  /// <returns>true if the two recurrences are identical, false otherwise.</returns>
  @override
  bool IsSame(Recurrence otherRecurrence) {
    // The base check compares runtime types, so the cast below is safe.
    if (!super.IsSame(otherRecurrence)) {
      return false;
    }
    WeeklyPattern otherWeeklyPattern = otherRecurrence as WeeklyPattern;
    return _daysOfTheWeek.ToStringWithSeparator(",") ==
            otherWeeklyPattern._daysOfTheWeek.ToStringWithSeparator(",") &&
        _firstDayOfWeek == otherWeeklyPattern._firstDayOfWeek;
  }

  /// <summary>
  /// Gets the list of the days of the week when occurrences happen.
  /// </summary>
  DayOfTheWeekCollection get DaysOfTheWeek => _daysOfTheWeek;

  /// <summary>
  /// Gets or sets the first day of the week for this recurrence.
  /// </summary>
  DayOfTheWeek get FirstDayOfWeek => GetFieldValueOrThrowIfNull<DayOfTheWeek?>(
    _firstDayOfWeek,
    "FirstDayOfWeek",
  )!;

  set FirstDayOfWeek(DayOfTheWeek value) {
    if (CanSetFieldValue(_firstDayOfWeek, value)) {
      _firstDayOfWeek = value;
      Changed();
    }
  }
}
