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
/// Represents the minimum and maximum size of a message.
/// </summary>
class RulePredicateSizeRange extends ComplexProperty {
  /// <summary>
  /// Minimum Size.
  /// </summary>
  /* private */
  int? minimumSize;

  /// <summary>
  /// Mamixmum Size.
  /// </summary>
  /* private */
  int? maximumSize;

  /// <summary>
  /// Initializes a new instance of the <see cref="RulePredicateSizeRange"/> class.
  /// </summary>
  RulePredicateSizeRange() : super();

  /// <summary>
  /// Gets or sets the minimum size, in kilobytes. If MinimumSize is set to
  /// null, no minimum size applies.
  /// </summary>
  int? get MinimumSize => minimumSize;

  set MinimumSize(int? value) {
    if (CanSetFieldValue(minimumSize, value)) {
      minimumSize = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets the maximum size, in kilobytes. If MaximumSize is set to
  /// null, no maximum size applies.
  /// </summary>
  int? get MaximumSize => maximumSize;

  set MaximumSize(int? value) {
    if (CanSetFieldValue(maximumSize, value)) {
      maximumSize = value;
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
      case XmlElementNames.MinimumSize:
        minimumSize = await reader.ReadElementValue<int>();
        return true;
      case XmlElementNames.MaximumSize:
        maximumSize = await reader.ReadElementValue<int>();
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
    if (MinimumSize != null) {
      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.MinimumSize,
        MinimumSize,
      );
    }
    if (MaximumSize != null) {
      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.MaximumSize,
        MaximumSize,
      );
    }
  }

  /// <summary>
  /// Validates this instance.
  /// </summary>
  @override
  void InternalValidate() {
    super.InternalValidate();
    if (minimumSize != null &&
        maximumSize != null &&
        minimumSize! > maximumSize!) {
      throw ServiceValidationException(
        "MinimumSize cannot be larger than MaximumSize.",
      );
    }
  }
}
