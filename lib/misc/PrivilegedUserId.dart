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
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/ConnectingIdType.dart';
import 'package:ews/Enumerations/ExchangeVersion.dart';
import 'package:ews/Enumerations/PrivilegedLogonType.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/Exceptions/ArgumentException.dart';
import 'package:ews/misc/Std/EnumToString.dart';
import 'package:ews/misc/StringUtils.dart';

/// <summary>
/// Represents an privileged user Id.
/// </summary>
class PrivilegedUserId {
  PrivilegedLogonType _logonType = PrivilegedLogonType.Admin;

  ConnectingIdType _idType = ConnectingIdType.PrincipalName;

  String? _id;

  PrivilegedUserIdBudgetType? _budgetType;

  /// <summary>
  /// Initializes a new instance of the <see cref="PrivilegedUserId"/> class.
  /// </summary>
  PrivilegedUserId();

  /// <summary>
  /// Initializes a new instance of the <see cref="PrivilegedUserId"/> class.
  /// </summary>
  /// <param name="openType">The open type.</param>
  /// <param name="idType">The type of this Id.</param>
  /// <param name="id">The user Id.</param>
  PrivilegedUserId.withId(
    PrivilegedLogonType openType,
    ConnectingIdType idType,
    String id,
  ) : _logonType = openType,
      _idType = idType,
      _id = id;

  /// <summary>
  /// Writes to XML.
  /// </summary>
  /// <param name="writer">The writer.</param>
  /// <param name="requestedServerVersion">The requested server version.</param>
  void WriteToXml(
    EwsServiceXmlWriter writer,
    ExchangeVersion requestedServerVersion,
  ) {
    if (StringUtils.IsNullOrEmpty(_id)) {
      throw ArgumentException("The Id property must be set.");
    }

    writer.WriteStartElement(
      XmlNamespace.Types,
      XmlElementNames.OpenAsAdminOrSystemService,
    );
    writer.WriteAttributeString(
      XmlElementNames.LogonType,
      EnumToString.parse(_logonType)!,
    );
    if (requestedServerVersion.index >= ExchangeVersion.Exchange2013.index &&
        _budgetType != null) {
      writer.WriteAttributeString(
        XmlElementNames.BudgetType,
        _budgetType!.value.toString(),
      );
    }

    writer.WriteStartElement(XmlNamespace.Types, XmlElementNames.ConnectingSID);
    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      EnumToString.parse(_idType)!,
      _id,
    );
    writer.WriteEndElement(); // ConnectingSID
    writer.WriteEndElement(); // OpenAsAdminOrSystemService
  }

  /// <summary>
  /// Gets or sets the type of the Id.
  /// </summary>
  ConnectingIdType get IdType => _idType;

  set IdType(ConnectingIdType value) => _idType = value;

  /// <summary>
  /// Gets or sets the user Id.
  /// </summary>
  String? get Id => _id;

  set Id(String? value) => _id = value;

  /// <summary>
  /// Gets or sets the special logon type.
  /// </summary>
  PrivilegedLogonType get LogonType => _logonType;

  set LogonType(PrivilegedLogonType value) => _logonType = value;

  /// <summary>
  /// Gets or sets the budget type.
  /// </summary>
  PrivilegedUserIdBudgetType? get BudgetType => _budgetType;

  set BudgetType(PrivilegedUserIdBudgetType? value) => _budgetType = value;
}

/// <summary>
/// PrivilegedUserId BudgetType enum
/// </summary>
enum PrivilegedUserIdBudgetType {
  /// <summary>
  /// Interactive, charge against a copy of target mailbox budget.
  /// </summary>
  Default(0),

  /// <summary>
  /// Running as background load
  /// </summary>
  RunningAsBackgroundLoad(1),

  /// <summary>
  /// Unthrottled budget.
  /// </summary>
  Unthrottled(2);

  const PrivilegedUserIdBudgetType(this.value);

  /// <summary>
  /// The numeric value sent on the wire.
  /// </summary>
  final int value;
}
