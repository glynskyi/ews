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
import 'package:ews/Enumerations/DelegateFolderPermissionLevel.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/Exceptions/ServiceValidationException.dart';

/// <summary>
/// Represents the permissions of a delegate user.
/// </summary>
class DelegatePermissions extends ComplexProperty {
  final Map<String, _DelegateFolderPermission> _delegateFolderPermissions = {
    XmlElementNames.CalendarFolderPermissionLevel: _DelegateFolderPermission(),
    XmlElementNames.TasksFolderPermissionLevel: _DelegateFolderPermission(),
    XmlElementNames.InboxFolderPermissionLevel: _DelegateFolderPermission(),
    XmlElementNames.ContactsFolderPermissionLevel: _DelegateFolderPermission(),
    XmlElementNames.NotesFolderPermissionLevel: _DelegateFolderPermission(),
    XmlElementNames.JournalFolderPermissionLevel: _DelegateFolderPermission(),
  };

  /// <summary>
  /// Initializes a new instance of the <see cref="DelegatePermissions"/> class.
  /// </summary>
  DelegatePermissions() : super();

  /// <summary>
  /// Gets or sets the delegate user's permission on the principal's calendar.
  /// </summary>
  DelegateFolderPermissionLevel get CalendarFolderPermissionLevel =>
      _delegateFolderPermissions[XmlElementNames.CalendarFolderPermissionLevel]!
          .PermissionLevel;

  set CalendarFolderPermissionLevel(DelegateFolderPermissionLevel value) =>
      _delegateFolderPermissions[XmlElementNames.CalendarFolderPermissionLevel]!
              .PermissionLevel =
          value;

  /// <summary>
  /// Gets or sets the delegate user's permission on the principal's tasks folder.
  /// </summary>
  DelegateFolderPermissionLevel get TasksFolderPermissionLevel =>
      _delegateFolderPermissions[XmlElementNames.TasksFolderPermissionLevel]!
          .PermissionLevel;

  set TasksFolderPermissionLevel(DelegateFolderPermissionLevel value) =>
      _delegateFolderPermissions[XmlElementNames.TasksFolderPermissionLevel]!
              .PermissionLevel =
          value;

  /// <summary>
  /// Gets or sets the delegate user's permission on the principal's inbox.
  /// </summary>
  DelegateFolderPermissionLevel get InboxFolderPermissionLevel =>
      _delegateFolderPermissions[XmlElementNames.InboxFolderPermissionLevel]!
          .PermissionLevel;

  set InboxFolderPermissionLevel(DelegateFolderPermissionLevel value) =>
      _delegateFolderPermissions[XmlElementNames.InboxFolderPermissionLevel]!
              .PermissionLevel =
          value;

  /// <summary>
  /// Gets or sets the delegate user's permission on the principal's contacts folder.
  /// </summary>
  DelegateFolderPermissionLevel get ContactsFolderPermissionLevel =>
      _delegateFolderPermissions[XmlElementNames.ContactsFolderPermissionLevel]!
          .PermissionLevel;

  set ContactsFolderPermissionLevel(DelegateFolderPermissionLevel value) =>
      _delegateFolderPermissions[XmlElementNames.ContactsFolderPermissionLevel]!
              .PermissionLevel =
          value;

  /// <summary>
  /// Gets or sets the delegate user's permission on the principal's notes folder.
  /// </summary>
  DelegateFolderPermissionLevel get NotesFolderPermissionLevel =>
      _delegateFolderPermissions[XmlElementNames.NotesFolderPermissionLevel]!
          .PermissionLevel;

  set NotesFolderPermissionLevel(DelegateFolderPermissionLevel value) =>
      _delegateFolderPermissions[XmlElementNames.NotesFolderPermissionLevel]!
              .PermissionLevel =
          value;

  /// <summary>
  /// Gets or sets the delegate user's permission on the principal's journal folder.
  /// </summary>
  DelegateFolderPermissionLevel get JournalFolderPermissionLevel =>
      _delegateFolderPermissions[XmlElementNames.JournalFolderPermissionLevel]!
          .PermissionLevel;

  set JournalFolderPermissionLevel(DelegateFolderPermissionLevel value) =>
      _delegateFolderPermissions[XmlElementNames.JournalFolderPermissionLevel]!
              .PermissionLevel =
          value;

  /// <summary>
  /// Resets this instance.
  /// </summary>
  void Reset() {
    for (final delegateFolderPermission in _delegateFolderPermissions.values) {
      delegateFolderPermission.Reset();
    }
  }

  /// <summary>
  /// Tries to read element from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <returns>Returns true if element was read.</returns>
  @override
  Future<bool> TryReadElementFromXml(EwsServiceXmlReader reader) async {
    final delegateFolderPermission =
        _delegateFolderPermissions[reader.LocalName];

    if (delegateFolderPermission != null) {
      delegateFolderPermission.Initialize(
        (await reader.ReadElementValue<DelegateFolderPermissionLevel>())!,
      );
    }

    return delegateFolderPermission != null;
  }

  /// <summary>
  /// Writes elements to XML.
  /// </summary>
  /// <param name="writer">The writer.</param>
  @override
  void WriteElementsToXml(EwsServiceXmlWriter writer) {
    _WritePermissionToXml(
      writer,
      XmlElementNames.CalendarFolderPermissionLevel,
    );

    _WritePermissionToXml(writer, XmlElementNames.TasksFolderPermissionLevel);

    _WritePermissionToXml(writer, XmlElementNames.InboxFolderPermissionLevel);

    _WritePermissionToXml(
      writer,
      XmlElementNames.ContactsFolderPermissionLevel,
    );

    _WritePermissionToXml(writer, XmlElementNames.NotesFolderPermissionLevel);

    _WritePermissionToXml(writer, XmlElementNames.JournalFolderPermissionLevel);
  }

  /// <summary>
  /// Write permission to Xml.
  /// </summary>
  /// <param name="writer">The writer.</param>
  /// <param name="xmlElementName">The element name.</param>
  void _WritePermissionToXml(
    EwsServiceXmlWriter writer,
    String xmlElementName,
  ) {
    DelegateFolderPermissionLevel delegateFolderPermissionLevel =
        _delegateFolderPermissions[xmlElementName]!.PermissionLevel;

    // UpdateDelegate fails if Custom permission level is round tripped
    //
    if (delegateFolderPermissionLevel != DelegateFolderPermissionLevel.Custom) {
      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        xmlElementName,
        delegateFolderPermissionLevel,
      );
    }
  }

  /// <summary>
  /// Validates this instance for AddDelegate.
  /// </summary>
  void ValidateAddDelegate() {
    // If any folder permission is Custom, throw
    //
    if (_delegateFolderPermissions.values.any(
      (permission) =>
          permission.PermissionLevel == DelegateFolderPermissionLevel.Custom,
    )) {
      throw ServiceValidationException(
        "Strings.CannotSetDelegateFolderPermissionLevelToCustom",
      );
    }
  }

  /// <summary>
  /// Validates this instance for UpdateDelegate.
  /// </summary>
  void ValidateUpdateDelegate() {
    // If any folder permission was changed to custom, throw
    //
    if (_delegateFolderPermissions.values.any(
      (permission) =>
          permission.PermissionLevel == DelegateFolderPermissionLevel.Custom &&
          !permission.IsExistingPermissionLevelCustom,
    )) {
      throw ServiceValidationException(
        "Strings.CannotSetDelegateFolderPermissionLevelToCustom",
      );
    }
  }
}

/// <summary>
/// Represents a folder's DelegateFolderPermissionLevel
/// </summary>
class _DelegateFolderPermission {
  /// <summary>
  /// Intializes this DelegateFolderPermission.
  /// </summary>
  /// <param name="permissionLevel">The DelegateFolderPermissionLevel</param>
  void Initialize(DelegateFolderPermissionLevel permissionLevel) {
    PermissionLevel = permissionLevel;
    _isExistingPermissionLevelCustom =
        permissionLevel == DelegateFolderPermissionLevel.Custom;
  }

  /// <summary>
  /// Resets this DelegateFolderPermission.
  /// </summary>
  void Reset() {
    Initialize(DelegateFolderPermissionLevel.None);
  }

  /// <summary>
  /// Gets or sets the delegate user's permission on a principal's folder.
  /// </summary>
  DelegateFolderPermissionLevel PermissionLevel =
      DelegateFolderPermissionLevel.None;

  bool _isExistingPermissionLevelCustom = false;

  /// <summary>
  /// Gets IsExistingPermissionLevelCustom.
  /// </summary>
  bool get IsExistingPermissionLevelCustom => _isExistingPermissionLevelCustom;
}
