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

import 'package:ews/Core/EwsServiceXmlWriter.dart';
import 'package:ews/Core/EwsUtilities.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';

/// <summary>
/// ManagementRoles
/// </summary>
class ManagementRoles {
  List<String>? _userRoles;

  List<String>? _applicationRoles;

  /// <summary>
  /// Initializes a new instance of the <see cref="ManagementRoles"/> class.
  /// </summary>
  /// <param name="userRole"></param>
  ManagementRoles(String userRole) {
    EwsUtilities.ValidateParam(userRole, "userRole");
    _userRoles = <String>[userRole];
  }

  /// <summary>
  /// Initializes a new instance of the <see cref="ManagementRoles"/> class.
  /// </summary>
  /// <param name="userRole"></param>
  /// <param name="applicationRole"></param>
  ManagementRoles.withApplicationRole(
    String? userRole,
    String? applicationRole,
  ) {
    if (userRole != null) {
      EwsUtilities.ValidateParam(userRole, "userRole");
      _userRoles = <String>[userRole];
    }

    if (applicationRole != null) {
      EwsUtilities.ValidateParam(applicationRole, "applicationRole");
      _applicationRoles = <String>[applicationRole];
    }
  }

  /// <summary>
  /// Initializes a new instance of the <see cref="ManagementRoles"/> class.
  /// </summary>
  /// <param name="userRoles"></param>
  /// <param name="applicationRoles"></param>
  ManagementRoles.withRoles(
    List<String>? userRoles,
    List<String>? applicationRoles,
  ) {
    if (userRoles != null) {
      _userRoles = List<String>.of(userRoles);
    }

    if (applicationRoles != null) {
      _applicationRoles = List<String>.of(applicationRoles);
    }
  }

  /// <summary>
  /// WriteToXml
  /// </summary>
  /// <param name="writer"></param>
  void WriteToXml(EwsServiceXmlWriter writer) {
    writer.WriteStartElement(
      XmlNamespace.Types,
      XmlElementNames.ManagementRole,
    );
    _WriteRolesToXml(writer, _userRoles, XmlElementNames.UserRoles);
    _WriteRolesToXml(
      writer,
      _applicationRoles,
      XmlElementNames.ApplicationRoles,
    );
    writer.WriteEndElement();
  }

  /// <summary>
  /// WriteRolesToXml
  /// </summary>
  /// <param name="writer"></param>
  /// <param name="roles"></param>
  /// <param name="elementName"></param>
  void _WriteRolesToXml(
    EwsServiceXmlWriter writer,
    List<String>? roles,
    String elementName,
  ) {
    if (roles != null) {
      writer.WriteStartElement(XmlNamespace.Types, elementName);

      for (String role in roles) {
        writer.WriteElementValueWithNamespace(
          XmlNamespace.Types,
          XmlElementNames.Role,
          role,
        );
      }

      writer.WriteEndElement();
    }
  }
}
