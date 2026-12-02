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
import 'package:ews/Core/XmlAttributeNames.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/BodyType.dart' as enumerations;
import 'package:ews/misc/StringUtils.dart';

/// <summary>
/// Represents the normalized body of an item - the HTML fragment representation of the body.
/// </summary>
class NormalizedBody extends ComplexProperty {
  enumerations.BodyType? _bodyType;

  String? _text;

  bool _isTruncated = false;

  /// <summary>
  /// Initializes a new instance of the <see cref="NormalizedBody"/> class.
  /// </summary>
  NormalizedBody();

  /// <summary>
  /// Defines an implicit conversion of NormalizedBody into a string.
  /// </summary>
  /// <param name="messageBody">The NormalizedBody to convert to a string.</param>
  /// <returns>A string containing the text of the UniqueBody.</returns>
  // static implicit operator string(NormalizedBody messageBody)
  // Dart has no implicit conversions; use Text or toString() instead.

  /// <summary>
  /// Reads attributes from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  @override
  void ReadAttributesFromXml(EwsServiceXmlReader reader) {
    _bodyType = reader.ReadAttributeValue<enumerations.BodyType>(
      XmlAttributeNames.BodyType,
    );

    String? attributeValue = reader.ReadAttributeValue<String>(
      XmlAttributeNames.IsTruncated,
    );
    if (!StringUtils.IsNullOrEmpty(attributeValue)) {
      _isTruncated = attributeValue!.toLowerCase() == 'true';
    }
  }

  /// <summary>
  /// Reads text value from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  @override
  Future<void> ReadTextValueFromXml(EwsServiceXmlReader reader) async {
    _text = await reader.ReadValue<String>();
  }

  /// <summary>
  /// Writes attributes to XML.
  /// </summary>
  /// <param name="writer">The writer.</param>
  @override
  void WriteAttributesToXml(EwsServiceXmlWriter writer) {
    writer.WriteAttributeValue(XmlAttributeNames.BodyType, BodyType);
  }

  /// <summary>
  /// Writes elements to XML.
  /// </summary>
  /// <param name="writer">The writer.</param>
  @override
  void WriteElementsToXml(EwsServiceXmlWriter writer) {
    if (!StringUtils.IsNullOrEmpty(Text)) {
      writer.WriteValue(Text, XmlElementNames.NormalizedBody);
    }
  }

  /// <summary>
  /// Gets the type of the normalized body's text.
  /// </summary>
  enumerations.BodyType? get BodyType => _bodyType;

  set BodyType(enumerations.BodyType? value) => _bodyType = value;

  /// <summary>
  /// Gets the text of the normalized body.
  /// </summary>
  String? get Text => _text;

  set Text(String? value) => _text = value;

  /// <summary>
  /// Gets whether the body is truncated.
  /// </summary>
  bool get IsTruncated => _isTruncated;

  set IsTruncated(bool value) => _isTruncated = value;

  /// <summary>
  /// Returns a <see cref="T:System.String"/> that represents the current <see cref="T:System.Object"/>.
  /// </summary>
  /// <returns>
  /// A <see cref="T:System.String"/> that represents the current <see cref="T:System.Object"/>.
  /// </returns>
  @override
  String toString() {
    return (Text == null) ? "" : Text!;
  }
}
