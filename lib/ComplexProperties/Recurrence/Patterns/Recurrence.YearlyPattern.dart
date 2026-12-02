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

import 'package:ews/ComplexProperties/Recurrence/Patterns/Recurrence.dart';
import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/EwsServiceXmlWriter.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/Month.dart' as enumerations;
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/Exceptions/ServiceValidationException.dart';
import 'package:timezone/standalone.dart';

/// <summary>
/// Represents a recurrence pattern where each occurrence happens on a specific day every year.
/// </summary>
class YearlyPattern extends Recurrence {
  enumerations.Month? _month;

  int? _dayOfMonth;

  /// <summary>
  /// Initializes a new instance of the <see cref="YearlyPattern"/> class.
  /// </summary>
  YearlyPattern() : super();

  /// <summary>
  /// Initializes a new instance of the <see cref="YearlyPattern"/> class.
  /// </summary>
  /// <param name="startDate">The date and time when the recurrence starts.</param>
  /// <param name="month">The month of the year each occurrence happens.</param>
  /// <param name="dayOfMonth">The day of the month each occurrence happens.</param>
  YearlyPattern.withStartDateAndMonthAndDayOfMonth(
    TZDateTime super.startDate,
    enumerations.Month month,
    int dayOfMonth,
  ) : super.withStartDate() {
    Month = month;
    DayOfMonth = dayOfMonth;
  }

  /// <summary>
  /// Gets the name of the XML element.
  /// </summary>
  /// <value>The name of the XML element.</value>
  @override
  String get XmlElementName => XmlElementNames.AbsoluteYearlyRecurrence;

  /// <summary>
  /// Write properties to XML.
  /// </summary>
  /// <param name="writer">The writer.</param>
  @override
  void InternalWritePropertiesToXml(EwsServiceXmlWriter writer) {
    super.InternalWritePropertiesToXml(writer);

    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.DayOfMonth,
      DayOfMonth,
    );

    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.Month,
      Month,
    );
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
        case XmlElementNames.DayOfMonth:
          _dayOfMonth = await reader.ReadElementValue<int>();
          return true;
        case XmlElementNames.Month:
          _month = await reader.ReadElementValue<enumerations.Month>();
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

    if (_month == null) {
      throw ServiceValidationException(
        "Strings.MonthMustBeSpecifiedForRecurrencePattern",
      );
    }

    if (_dayOfMonth == null) {
      throw ServiceValidationException(
        "Strings.DayOfMonthMustBeSpecifiedForRecurrencePattern",
      );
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
    YearlyPattern otherYearlyPattern = otherRecurrence as YearlyPattern;
    return _month == otherYearlyPattern._month &&
        _dayOfMonth == otherYearlyPattern._dayOfMonth;
  }

  /// <summary>
  /// Gets or sets the month of the year when each occurrence happens.
  /// </summary>
  enumerations.Month get Month =>
      GetFieldValueOrThrowIfNull<enumerations.Month?>(_month, "Month")!;

  set Month(enumerations.Month value) {
    if (CanSetFieldValue(_month, value)) {
      _month = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets the day of the month when each occurrence happens. DayOfMonth must be between 1 and 31.
  /// </summary>
  int get DayOfMonth =>
      GetFieldValueOrThrowIfNull<int?>(_dayOfMonth, "DayOfMonth")!;

  set DayOfMonth(int value) {
    if (value < 1 || value > 31) {
      throw RangeError("DayOfMonth Strings.DayOfMonthMustBeBetween1And31");
    }

    if (CanSetFieldValue(_dayOfMonth, value)) {
      _dayOfMonth = value;
      Changed();
    }
  }
}
