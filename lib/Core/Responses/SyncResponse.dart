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
import 'package:ews/Core/PropertySet.dart';
import 'package:ews/Core/Responses/ServiceResponse.dart';
import 'package:ews/Core/ServiceObjects/ServiceObject.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/ChangeType.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/Sync/Change.dart';
import 'package:ews/Sync/ChangeCollection.dart';
import 'package:ews/Sync/ItemChange.dart';
import 'package:ews/Xml/XmlNodeType.dart';

/// <summary>
/// Represents the base response class for synchronization operations.
/// </summary>
/// <typeparam name="TServiceObject">ServiceObject type.</typeparam>
/// <typeparam name="TChange">Change type.</typeparam>
abstract class SyncResponse<
  TServiceObject extends ServiceObject,
  TChange extends Change
>
    extends ServiceResponse {
  final ChangeCollection<TChange> _changes = ChangeCollection<TChange>();

  PropertySet? _propertySet;

  /// <summary>
  /// Initializes a new instance of the <see cref="SyncResponse&lt;TServiceObject, TChange&gt;"/> class.
  /// </summary>
  /// <param name="propertySet">Property set.</param>
  SyncResponse(PropertySet? propertySet) : super() {
    _propertySet = propertySet;

    EwsUtilities.Assert(
      _propertySet != null,
      "SyncResponse.ctor",
      "PropertySet should not be null",
    );
  }

  /// <summary>
  /// Gets the name of the includes last in range XML element.
  /// </summary>
  /// <returns>XML element name.</returns>
  String GetIncludesLastInRangeXmlElementName();

  /// <summary>
  /// Creates the change instance.
  /// </summary>
  /// <returns>TChange instance</returns>
  TChange CreateChangeInstance();

  /// <summary>
  /// Gets the name of the change element.
  /// </summary>
  /// <returns>Change element name.</returns>
  String GetChangeElementName();

  /// <summary>
  /// Gets the name of the change id element.
  /// </summary>
  /// <returns>Change id element name.</returns>
  String GetChangeIdElementName();

  /// <summary>
  /// Reads response elements from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  @override
  Future<void> ReadElementsFromXml(EwsServiceXmlReader reader) async {
    Changes.SyncState = await reader.ReadElementValueWithNamespace(
      XmlNamespace.Messages,
      XmlElementNames.SyncState,
    );
    Changes.MoreChangesAvailable = !await _readBoolean(
      reader,
      XmlNamespace.Messages,
      GetIncludesLastInRangeXmlElementName(),
    );

    // A server can omit Changes altogether when only the sync state changed.
    await reader.Read();
    if (reader.NodeType == XmlNodeType.EndElement) return;
    reader.EnsureCurrentNodeIsStartElementWithNamespace(
      XmlNamespace.Messages,
      XmlElementNames.Changes,
    );
    if (reader.IsEmptyElement) return;

    while (true) {
      await reader.Read();
      if (reader.IsEndElementWithNamespace(
        XmlNamespace.Messages,
        XmlElementNames.Changes,
      )) {
        return;
      }
      reader.EnsureCurrentNodeIsStartElement();
      if (reader.NamespaceUri != EwsUtilities.EwsTypesNamespace) {
        await reader.SkipCurrentElement();
        continue;
      }

      final name = reader.LocalName;
      final change = CreateChangeInstance();
      change.ChangeType = switch (name) {
        XmlElementNames.Create => ChangeType.Create,
        XmlElementNames.Update => ChangeType.Update,
        XmlElementNames.Delete => ChangeType.Delete,
        XmlElementNames.ReadFlagChange when change is ItemChange =>
          ChangeType.ReadFlagChange,
        _ => throw FormatException('Unexpected EWS sync change $name.'),
      };

      await reader.Read();
      reader.EnsureCurrentNodeIsStartElement();
      if (change.ChangeType == ChangeType.Delete ||
          change.ChangeType == ChangeType.ReadFlagChange) {
        final id = change.CreateId();
        await id.LoadFromXml(reader, GetChangeIdElementName());
        change.Id = id;
        if (change is ItemChange &&
            change.ChangeType == ChangeType.ReadFlagChange) {
          change.IsRead = await _readBoolean(
            reader,
            XmlNamespace.Types,
            XmlElementNames.IsRead,
          );
        }
      } else {
        final object =
            EwsUtilities.CreateEwsObjectFromXmlElementName<TServiceObject>(
              reader.Service,
              reader.LocalName,
            );
        await object.LoadFromXmlWithPropertySet(
          reader,
          true,
          _propertySet,
          SummaryPropertiesOnly,
        );
        change.ServiceObject = object;
      }
      await reader.ReadEndElementIfNecessary(XmlNamespace.Types, name);
      if (change.Id?.IsValid != true) {
        throw FormatException(
          'Missing ${GetChangeIdElementName()} in $name change.',
        );
      }
      _changes.Add(change);
    }
  }

  // Invalid flags must not cause another request or mark an item unread.
  static Future<bool> _readBoolean(
    EwsServiceXmlReader reader,
    XmlNamespace namespace,
    String name,
  ) async {
    final text = await reader.ReadElementValueWithNamespace<String>(
      namespace,
      name,
    );
    return switch (text?.trim().toLowerCase()) {
      'true' || '1' => true,
      'false' || '0' => false,
      _ => throw FormatException('Invalid boolean in $name.'),
    };
  }

  /// <summary>
  /// Gets a list of changes that occurred on the synchronized folder.
  /// </summary>
  ChangeCollection<TChange> get Changes => _changes;

  /// <summary>
  /// Gets a value indicating whether this request returns full or summary properties.
  /// </summary>
  bool get SummaryPropertiesOnly;
}
