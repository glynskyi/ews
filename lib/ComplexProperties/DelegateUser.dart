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
import 'package:ews/ComplexProperties/DelegatePermissions.dart';
import 'package:ews/ComplexProperties/UserId.dart' as complex;
import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/EwsServiceXmlWriter.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/StandardUser.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/Exceptions/ServiceValidationException.dart';

/// <summary>
/// Represents a delegate user.
/// </summary>
class DelegateUser extends ComplexProperty {
  complex.UserId? _userId = complex.UserId();
  final DelegatePermissions _permissions = DelegatePermissions();
  bool _receiveCopiesOfMeetingMessages = false;
  bool _viewPrivateItems = false;

  /// <summary>
  /// Initializes a new instance of the <see cref="DelegateUser"/> class.
  /// </summary>
  DelegateUser() : super() {
    // Confusing error message refers to Calendar folder permissions when adding delegate access for a user
    // without including Calendar Folder permissions.
    //
    _receiveCopiesOfMeetingMessages = false;
    _viewPrivateItems = false;
  }

  /// <summary>
  /// Initializes a new instance of the <see cref="DelegateUser"/> class.
  /// </summary>
  /// <param name="primarySmtpAddress">The primary SMTP address of the delegate user.</param>
  DelegateUser.withSmtpAddress(String primarySmtpAddress) : super() {
    _userId!.PrimarySmtpAddress = primarySmtpAddress;
  }

  /// <summary>
  /// Initializes a new instance of the <see cref="DelegateUser"/> class.
  /// </summary>
  /// <param name="standardUser">The standard delegate user.</param>
  DelegateUser.withStandardUser(StandardUser standardUser) : super() {
    _userId!.StandardUser = standardUser;
  }

  /// <summary>
  /// Gets the user Id of the delegate user.
  /// </summary>
  complex.UserId? get UserId => _userId;

  /// <summary>
  /// Gets the list of delegate user's permissions.
  /// </summary>
  DelegatePermissions get Permissions => _permissions;

  /// <summary>
  /// Gets or sets a value indicating if the delegate user should receive copies of meeting requests.
  /// </summary>
  bool get ReceiveCopiesOfMeetingMessages => _receiveCopiesOfMeetingMessages;

  set ReceiveCopiesOfMeetingMessages(bool value) =>
      _receiveCopiesOfMeetingMessages = value;

  /// <summary>
  /// Gets or sets a value indicating if the delegate user should be able to view the principal's private items.
  /// </summary>
  bool get ViewPrivateItems => _viewPrivateItems;

  set ViewPrivateItems(bool value) => _viewPrivateItems = value;

  /// <summary>
  /// Tries to read element from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <returns>Returns true if element was read.</returns>
  @override
  Future<bool> TryReadElementFromXml(EwsServiceXmlReader reader) async {
    switch (reader.LocalName) {
      case XmlElementNames.UserId:
        _userId = complex.UserId();
        await _userId!.LoadFromXml(reader, reader.LocalName);
        return true;
      case XmlElementNames.DelegatePermissions:
        _permissions.Reset();
        await _permissions.LoadFromXml(reader, reader.LocalName);
        return true;
      case XmlElementNames.ReceiveCopiesOfMeetingMessages:
        _receiveCopiesOfMeetingMessages =
            (await reader.ReadElementValue<bool>()) ?? false;
        return true;
      case XmlElementNames.ViewPrivateItems:
        _viewPrivateItems = (await reader.ReadElementValue<bool>()) ?? false;
        return true;
      default:
        return false;
    }
  }

  /// <summary>
  /// Writes elements to XML.
  /// </summary>
  /// <param name="writer">The writer.</param>
  @override
  void WriteElementsToXml(EwsServiceXmlWriter writer) {
    UserId!.WriteToXml(writer, XmlElementNames.UserId);

    Permissions.WriteToXml(writer, XmlElementNames.DelegatePermissions);

    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.ReceiveCopiesOfMeetingMessages,
      ReceiveCopiesOfMeetingMessages,
    );

    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.ViewPrivateItems,
      ViewPrivateItems,
    );
  }

  /// <summary>
  /// Validates this instance.
  /// </summary>
  @override
  void InternalValidate() {
    if (UserId == null) {
      throw ServiceValidationException(
        "Strings.UserIdForDelegateUserNotSpecified",
      );
    } else if (!UserId!.IsValid()) {
      throw ServiceValidationException("Strings.DelegateUserHasInvalidUserId");
    }
  }

  /// <summary>
  /// Validates this instance for AddDelegate.
  /// </summary>
  void ValidateAddDelegate() {
    _permissions.ValidateAddDelegate();
  }

  /// <summary>
  /// Validates this instance for UpdateDelegate.
  /// </summary>
  void ValidateUpdateDelegate() {
    _permissions.ValidateUpdateDelegate();
  }
}
