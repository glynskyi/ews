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

import 'package:ews/ComplexProperties/ItemId.dart';
import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/Responses/ServiceResponse.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';

/// <summary>
/// Definition for MarkAsJunkResponse
/// </summary>
class MarkAsJunkResponse extends ServiceResponse {
  ItemId? _movedItemId;

  /// <summary>
  /// Initializes a new instance of the <see cref="MarkAsJunkResponse"/> class.
  /// </summary>
  MarkAsJunkResponse() : super();

  /// <summary>
  /// Reads response elements from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  @override
  Future<void> ReadElementsFromXml(EwsServiceXmlReader reader) async {
    await super.ReadElementsFromXml(reader);

    await reader.Read();
    if (reader.IsStartElementWithNamespace(
      XmlNamespace.Messages,
      XmlElementNames.MovedItemId,
    )) {
      _movedItemId = ItemId();
      await _movedItemId!.LoadFromXmlWithNamespace(
        reader,
        XmlNamespace.Messages,
        XmlElementNames.MovedItemId,
      );
      await reader.ReadEndElementIfNecessary(
        XmlNamespace.Messages,
        XmlElementNames.MovedItemId,
      );
    }
  }

  /// <summary>
  /// Gets the moved item id.
  /// </summary>
  ItemId? get MovedItemId => _movedItemId;
}
