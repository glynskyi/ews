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
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/Exceptions/ServiceValidationException.dart';

/// <summary>
/// Represents the date and time range within which messages have been received.
/// </summary>
class RulePredicateDateRange extends ComplexProperty {
  /// <summary>
  /// The start DateTime.
  /// </summary>
  /* private */
  DateTime? start;

  /// <summary>
  /// The end DateTime.
  /// </summary>
  /* private */
  DateTime? end;

  /// <summary>
  /// Initializes a new instance of the <see cref="RulePredicateDateRange"/> class.
  /// </summary>
  RulePredicateDateRange() : super();

  /// <summary>
  /// Gets or sets the range start date and time. If Start is set to null, no
  /// start date applies.
  /// </summary>
  DateTime? get Start => start;

  set Start(DateTime? value) {
    if (CanSetFieldValue(start, value)) {
      start = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets the range end date and time. If End is set to null, no end
  /// date applies.
  /// </summary>
  DateTime? get End => end;

  set End(DateTime? value) {
    if (CanSetFieldValue(end, value)) {
      end = value;
      Changed();
    }
  }

  /// <summary>
  /// Tries to read element from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <returns>True if element was read.</returns>
  @override
  Future<bool> TryReadElementFromXml(EwsServiceXmlReader reader) async {
    switch (reader.LocalName) {
      case XmlElementNames.StartDateTime:
        start = await reader.ReadElementValueAsDateTime();
        return true;
      case XmlElementNames.EndDateTime:
        end = await reader.ReadElementValueAsDateTime();
        return true;
      default:
        return false;
    }
  }

  /// <summary>
  /// Writes elements to XML.
  /// </summary>
  /// <param name="writer">The writer.</param>
  @override
  void WriteElementsToXml(EwsServiceXmlWriter writer) {
    if (Start != null) {
      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.StartDateTime,
        Start,
      );
    }
    if (End != null) {
      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.EndDateTime,
        End,
      );
    }
  }

  /// <summary>
  /// Validates this instance.
  /// </summary>
  @override
  void InternalValidate() {
    super.InternalValidate();
    if (start != null && end != null && start!.isAfter(end!)) {
      throw ServiceValidationException(
        "Start date time cannot be bigger than end date time.",
      );
    }
  }
}
