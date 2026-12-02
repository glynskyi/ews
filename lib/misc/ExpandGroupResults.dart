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

import 'dart:collection';

import 'package:ews/ComplexProperties/EmailAddress.dart';
import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/XmlAttributeNames.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';

/// <summary>
/// Represents the results of an ExpandGroup operation.
/// </summary>
class ExpandGroupResults
    with IterableMixin<EmailAddress>
    implements Iterable<EmailAddress> {
  /// <summary>
  /// True, if all members are returned.
  /// EWS always returns true on ExpandDL, i.e. all members are returned.
  /// </summary>
  bool _includesAllMembers = false;

  /// <summary>
  /// DL members.
  /// </summary>
  final List<EmailAddress> _members = <EmailAddress>[];

  /// <summary>
  /// Initializes a new instance of the <see cref="ExpandGroupResults"/> class.
  /// </summary>
  ExpandGroupResults();

  /// <summary>
  /// Gets the number of members that were returned by the ExpandGroup operation. Count might be
  /// less than the total number of members in the group, in which case the value of the
  /// IncludesAllMembers is false.
  /// </summary>
  int get Count => _members.length;

  /// <summary>
  /// Gets a value indicating whether all the members of the group have been returned by ExpandGroup.
  /// </summary>
  bool get IncludesAllMembers => _includesAllMembers;

  /// <summary>
  /// Gets the members of the expanded group.
  /// </summary>
  List<EmailAddress> get Members => _members;

  /// <summary>
  /// Gets an enumerator that iterates through the elements of the collection.
  /// </summary>
  @override
  Iterator<EmailAddress> get iterator => _members.iterator;

  /// <summary>
  /// Loads from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  Future<void> LoadFromXml(EwsServiceXmlReader reader) async {
    await reader.ReadStartElementWithNamespace(
      XmlNamespace.Messages,
      XmlElementNames.DLExpansion,
    );
    if (!reader.IsEmptyElement) {
      int totalItemsInView =
          reader.ReadAttributeValue<int>(XmlAttributeNames.TotalItemsInView) ??
          0;
      _includesAllMembers =
          reader.ReadAttributeValue<bool>(
            XmlAttributeNames.IncludesLastItemInRange,
          ) ??
          false;

      for (int i = 0; i < totalItemsInView; i++) {
        EmailAddress emailAddress = EmailAddress();

        await reader.ReadStartElementWithNamespace(
          XmlNamespace.Types,
          XmlElementNames.Mailbox,
        );
        await emailAddress.LoadFromXml(reader, XmlElementNames.Mailbox);

        _members.add(emailAddress);
      }

      await reader.ReadEndElementWithNamespace(
        XmlNamespace.Messages,
        XmlElementNames.DLExpansion,
      );
    }
  }
}
