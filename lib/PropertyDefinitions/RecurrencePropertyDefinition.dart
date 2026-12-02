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

import 'dart:core';
import 'dart:core' as core;

import 'package:ews/ComplexProperties/Recurrence/Patterns/Recurrence.DailyPattern.dart';
import 'package:ews/ComplexProperties/Recurrence/Patterns/Recurrence.DailyRegenerationPattern.dart';
import 'package:ews/ComplexProperties/Recurrence/Patterns/Recurrence.MonthlyPattern.dart';
import 'package:ews/ComplexProperties/Recurrence/Patterns/Recurrence.MonthlyRegenerationPattern.dart';
import 'package:ews/ComplexProperties/Recurrence/Patterns/Recurrence.RelativeMonthlyPattern.dart';
import 'package:ews/ComplexProperties/Recurrence/Patterns/Recurrence.RelativeYearlyPattern.dart';
import 'package:ews/ComplexProperties/Recurrence/Patterns/Recurrence.WeeklyPattern.dart';
import 'package:ews/ComplexProperties/Recurrence/Patterns/Recurrence.WeeklyRegenerationPattern.dart';
import 'package:ews/ComplexProperties/Recurrence/Patterns/Recurrence.YearlyPattern.dart';
import 'package:ews/ComplexProperties/Recurrence/Patterns/Recurrence.YearlyRegenerationPattern.dart';
import 'package:ews/ComplexProperties/Recurrence/Patterns/Recurrence.dart';
import 'package:ews/ComplexProperties/Recurrence/Ranges/EndDateRecurrenceRange.dart';
import 'package:ews/ComplexProperties/Recurrence/Ranges/NoEndRecurrenceRange.dart';
import 'package:ews/ComplexProperties/Recurrence/Ranges/NumberedRecurrenceRange.dart';
import 'package:ews/ComplexProperties/Recurrence/Ranges/RecurrenceRange.dart';
import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/EwsServiceXmlWriter.dart';
import 'package:ews/Core/PropertyBag.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/Exceptions/ServiceXmlDeserializationException.dart';
import 'package:ews/PropertyDefinitions/PropertyDefinition.dart';
import 'package:ews/Xml/XmlNodeType.dart';

/// <summary>
/// Represenrs recurrence property definition.
/// </summary>
class RecurrencePropertyDefinition extends PropertyDefinition {
  /// <summary>
  /// Initializes a new instance of the <see cref="RecurrencePropertyDefinition"/> class.
  /// </summary>
  /// <param name="xmlElementName">Name of the XML element.</param>
  /// <param name="uri">The URI.</param>
  /// <param name="flags">The flags.</param>
  /// <param name="version">The version.</param>
  RecurrencePropertyDefinition(
    super.xmlElementName,
    super.uri,
    super.flags,
    super.version,
  ) : super.withUriAndFlags();

  /// <summary>
  /// Loads from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <param name="propertyBag">The property bag.</param>
  @override
  Future<void> LoadPropertyValueFromXml(
    EwsServiceXmlReader reader,
    PropertyBag propertyBag,
  ) async {
    reader.EnsureCurrentNodeIsStartElementWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.Recurrence,
    );

    Recurrence? recurrence;

    await reader.Read(
      nodeType: XmlNodeType.Element,
    ); // This is the pattern element

    recurrence = GetRecurrenceFromString(reader.LocalName);

    await recurrence.LoadFromXml(reader, reader.LocalName);

    await reader.Read(
      nodeType: XmlNodeType.Element,
    ); // This is the range element

    RecurrenceRange range = GetRecurrenceRange(reader.LocalName);

    await range.LoadFromXml(reader, reader.LocalName);
    range.SetupRecurrence(recurrence);

    await reader.ReadEndElementIfNecessary(
      XmlNamespace.Types,
      XmlElementNames.Recurrence,
    );

    propertyBag[this] = recurrence;
  }

  /// <summary>
  /// Gets the recurrence range.
  /// </summary>
  /// <param name="recurrenceRangeString">The recurrence range string.</param>
  /// <returns></returns>
  /* private */
  static RecurrenceRange GetRecurrenceRange(String recurrenceRangeString) {
    RecurrenceRange range;

    switch (recurrenceRangeString) {
      case XmlElementNames.NoEndRecurrence:
        range = NoEndRecurrenceRange();
        break;
      case XmlElementNames.EndDateRecurrence:
        range = EndDateRecurrenceRange();
        break;
      case XmlElementNames.NumberedRecurrence:
        range = NumberedRecurrenceRange();
        break;
      default:
        throw ServiceXmlDeserializationException(
          "InvalidRecurrenceRange($recurrenceRangeString)",
        );
    }
    return range;
  }

  /// <summary>
  /// Gets the recurrence from string.
  /// </summary>
  /// <param name="recurranceString">The recurrance string.</param>
  /// <returns></returns>
  /* private */
  Recurrence GetRecurrenceFromString(String recurranceString) {
    Recurrence recurrence;

    switch (recurranceString) {
      case XmlElementNames.RelativeYearlyRecurrence:
        recurrence = RelativeYearlyPattern();
        break;
      case XmlElementNames.AbsoluteYearlyRecurrence:
        recurrence = YearlyPattern();
        break;
      case XmlElementNames.RelativeMonthlyRecurrence:
        recurrence = RelativeMonthlyPattern();
        break;
      case XmlElementNames.AbsoluteMonthlyRecurrence:
        recurrence = MonthlyPattern();
        break;
      case XmlElementNames.DailyRecurrence:
        recurrence = DailyPattern();
        break;
      case XmlElementNames.DailyRegeneration:
        recurrence = DailyRegenerationPattern();
        break;
      case XmlElementNames.WeeklyRecurrence:
        recurrence = WeeklyPattern();
        break;
      case XmlElementNames.WeeklyRegeneration:
        recurrence = WeeklyRegenerationPattern();
        break;
      case XmlElementNames.MonthlyRegeneration:
        recurrence = MonthlyRegenerationPattern();
        break;
      case XmlElementNames.YearlyRegeneration:
        recurrence = YearlyRegenerationPattern();
        break;
      default:
        throw ServiceXmlDeserializationException(
          "InvalidRecurrencePattern($recurranceString)",
        );
    }
    return recurrence;
  }

  /// <summary>
  /// Writes to XML.
  /// </summary>
  /// <param name="writer">The writer.</param>
  /// <param name="propertyBag">The property bag.</param>
  /// <param name="isUpdateOperation">Indicates whether the context is an update operation.</param>
  @override
  void WritePropertyValueToXml(
    EwsServiceXmlWriter writer,
    PropertyBag propertyBag,
    bool isUpdateOperation,
  ) {
    Recurrence? value = propertyBag[this] as Recurrence?;

    if (value != null) {
      value.WriteToXml(writer, XmlElementNames.Recurrence);
    }
  }

  /// <summary>
  /// Gets the property type.
  /// </summary>
  @override
  core.Type get Type => Recurrence;
}
