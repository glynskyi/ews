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

import 'package:ews/ComplexProperties/HighlightTerm.dart';
import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/EwsUtilities.dart';
import 'package:ews/Core/Responses/ServiceResponse.dart';
import 'package:ews/Core/ServiceObjects/Items/Conversation.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/Search/FindConversationResults.dart';
import 'package:ews/Xml/XmlNodeType.dart';

/// <summary>
/// Represents the response to a Conversation search operation.
/// </summary>
class FindConversationResponse extends ServiceResponse {
  /// <summary>
  /// Initializes a new instance of the <see cref="FindConversationResponse"/> class.
  /// </summary>
  FindConversationResponse() : super() {
    _results = FindConversationResults();
  }

  late FindConversationResults _results;

  /// <summary>
  /// Gets the collection of conversations in results.
  /// </summary>
  List<Conversation> get Conversations => Results.Conversations;

  /// <summary>
  /// Gets FindConversation results.
  /// </summary>
  /// <returns>FindConversation results.</returns>
  FindConversationResults get Results => _results;

  /// <summary>
  /// Read Conversations from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  @override
  Future<void> ReadElementsFromXml(EwsServiceXmlReader reader) async {
    // C# asserts Results.Conversations and Results.HighlightTerms are not null;
    // both are non-nullable lists in Dart.

    await reader.ReadStartElementWithNamespace(
      XmlNamespace.Messages,
      XmlElementNames.Conversations,
    );

    if (!reader.IsEmptyElement) {
      do {
        await reader.Read();

        if (reader.NodeType == XmlNodeType.Element) {
          // CreateEwsObjectFromXmlElementName throws for unknown element
          // names where C# returns null, so check the map first.
          if (!EwsUtilities
              .serviceObjectInfo
              .Member!
              .XmlElementNameToServiceObjectClassMap
              .containsKey(reader.LocalName)) {
            await reader.SkipCurrentElement();
          } else {
            Conversation item =
                EwsUtilities.CreateEwsObjectFromXmlElementName<Conversation>(
                  reader.Service,
                  reader.LocalName,
                );

            await item.LoadFromXmlWithPropertySet(
              reader,
              true,
              /* clearPropertyBag */
              null,
              false /* summaryPropertiesOnly */,
            );

            Results.Conversations.add(item);
          }
        }
      } while (!reader.IsEndElementWithNamespace(
        XmlNamespace.Messages,
        XmlElementNames.Conversations,
      ));
    }

    await reader.Read();

    if (reader.IsStartElementWithNamespace(
      XmlNamespace.Messages,
      XmlElementNames.HighlightTerms,
    )) {
      if (!reader.IsEmptyElement) {
        do {
          await reader.Read();

          if (reader.NodeType == XmlNodeType.Element) {
            HighlightTerm term = HighlightTerm();

            await term.LoadFromXmlWithNamespace(
              reader,
              XmlNamespace.Types,
              XmlElementNames.HighlightTerm,
            );
            Results.HighlightTerms.add(term);
          }
        } while (!reader.IsEndElementWithNamespace(
          XmlNamespace.Messages,
          XmlElementNames.HighlightTerms,
        ));
      }

      // Deviation from C#: move past HighlightTerms so that the
      // TotalConversationsInView and IndexedOffset siblings that follow it
      // are read (the C# code stays on </HighlightTerms> and fails there).
      await reader.Read();
    }

    if (reader.IsStartElementWithNamespace(
          XmlNamespace.Messages,
          XmlElementNames.TotalConversationsInView,
        ) &&
        !reader.IsEmptyElement) {
      Results.TotalCount = await reader.ReadElementValue<int>();

      await reader.Read();
    }

    if (reader.IsStartElementWithNamespace(
          XmlNamespace.Messages,
          XmlElementNames.IndexedOffset,
        ) &&
        !reader.IsEmptyElement) {
      Results.IndexedOffset = await reader.ReadElementValue<int>();

      await reader.Read();
    }
  }
}
