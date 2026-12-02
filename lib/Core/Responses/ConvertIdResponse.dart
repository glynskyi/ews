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
import 'package:ews/Core/EwsUtilities.dart';
import 'package:ews/Core/Responses/ServiceResponse.dart';
import 'package:ews/Core/XmlAttributeNames.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/Exceptions/ServiceXmlDeserializationException.dart';
import 'package:ews/misc/IdConversion/AlternateId.dart';
import 'package:ews/misc/IdConversion/AlternateIdBase.dart';
import 'package:ews/misc/IdConversion/AlternatePublicFolderId.dart';
import 'package:ews/misc/IdConversion/AlternatePublicFolderItemId.dart';

/// <summary>
/// Represents the response to an individual Id conversion operation.
/// </summary>
class ConvertIdResponse extends ServiceResponse {
  AlternateIdBase? _convertedId;

  /// <summary>
  /// Initializes a new instance of the <see cref="ConvertIdResponse"/> class.
  /// </summary>
  ConvertIdResponse() : super();

  /// <summary>
  /// Reads response elements from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  @override
  Future<void> ReadElementsFromXml(EwsServiceXmlReader reader) async {
    await super.ReadElementsFromXml(reader);

    await reader.ReadStartElementWithNamespace(
      XmlNamespace.Messages,
      XmlElementNames.AlternateId,
    );

    String alternateIdClass =
        reader.ReadAttributeValueWithNamespace(
          XmlNamespace.XmlSchemaInstance,
          XmlAttributeNames.Type,
        ) ??
        "";

    int aliasSeparatorIndex = alternateIdClass.indexOf(':');

    if (aliasSeparatorIndex > -1) {
      alternateIdClass = alternateIdClass.substring(aliasSeparatorIndex + 1);
    }

    // Alternate Id classes are responsible fro reading the AlternateId end element when necessary
    switch (alternateIdClass) {
      case AlternateId.SchemaTypeName:
        _convertedId = AlternateId();
        break;
      case AlternatePublicFolderId.SchemaTypeName:
        _convertedId = AlternatePublicFolderId();
        break;
      case AlternatePublicFolderItemId.SchemaTypeName:
        _convertedId = AlternatePublicFolderItemId();
        break;
      default:
        EwsUtilities.Assert(
          false,
          "ConvertIdResponse.ReadElementsFromXml",
          "Unknown alternate Id class: $alternateIdClass",
        );
        throw ServiceXmlDeserializationException(
          "Unknown alternate Id class: $alternateIdClass",
        );
    }

    _convertedId!.LoadAttributesFromXml(reader);

    await reader.ReadEndElementIfNecessary(
      XmlNamespace.Messages,
      XmlElementNames.AlternateId,
    );
  }

  /// <summary>
  /// Gets the converted Id.
  /// </summary>
  AlternateIdBase? get ConvertedId => _convertedId;
}
