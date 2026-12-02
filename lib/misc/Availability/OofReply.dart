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
import 'package:ews/Core/EwsUtilities.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:intl/intl.dart';

/// <summary>
/// Represents an Out of Office response.
/// </summary>
class OofReply {
  String? _culture = Intl.getCurrentLocale().replaceAll('_', '-');
  String? _message;

  /// <summary>
  /// Writes an empty OofReply to XML.
  /// </summary>
  /// <param name="writer">The writer.</param>
  /// <param name="xmlElementName">Name of the XML element.</param>
  static void WriteEmptyReplyToXml(
    EwsServiceXmlWriter writer,
    String xmlElementName,
  ) {
    writer.WriteStartElement(XmlNamespace.Types, xmlElementName);
    writer.WriteEndElement(); // xmlElementName
  }

  /// <summary>
  /// Initializes a new instance of the <see cref="OofReply"/> class.
  /// </summary>
  OofReply();

  /// <summary>
  /// Initializes a new instance of the <see cref="OofReply"/> class.
  /// </summary>
  /// <param name="message">The reply message.</param>
  OofReply.withMessage(String? message) : _message = message;

  /// <summary>
  /// Defines an implicit conversion between OofReply and string.
  /// </summary>
  /// <param name="oofReply">The OofReply to convert into a string.</param>
  /// <returns>A string containing the message of the specified OofReply.</returns>
  static String? ToMessage(OofReply? oofReply) {
    EwsUtilities.ValidateParam(oofReply, "oofReply");

    return oofReply!.Message;
  }

  /// <summary>
  /// Loads from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <param name="xmlElementName">Name of the XML element.</param>
  Future<void> LoadFromXml(
    EwsServiceXmlReader reader,
    String xmlElementName,
  ) async {
    reader.EnsureCurrentNodeIsStartElementWithNamespace(
      XmlNamespace.Types,
      xmlElementName,
    );

    if (reader.HasAttributes) {
      // The reader resolves attributes by local name; "lang" is xml:lang.
      _culture = reader.ReadAttributeStringValue("lang");
    }

    _message = await reader.ReadElementValueWithNamespace<String>(
      XmlNamespace.Types,
      XmlElementNames.Message,
    );

    await reader.ReadEndElementWithNamespace(
      XmlNamespace.Types,
      xmlElementName,
    );
  }

  /// <summary>
  /// Writes to XML.
  /// </summary>
  /// <param name="writer">The writer.</param>
  /// <param name="xmlElementName">Name of the XML element.</param>
  void WriteToXml(EwsServiceXmlWriter writer, String xmlElementName) {
    writer.WriteStartElement(XmlNamespace.Types, xmlElementName);

    if (Culture != null) {
      writer.WriteAttributeValueWithPrefix("xml", "lang", Culture!);
    }

    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.Message,
      Message,
    );

    writer.WriteEndElement(); // xmlElementName
  }

  /// <summary>
  /// Obtains a string representation of the reply.
  /// </summary>
  /// <returns>A string containing the reply message.</returns>
  @override
  String toString() {
    return Message ?? "";
  }

  /// <summary>
  /// Gets or sets the culture of the reply.
  /// </summary>
  String? get Culture => _culture;

  set Culture(String? value) => _culture = value;

  /// <summary>
  /// Gets or sets the reply message.
  /// </summary>
  String? get Message => _message;

  set Message(String? value) => _message = value;
}
