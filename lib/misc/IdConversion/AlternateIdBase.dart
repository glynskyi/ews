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

import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/EwsServiceXmlWriter.dart';
import 'package:ews/Core/XmlAttributeNames.dart';
import 'package:ews/Enumerations/IdFormat.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/Interfaces/ISelfValidate.dart';

/// <summary>
/// Represents the base class for Id expressed in a specific format.
/// </summary>
abstract class AlternateIdBase implements ISelfValidate {
  /// <summary>
  /// Initializes a new instance of the <see cref="AlternateIdBase"/> class.
  /// </summary>
  AlternateIdBase();

  /// <summary>
  /// Initializes a new instance of the <see cref="AlternateIdBase"/> class.
  /// </summary>
  /// <param name="format">The format.</param>
  AlternateIdBase.withFormat(this.Format);

  /// <summary>
  /// Gets or sets the format in which the Id in expressed.
  /// </summary>
  IdFormat Format = IdFormat.EwsLegacyId;

  /// <summary>
  /// Gets the name of the XML element.
  /// </summary>
  /// <returns>XML element name.</returns>
  String GetXmlElementName();

  /// <summary>
  /// Writes the attributes to XML.
  /// </summary>
  /// <param name="writer">The writer.</param>
  void WriteAttributesToXml(EwsServiceXmlWriter writer) {
    writer.WriteAttributeValue(XmlAttributeNames.Format, Format);
  }

  /// <summary>
  /// Loads the attributes from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  void LoadAttributesFromXml(EwsServiceXmlReader reader) {
    Format =
        reader.ReadAttributeValue<IdFormat>(XmlAttributeNames.Format) ??
        IdFormat.EwsLegacyId;
  }

  /// <summary>
  /// Writes to XML.
  /// </summary>
  /// <param name="writer">The writer.</param>
  void WriteToXml(EwsServiceXmlWriter writer) {
    writer.WriteStartElement(XmlNamespace.Types, GetXmlElementName());

    WriteAttributesToXml(writer);

    writer.WriteEndElement(); // this.GetXmlElementName()
  }

  /// <summary>
  /// Validate this instance.
  /// </summary>
  void InternalValidate() {}

  /// <summary>
  /// Validates this instance.
  /// </summary>
  @override
  void Validate() {
    InternalValidate();
  }
}
