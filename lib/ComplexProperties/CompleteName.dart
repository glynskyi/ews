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
import 'package:ews/Core/EwsServiceXmlWriter.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';

/// <summary>
/// Represents the complete name of a contact.
/// </summary>
class CompleteName extends ComplexProperty {
  String? _title;

  String? _givenName;

  String? _middleName;

  String? _surname;

  String? _suffix;

  String? _initials;

  String? _fullName;

  String? _nickname;

  String? _yomiGivenName;

  String? _yomiSurname;

  /// <summary>
  /// Gets the contact's title.
  /// </summary>
  String? get Title => _title;

  /// <summary>
  /// Gets the given name (first name) of the contact.
  /// </summary>
  String? get GivenName => _givenName;

  /// <summary>
  /// Gets the middle name of the contact.
  /// </summary>
  String? get MiddleName => _middleName;

  /// <summary>
  /// Gets the surname (last name) of the contact.
  /// </summary>
  String? get Surname => _surname;

  /// <summary>
  /// Gets the suffix of the contact.
  /// </summary>
  String? get Suffix => _suffix;

  /// <summary>
  /// Gets the initials of the contact.
  /// </summary>
  String? get Initials => _initials;

  /// <summary>
  /// Gets the full name of the contact.
  /// </summary>
  String? get FullName => _fullName;

  /// <summary>
  /// Gets the nickname of the contact.
  /// </summary>
  String? get NickName => _nickname;

  /// <summary>
  /// Gets the Yomi given name (first name) of the contact.
  /// </summary>
  String? get YomiGivenName => _yomiGivenName;

  /// <summary>
  /// Gets the Yomi surname (last name) of the contact.
  /// </summary>
  String? get YomiSurname => _yomiSurname;

  /// <summary>
  /// Tries to read element from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <returns>True if element was read.</returns>
  @override
  Future<bool> TryReadElementFromXml(EwsServiceXmlReader reader) async {
    switch (reader.LocalName) {
      case XmlElementNames.Title:
        _title = await reader.ReadElementValue<String>();
        return true;
      case XmlElementNames.FirstName:
        _givenName = await reader.ReadElementValue<String>();
        return true;
      case XmlElementNames.MiddleName:
        _middleName = await reader.ReadElementValue<String>();
        return true;
      case XmlElementNames.LastName:
        _surname = await reader.ReadElementValue<String>();
        return true;
      case XmlElementNames.Suffix:
        _suffix = await reader.ReadElementValue<String>();
        return true;
      case XmlElementNames.Initials:
        _initials = await reader.ReadElementValue<String>();
        return true;
      case XmlElementNames.FullName:
        _fullName = await reader.ReadElementValue<String>();
        return true;
      case XmlElementNames.NickName:
        _nickname = await reader.ReadElementValue<String>();
        return true;
      case XmlElementNames.YomiFirstName:
        _yomiGivenName = await reader.ReadElementValue<String>();
        return true;
      case XmlElementNames.YomiLastName:
        _yomiSurname = await reader.ReadElementValue<String>();
        return true;
      default:
        return false;
    }
  }

  /// <summary>
  /// Writes the elements to XML.
  /// </summary>
  /// <param name="writer">The writer.</param>
  @override
  void WriteElementsToXml(EwsServiceXmlWriter writer) {
    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.Title,
      Title,
    );
    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.FirstName,
      GivenName,
    );
    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.MiddleName,
      MiddleName,
    );
    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.LastName,
      Surname,
    );
    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.Suffix,
      Suffix,
    );
    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.Initials,
      Initials,
    );
    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.FullName,
      FullName,
    );
    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.NickName,
      NickName,
    );
    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.YomiFirstName,
      YomiGivenName,
    );
    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.YomiLastName,
      YomiSurname,
    );
  }
}
