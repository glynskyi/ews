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
import 'package:ews/Core/ExchangeService.dart';
import 'package:ews/Core/PropertySet.dart';
import 'package:ews/Core/Responses/ServiceResponse.dart';
import 'package:ews/Core/ServiceObjects/Items/Item.dart';
import 'package:ews/Core/XmlAttributeNames.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/Search/FindItemsResults.dart';
import 'package:ews/Search/GroupedFindItemsResults.dart';
import 'package:ews/Search/ItemGroup.dart';
import 'package:ews/Xml/XmlNodeType.dart';

/// <summary>
/// Represents the response to a item search operation.
/// </summary>
/// <typeparam name="TItem">The type of items that the opeartion returned.</typeparam>
class FindItemResponse<TItem extends Item> extends ServiceResponse {
  FindItemsResults<TItem>? _results;

  late bool _isGrouped;

  GroupedFindItemsResults<TItem>? _groupedFindResults;

  PropertySet? _propertySet;

  /// <summary>
  /// Initializes a new instance of the <see cref="FindItemResponse&lt;TItem&gt;"/> class.
  /// </summary>
  /// <param name="isGrouped">if set to <c>true</c> if grouped.</param>
  /// <param name="propertySet">The property set.</param>
  FindItemResponse(bool isGrouped, PropertySet propertySet) : super() {
    _isGrouped = isGrouped;
    _propertySet = propertySet;

    EwsUtilities.Assert(
      _propertySet != null,
      "FindItemResponse.ctor",
      "PropertySet should not be null",
    );
  }

  /// <summary>
  /// Reads response elements from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  @override
  Future<void> ReadElementsFromXml(EwsServiceXmlReader reader) async {
    await reader.ReadStartElementWithNamespace(
      XmlNamespace.Messages,
      XmlElementNames.RootFolder,
    );

    int? totalItemsInView = reader.ReadAttributeValue<int>(
      XmlAttributeNames.TotalItemsInView,
    );
    bool moreItemsAvailable = !reader.ReadAttributeValue<bool>(
      XmlAttributeNames.IncludesLastItemInRange,
    )!;

    // Ignore IndexedPagingOffset attribute if moreItemsAvailable is false.
    int? nextPageOffset = moreItemsAvailable
        ? reader.ReadNullableAttributeValue<int>(
            XmlAttributeNames.IndexedPagingOffset,
          )
        : null;

    if (!_isGrouped) {
      _results = FindItemsResults<TItem>();
      _results!.TotalCount = totalItemsInView;
      _results!.NextPageOffset = nextPageOffset;
      _results!.MoreAvailable = moreItemsAvailable;
      await _InternalReadItemsFromXml(reader, _propertySet, _results!.Items);
    } else {
      _groupedFindResults = GroupedFindItemsResults<TItem>();
      _groupedFindResults!.TotalCount = totalItemsInView;
      _groupedFindResults!.NextPageOffset = nextPageOffset;
      _groupedFindResults!.MoreAvailable = moreItemsAvailable;

      await reader.ReadStartElementWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.Groups,
      );

      if (!reader.IsEmptyElement) {
        do {
          await reader.Read();

          if (reader.IsStartElementWithNamespace(
            XmlNamespace.Types,
            XmlElementNames.GroupedItems,
          )) {
            String? groupIndex = await reader.ReadElementValueWithNamespace(
              XmlNamespace.Types,
              XmlElementNames.GroupIndex,
            );

            List<TItem> itemList = <TItem>[];
            await _InternalReadItemsFromXml(reader, _propertySet, itemList);

            await reader.ReadEndElementWithNamespace(
              XmlNamespace.Types,
              XmlElementNames.GroupedItems,
            );

            _groupedFindResults!.ItemGroups.add(
              ItemGroup<TItem>(groupIndex, itemList),
            );
          }
        } while (!reader.IsEndElementWithNamespace(
          XmlNamespace.Types,
          XmlElementNames.Groups,
        ));
      }
    }

    await reader.ReadEndElementWithNamespace(
      XmlNamespace.Messages,
      XmlElementNames.RootFolder,
    );

    await reader.Read();

    if (reader.IsStartElementWithNamespace(
          XmlNamespace.Messages,
          XmlElementNames.HighlightTerms,
        ) &&
        !reader.IsEmptyElement) {
      do {
        await reader.Read();

        if (reader.NodeType == XmlNodeType.Element) {
          HighlightTerm term = HighlightTerm();

          await term.LoadFromXmlWithNamespace(
            reader,
            XmlNamespace.Types,
            XmlElementNames.HighlightTerm,
          );
          _results!.HighlightTerms.add(term);
        }
      } while (!reader.IsEndElementWithNamespace(
        XmlNamespace.Messages,
        XmlElementNames.HighlightTerms,
      ));
    }
  }

  /// <summary>
  /// Read items from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <param name="propertySet">The property set.</param>
  /// <param name="destinationList">The list in which to add the read items.</param>
  static Future<void> _InternalReadItemsFromXml<TItem extends Item>(
    EwsServiceXmlReader reader,
    PropertySet? propertySet,
    List<TItem> destinationList,
  ) async {
    await reader.ReadStartElementWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.Items,
    );
    if (!reader.IsEmptyElement) {
      do {
        await reader.Read();

        if (reader.NodeType == XmlNodeType.Element) {
          TItem item = EwsUtilities.CreateEwsObjectFromXmlElementName<TItem>(
            reader.Service,
            reader.LocalName,
          );

          await item.LoadFromXmlWithPropertySet(
            reader,
            true,
            /* clearPropertyBag */
            propertySet,
            true /* summaryPropertiesOnly */,
          );

          destinationList.add(item);
        }
      } while (!reader.IsEndElementWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.Items,
      ));
    }
  }

  /// <summary>
  /// Creates an item instance.
  /// </summary>
  /// <param name="service">The service.</param>
  /// <param name="xmlElementName">Name of the XML element.</param>
  /// <returns>Item</returns>
  TItem _CreateItemInstance(ExchangeService service, String xmlElementName) {
    return EwsUtilities.CreateEwsObjectFromXmlElementName<TItem>(
      service,
      xmlElementName,
    );
  }

  /// <summary>
  /// Gets a grouped list of items matching the specified search criteria that were found in Exchange. ItemGroups is
  /// null if the search operation did not specify grouping options.
  /// </summary>
  GroupedFindItemsResults<TItem>? get GroupedFindResults => _groupedFindResults;

  /// <summary>
  /// Gets the results of the search operation.
  /// </summary>
  FindItemsResults<TItem>? get Results => _results;
}
