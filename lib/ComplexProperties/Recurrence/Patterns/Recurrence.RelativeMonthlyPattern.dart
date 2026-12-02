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

import 'package:ews/ComplexProperties/Recurrence/Patterns/Recurrence.IntervalPattern.dart';
import 'package:ews/ComplexProperties/Recurrence/Patterns/Recurrence.dart';
import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/EwsServiceXmlWriter.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/DayOfTheWeek.dart' as enumerations;
import 'package:ews/Enumerations/DayOfTheWeekIndex.dart' as enumerations;
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/Exceptions/ServiceValidationException.dart';

/// <summary>
/// Represents a recurrence pattern where each occurrence happens on a relative day a specific number of months
/// after the previous one.
/// </summary>
class RelativeMonthlyPattern extends IntervalPattern {
  enumerations.DayOfTheWeek? _dayOfTheWeek;

  enumerations.DayOfTheWeekIndex? _dayOfTheWeekIndex;

  /// <summary>
  /// Initializes a new instance of the <see cref="RelativeMonthlyPattern"/> class.
  /// </summary>
  RelativeMonthlyPattern() : super();

  /// <summary>
  /// Initializes a new instance of the <see cref="RelativeMonthlyPattern"/> class.
  /// </summary>
  /// <param name="startDate">The date and time when the recurrence starts.</param>
  /// <param name="interval">The number of months between each occurrence.</param>
  /// <param name="dayOfTheWeek">The day of the week each occurrence happens.</param>
  /// <param name="dayOfTheWeekIndex">The relative position of the day within the month.</param>
  RelativeMonthlyPattern.withStartDateAndIntervalAndDayOfTheWeek(
    super.startDate,
    super.interval,
    enumerations.DayOfTheWeek dayOfTheWeek,
    enumerations.DayOfTheWeekIndex dayOfTheWeekIndex,
  ) : super.withStartDateAndInterval() {
    DayOfTheWeek = dayOfTheWeek;
    DayOfTheWeekIndex = dayOfTheWeekIndex;
  }

  /// <summary>
  /// Gets the name of the XML element.
  /// </summary>
  /// <value>The name of the XML element.</value>
  @override
  String get XmlElementName => XmlElementNames.RelativeMonthlyRecurrence;

  /// <summary>
  /// Write properties to XML.
  /// </summary>
  /// <param name="writer">The writer.</param>
  @override
  void InternalWritePropertiesToXml(EwsServiceXmlWriter writer) {
    super.InternalWritePropertiesToXml(writer);

    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.DaysOfWeek,
      DayOfTheWeek,
    );

    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.DayOfWeekIndex,
      DayOfTheWeekIndex,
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
        case XmlElementNames.DaysOfWeek:
          _dayOfTheWeek =
              await reader.ReadElementValue<enumerations.DayOfTheWeek>();
          return true;
        case XmlElementNames.DayOfWeekIndex:
          _dayOfTheWeekIndex =
              await reader.ReadElementValue<enumerations.DayOfTheWeekIndex>();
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

    if (_dayOfTheWeek == null) {
      throw ServiceValidationException(
        "Strings.DayOfTheWeekMustBeSpecifiedForRecurrencePattern",
      );
    }

    if (_dayOfTheWeekIndex == null) {
      throw ServiceValidationException(
        "Strings.DayOfWeekIndexMustBeSpecifiedForRecurrencePattern",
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
    RelativeMonthlyPattern otherRelativeMonthlyPattern =
        otherRecurrence as RelativeMonthlyPattern;
    return _dayOfTheWeek == otherRelativeMonthlyPattern._dayOfTheWeek &&
        _dayOfTheWeekIndex == otherRelativeMonthlyPattern._dayOfTheWeekIndex;
  }

  /// <summary>
  /// Gets or sets the relative position of the day specified in DayOfTheWeek within the month.
  /// </summary>
  enumerations.DayOfTheWeekIndex get DayOfTheWeekIndex =>
      GetFieldValueOrThrowIfNull<enumerations.DayOfTheWeekIndex?>(
        _dayOfTheWeekIndex,
        "DayOfTheWeekIndex",
      )!;

  set DayOfTheWeekIndex(enumerations.DayOfTheWeekIndex value) {
    if (CanSetFieldValue(_dayOfTheWeekIndex, value)) {
      _dayOfTheWeekIndex = value;
      Changed();
    }
  }

  /// <summary>
  /// The day of the week when each occurrence happens.
  /// </summary>
  enumerations.DayOfTheWeek get DayOfTheWeek =>
      GetFieldValueOrThrowIfNull<enumerations.DayOfTheWeek?>(
        _dayOfTheWeek,
        "DayOfTheWeek",
      )!;

  set DayOfTheWeek(enumerations.DayOfTheWeek value) {
    if (CanSetFieldValue(_dayOfTheWeek, value)) {
      _dayOfTheWeek = value;
      Changed();
    }
  }
}
