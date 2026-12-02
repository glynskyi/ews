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
import 'package:ews/Core/EwsUtilities.dart';
import 'package:ews/Core/ExchangeService.dart';
import 'package:ews/Core/PropertySet.dart';
import 'package:ews/Core/ServiceObjects/Items/Item.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';

/// <summary>
/// Represents the response to a GetConversationItems operation.
/// </summary>
class ConversationNode extends ComplexProperty {
  /* private */
  final PropertySet? _propertySet;

  /// <summary>
  /// Initializes a new instance of the <see cref="ConversationNode"/> class.
  /// </summary>
  /// <param name="propertySet">The property set.</param>
  ConversationNode(this._propertySet) : super();

  /// <summary>
  /// Gets or sets the Internet message id of the node.
  /// </summary>
  String? InternetMessageId;

  /// <summary>
  /// Gets or sets the Internet message id of the parent node.
  /// </summary>
  String? ParentInternetMessageId;

  /// <summary>
  /// Gets or sets the items.
  /// </summary>
  List<Item>? Items;

  /// <summary>
  /// Tries to read element from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <returns>True if element was read.</returns>
  @override
  Future<bool> TryReadElementFromXml(EwsServiceXmlReader reader) async {
    switch (reader.LocalName) {
      case XmlElementNames.InternetMessageId:
        InternetMessageId = await reader.ReadElementValue<String>();
        return true;
      case XmlElementNames.ParentInternetMessageId:
        ParentInternetMessageId = await reader.ReadElementValue<String>();
        return true;
      case XmlElementNames.Items:
        Items =
            await reader.ReadServiceObjectsCollectionFromXmlWithNamespace<Item>(
              XmlNamespace.Types,
              XmlElementNames.Items,
              _GetObjectInstance,
              true,
              /* clearPropertyBag */
              _propertySet,
              /* requestedPropertySet */
              false,
            ); /* summaryPropertiesOnly */
        return true;
      default:
        return false;
    }
  }

  /// <summary>
  /// Gets the item instance.
  /// </summary>
  /// <param name="service">The service.</param>
  /// <param name="xmlElementName">Name of the XML element.</param>
  /// <returns>Item.</returns>
  Item _GetObjectInstance(ExchangeService? service, String xmlElementName) {
    return EwsUtilities.CreateEwsObjectFromXmlElementName<Item>(
      service,
      xmlElementName,
    );
  }

  /// <summary>
  /// Gets the name of the XML element.
  /// </summary>
  /// <returns>XML element name.</returns>
  String GetXmlElementName() {
    return XmlElementNames.ConversationNode;
  }
}
