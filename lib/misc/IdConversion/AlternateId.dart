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
import 'package:ews/Core/XmlAttributeNames.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/misc/IdConversion/AlternateIdBase.dart';
import 'package:ews/misc/StringUtils.dart';

/// <summary>
/// Represents an Id expressed in a specific format.
/// </summary>
class AlternateId extends AlternateIdBase {
  /// <summary>
  /// Name of schema type used for AlternateId.
  /// </summary>
  static const String SchemaTypeName = "AlternateIdType";

  /// <summary>
  /// Initializes a new instance of the <see cref="AlternateId"/> class.
  /// </summary>
  AlternateId() : super();

  /// <summary>
  /// Initializes a new instance of the <see cref="AlternateId"/> class.
  /// </summary>
  /// <param name="format">The format the Id is expressed in.</param>
  /// <param name="id">The Id.</param>
  /// <param name="mailbox">The SMTP address of the mailbox that the Id belongs to.</param>
  AlternateId.withFormat(super.format, String id, String mailbox)
    : super.withFormat() {
    UniqueId = id;
    Mailbox = mailbox;
  }

  /// <summary>
  /// Initializes a new instance of the <see cref="AlternateId"/> class.
  /// </summary>
  /// <param name="format">The format the Id is expressed in.</param>
  /// <param name="id">The Id.</param>
  /// <param name="mailbox">The SMTP address of the mailbox that the Id belongs to.</param>
  /// <param name="isArchive">Primary (false) or archive (true) mailbox.</param>
  AlternateId.withFormatAndArchive(
    super.format,
    String id,
    String mailbox,
    bool isArchive,
  ) : super.withFormat() {
    UniqueId = id;
    Mailbox = mailbox;
    IsArchive = isArchive;
  }

  /// <summary>
  /// Gets or sets the Id.
  /// </summary>
  String? UniqueId;

  /// <summary>
  /// Gets or sets the mailbox to which the Id belongs.
  /// </summary>
  String? Mailbox;

  /// <summary>
  /// Gets or sets the type (primary or archive) mailbox to which the Id belongs.
  /// </summary>
  bool IsArchive = false;

  /// <summary>
  /// Gets the name of the XML element.
  /// </summary>
  /// <returns>XML element name.</returns>
  @override
  String GetXmlElementName() {
    return XmlElementNames.AlternateId;
  }

  /// <summary>
  /// Writes the attributes to XML.
  /// </summary>
  /// <param name="writer">The writer.</param>
  @override
  void WriteAttributesToXml(EwsServiceXmlWriter writer) {
    super.WriteAttributesToXml(writer);

    writer.WriteAttributeValue(XmlAttributeNames.Id, UniqueId);
    writer.WriteAttributeValue(XmlAttributeNames.Mailbox, Mailbox);

    if (IsArchive) {
      writer.WriteAttributeValue(XmlAttributeNames.IsArchive, true);
    }
  }

  /// <summary>
  /// Loads the attributes from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  @override
  void LoadAttributesFromXml(EwsServiceXmlReader reader) {
    super.LoadAttributesFromXml(reader);

    UniqueId = reader.ReadAttributeValue<String>(XmlAttributeNames.Id);
    Mailbox = reader.ReadAttributeValue<String>(XmlAttributeNames.Mailbox);

    String? isArchive = reader.ReadAttributeValue<String>(
      XmlAttributeNames.IsArchive,
    );

    if (!StringUtils.IsNullOrEmpty(isArchive)) {
      IsArchive =
          reader.ReadAttributeValue<bool>(XmlAttributeNames.IsArchive) ?? false;
    } else {
      IsArchive = false;
    }
  }

  /// <summary>
  /// Validate this instance.
  /// </summary>
  @override
  void InternalValidate() {
    EwsUtilities.ValidateParam(Mailbox, "mailbox");
  }
}
