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

import 'dart:core';
import 'dart:core' as core;

import 'package:ews/Core/EwsServiceXmlWriter.dart';
import 'package:ews/Core/XmlAttributeNames.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/PropertyDefinitions/ServiceObjectPropertyDefinition.dart';

/// <summary>
/// Represents the definition of the GroupMember property.
/// </summary>
class GroupMemberPropertyDefinition extends ServiceObjectPropertyDefinition {
  /// <summary>
  /// FieldUri of IndexedFieldURI for a group member.
  /// </summary>
  static const String _FieldUri = "distributionlist:Members:Member";

  /// <summary>
  /// Member key.
  /// Maps to the Index attribute of IndexedFieldURI element.
  /// </summary>
  String? _key;

  /// <summary>
  /// Initializes a new instance of the <see cref="GroupMemberPropertyDefinition"/> class.
  /// </summary>
  /// <param name="key">The member's key.</param>
  GroupMemberPropertyDefinition.withKey(String? key)
    : _key = key,
      super.withUri(_FieldUri);

  /// <summary>
  /// Initializes a new instance of the <see cref="GroupMemberPropertyDefinition"/> class without key.
  /// </summary>
  GroupMemberPropertyDefinition() : super.withUri(_FieldUri);

  /// <summary>
  /// Gets or sets the member's key.
  /// </summary>
  String? get Key => _key;

  set Key(String? value) => _key = value;

  /// <summary>
  /// Gets the name of the XML element.
  /// </summary>
  /// <returns>XML element name.</returns>
  @override
  String GetXmlElementName() {
    return XmlElementNames.IndexedFieldURI;
  }

  /// <summary>
  /// Writes the attributes to XML.
  /// </summary>
  /// <param name="writer">The writer.</param>
  @override
  void WriteAttributesToXml(EwsServiceXmlWriter writer) {
    super.WriteAttributesToXml(writer);
    writer.WriteAttributeValue(XmlAttributeNames.FieldIndex, Key);
  }

  /// <summary>
  /// Gets the property definition's printable name.
  /// </summary>
  /// <returns>
  /// The property definition's printable name.
  /// </returns>
  @override
  String GetPrintableName() {
    return "$_FieldUri:$Key";
  }

  /// <summary>
  /// Gets the property type.
  /// </summary>
  @override
  core.Type get Type => String;
}
