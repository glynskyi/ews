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
import 'package:ews/ComplexProperties/ConversationId.dart' as complex;
import 'package:ews/ComplexProperties/ConversationNodeCollection.dart';
import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/PropertySet.dart';
import 'package:ews/Core/XmlElementNames.dart';

/// <summary>
///
/// </summary>
class ConversationResponse extends ComplexProperty {
  /// <summary>
  /// Property set used to fetch items in the conversation.
  /// </summary>
  /* private */
  final PropertySet? _propertySet;

  /// <summary>
  /// Initializes a new instance of the <see cref="ConversationResponse"/> class.
  /// </summary>
  /// <param name="propertySet">The property set.</param>
  ConversationResponse(this._propertySet);

  /// <summary>
  /// Gets the conversation id.
  /// </summary>
  complex.ConversationId? ConversationId;

  /// <summary>
  /// Gets the sync state.
  /// </summary>
  String? SyncState;

  /// <summary>
  /// Gets the conversation nodes.
  /// </summary>
  ConversationNodeCollection? ConversationNodes;

  /// <summary>
  /// Tries to read element from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <returns>True if element was read.</returns>
  @override
  Future<bool> TryReadElementFromXml(EwsServiceXmlReader reader) async {
    switch (reader.LocalName) {
      case XmlElementNames.ConversationId:
        ConversationId = complex.ConversationId();
        await ConversationId!.LoadFromXml(
          reader,
          XmlElementNames.ConversationId,
        );
        return true;
      case XmlElementNames.SyncState:
        SyncState = await reader.ReadElementValue<String>();
        return true;
      case XmlElementNames.ConversationNodes:
        ConversationNodes = ConversationNodeCollection(_propertySet);
        await ConversationNodes!.LoadFromXml(
          reader,
          XmlElementNames.ConversationNodes,
        );
        return true;
      default:
        return false;
    }
  }
}
