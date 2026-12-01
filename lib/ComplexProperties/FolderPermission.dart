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
import 'package:ews/ComplexProperties/UserId.dart' as property;
import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/EwsServiceXmlWriter.dart';
import 'package:ews/Core/EwsUtilities.dart';
import 'package:ews/Core/LazyMember.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/FolderPermissionLevel.dart';
import 'package:ews/Enumerations/FolderPermissionReadAccess.dart';
import 'package:ews/Enumerations/PermissionScope.dart';
import 'package:ews/Enumerations/StandardUser.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/Exceptions/ServiceLocalException.dart';
import 'package:ews/Exceptions/ServiceValidationException.dart';

/// <summary>
/// Represents a permission on a folder.
/// </summary>
class FolderPermission extends ComplexProperty {
  static final LazyMember<Map<FolderPermissionLevel, FolderPermission>>
  _defaultPermissions =
      LazyMember<Map<FolderPermissionLevel, FolderPermission>>(() {
        Map<FolderPermissionLevel, FolderPermission> result =
            <FolderPermissionLevel, FolderPermission>{};

        FolderPermission permission = FolderPermission();
        permission._canCreateItems = false;
        permission._canCreateSubFolders = false;
        permission._deleteItems = PermissionScope.None;
        permission._editItems = PermissionScope.None;
        permission._isFolderContact = false;
        permission._isFolderOwner = false;
        permission._isFolderVisible = false;
        permission._readItems = FolderPermissionReadAccess.None;

        result[FolderPermissionLevel.None] = permission;

        permission = FolderPermission();
        permission._canCreateItems = true;
        permission._canCreateSubFolders = false;
        permission._deleteItems = PermissionScope.None;
        permission._editItems = PermissionScope.None;
        permission._isFolderContact = false;
        permission._isFolderOwner = false;
        permission._isFolderVisible = true;
        permission._readItems = FolderPermissionReadAccess.None;

        result[FolderPermissionLevel.Contributor] = permission;

        permission = FolderPermission();
        permission._canCreateItems = false;
        permission._canCreateSubFolders = false;
        permission._deleteItems = PermissionScope.None;
        permission._editItems = PermissionScope.None;
        permission._isFolderContact = false;
        permission._isFolderOwner = false;
        permission._isFolderVisible = true;
        permission._readItems = FolderPermissionReadAccess.FullDetails;

        result[FolderPermissionLevel.Reviewer] = permission;

        permission = FolderPermission();
        permission._canCreateItems = true;
        permission._canCreateSubFolders = false;
        permission._deleteItems = PermissionScope.Owned;
        permission._editItems = PermissionScope.None;
        permission._isFolderContact = false;
        permission._isFolderOwner = false;
        permission._isFolderVisible = true;
        permission._readItems = FolderPermissionReadAccess.FullDetails;

        result[FolderPermissionLevel.NoneditingAuthor] = permission;

        permission = FolderPermission();
        permission._canCreateItems = true;
        permission._canCreateSubFolders = false;
        permission._deleteItems = PermissionScope.Owned;
        permission._editItems = PermissionScope.Owned;
        permission._isFolderContact = false;
        permission._isFolderOwner = false;
        permission._isFolderVisible = true;
        permission._readItems = FolderPermissionReadAccess.FullDetails;

        result[FolderPermissionLevel.Author] = permission;

        permission = FolderPermission();
        permission._canCreateItems = true;
        permission._canCreateSubFolders = true;
        permission._deleteItems = PermissionScope.Owned;
        permission._editItems = PermissionScope.Owned;
        permission._isFolderContact = false;
        permission._isFolderOwner = false;
        permission._isFolderVisible = true;
        permission._readItems = FolderPermissionReadAccess.FullDetails;

        result[FolderPermissionLevel.PublishingAuthor] = permission;

        permission = FolderPermission();
        permission._canCreateItems = true;
        permission._canCreateSubFolders = false;
        permission._deleteItems = PermissionScope.All;
        permission._editItems = PermissionScope.All;
        permission._isFolderContact = false;
        permission._isFolderOwner = false;
        permission._isFolderVisible = true;
        permission._readItems = FolderPermissionReadAccess.FullDetails;

        result[FolderPermissionLevel.Editor] = permission;

        permission = FolderPermission();
        permission._canCreateItems = true;
        permission._canCreateSubFolders = true;
        permission._deleteItems = PermissionScope.All;
        permission._editItems = PermissionScope.All;
        permission._isFolderContact = false;
        permission._isFolderOwner = false;
        permission._isFolderVisible = true;
        permission._readItems = FolderPermissionReadAccess.FullDetails;

        result[FolderPermissionLevel.PublishingEditor] = permission;

        permission = FolderPermission();
        permission._canCreateItems = true;
        permission._canCreateSubFolders = true;
        permission._deleteItems = PermissionScope.All;
        permission._editItems = PermissionScope.All;
        permission._isFolderContact = true;
        permission._isFolderOwner = true;
        permission._isFolderVisible = true;
        permission._readItems = FolderPermissionReadAccess.FullDetails;

        result[FolderPermissionLevel.Owner] = permission;

        permission = FolderPermission();
        permission._canCreateItems = false;
        permission._canCreateSubFolders = false;
        permission._deleteItems = PermissionScope.None;
        permission._editItems = PermissionScope.None;
        permission._isFolderContact = false;
        permission._isFolderOwner = false;
        permission._isFolderVisible = false;
        permission._readItems = FolderPermissionReadAccess.TimeOnly;

        result[FolderPermissionLevel.FreeBusyTimeOnly] = permission;

        permission = FolderPermission();
        permission._canCreateItems = false;
        permission._canCreateSubFolders = false;
        permission._deleteItems = PermissionScope.None;
        permission._editItems = PermissionScope.None;
        permission._isFolderContact = false;
        permission._isFolderOwner = false;
        permission._isFolderVisible = false;
        permission._readItems =
            FolderPermissionReadAccess.TimeAndSubjectAndLocation;

        result[FolderPermissionLevel.FreeBusyTimeAndSubjectAndLocation] =
            permission;

        return result;
      });

  /// <summary>
  /// Variants of pre-defined permission levels that Outlook also displays with the same levels.
  /// </summary>
  static final LazyMember<List<FolderPermission>> _levelVariants =
      LazyMember<List<FolderPermission>>(() {
        List<FolderPermission> results = <FolderPermission>[];

        FolderPermission permissionNone = FolderPermission
            ._defaultPermissions
            .Member![FolderPermissionLevel.None]!;
        FolderPermission permissionOwner = FolderPermission
            ._defaultPermissions
            .Member![FolderPermissionLevel.Owner]!;

        // PermissionLevelNoneOption1
        FolderPermission permission = permissionNone.Clone();
        permission._isFolderVisible = true;
        results.add(permission);

        // PermissionLevelNoneOption2
        permission = permissionNone.Clone();
        permission._isFolderContact = true;
        results.add(permission);

        // PermissionLevelNoneOption3
        permission = permissionNone.Clone();
        permission._isFolderContact = true;
        permission._isFolderVisible = true;
        results.add(permission);

        // PermissionLevelOwnerOption1
        permission = permissionOwner.Clone();
        permission._isFolderContact = false;
        results.add(permission);

        return results;
      });

  property.UserId? _userId;

  bool? _canCreateItems;

  bool? _canCreateSubFolders;

  bool? _isFolderOwner;

  bool? _isFolderVisible;

  bool? _isFolderContact;

  PermissionScope? _editItems;

  PermissionScope? _deleteItems;

  FolderPermissionReadAccess? _readItems;

  FolderPermissionLevel? _permissionLevel;

  /// <summary>
  /// Determines whether the specified folder permission is the same as this one. The comparison
  /// does not take property.UserId and PermissionLevel into consideration.
  /// </summary>
  /// <param name="permission">The folder permission to compare with this folder permission.</param>
  /// <returns>
  /// True is the specified folder permission is equal to this one, false otherwise.
  /// </returns>
  bool _IsEqualTo(FolderPermission permission) {
    return CanCreateItems == permission.CanCreateItems &&
        CanCreateSubFolders == permission.CanCreateSubFolders &&
        IsFolderContact == permission.IsFolderContact &&
        IsFolderVisible == permission.IsFolderVisible &&
        IsFolderOwner == permission.IsFolderOwner &&
        EditItems == permission.EditItems &&
        DeleteItems == permission.DeleteItems &&
        ReadItems == permission.ReadItems;
  }

  /// <summary>
  /// Create a copy of this FolderPermission instance.
  /// </summary>
  /// <returns>
  /// Clone of this instance.
  /// </returns>
  //        /* private */ FolderPermission Clone()
  //        {
  //            return (FolderPermission)this.MemberwiseClone();
  //        }

  /// <summary>
  /// Determines the permission level of this folder permission based on its individual settings,
  /// and sets the PermissionLevel property accordingly.
  /// </summary>
  void _AdjustPermissionLevel() {
    for (MapEntry<FolderPermissionLevel, FolderPermission> keyValuePair
        in _defaultPermissions.Member!.entries) {
      if (_IsEqualTo(keyValuePair.value)) {
        _permissionLevel = keyValuePair.key;
        return;
      }
    }

    _permissionLevel = FolderPermissionLevel.Custom;
  }

  /// <summary>
  /// Copies the values of the individual permissions of the specified folder permission
  /// to this folder permissions.
  /// </summary>
  /// <param name="permission">The folder permission to copy the values from.</param>
  void _AssignIndividualPermissions(FolderPermission permission) {
    _canCreateItems = permission.CanCreateItems;
    _canCreateSubFolders = permission.CanCreateSubFolders;
    _isFolderContact = permission.IsFolderContact;
    _isFolderOwner = permission.IsFolderOwner;
    _isFolderVisible = permission.IsFolderVisible;
    _editItems = permission.EditItems;
    _deleteItems = permission.DeleteItems;
    _readItems = permission.ReadItems;
  }

  /// <summary>
  /// Initializes a new instance of the <see cref="FolderPermission"/> class.
  /// </summary>
  FolderPermission() : super() {
    _userId = property.UserId();
  }

  /// <summary>
  /// Initializes a new instance of the <see cref="FolderPermission"/> class.
  /// </summary>
  /// <param name="property.UserId">The Id of the user  the permission applies to.</param>
  /// <param name="permissionLevel">The level of the permission.</param>
  FolderPermission.withUserUd(
    property.UserId userId,
    FolderPermissionLevel permissionLevel,
  ) {
    EwsUtilities.ValidateParam(property.UserId, "property.UserId");

    UserId = userId;
    PermissionLevel = permissionLevel;
  }

  /// <summary>
  /// Initializes a new instance of the <see cref="FolderPermission"/> class.
  /// </summary>
  /// <param name="primarySmtpAddress">The primary SMTP address of the user the permission applies to.</param>
  /// <param name="permissionLevel">The level of the permission.</param>
  FolderPermission.withSmtpAddress(
    String? primarySmtpAddress,
    FolderPermissionLevel permissionLevel,
  ) {
    UserId = property.UserId.withSmtpAddress(primarySmtpAddress);
    PermissionLevel = permissionLevel;
  }

  /// <summary>
  /// Initializes a new instance of the <see cref="FolderPermission"/> class.
  /// </summary>
  /// <param name="standardUser">The standard user the permission applies to.</param>
  /// <param name="permissionLevel">The level of the permission.</param>
  FolderPermission.withStandardUser(
    StandardUser standardUser,
    FolderPermissionLevel permissionLevel,
  ) {
    UserId = property.UserId.withStandardUser(standardUser);
    PermissionLevel = permissionLevel;
  }

  FolderPermission Clone() {
    // todo("implement correct clone")
    return FolderPermission();
  }

  /// <summary>
  /// Validates this instance.
  /// </summary>
  /// <param name="isCalendarFolder">if set to <c>true</c> calendar permissions are allowed.</param>
  /// <param name="permissionIndex">Index of the permission.</param>
  void ValidateWithPermissionIndex(bool isCalendarFolder, int permissionIndex) {
    // Check property.UserId
    if (!_userId!.IsValid()) {
      throw ServiceValidationException("""string.Format(
                        Strings.FolderPermissionHasInvalidproperty.UserId,
                        permissionIndex)""");
    }

    // If this permission is to be used for a non-calendar folder make sure that read access and permission level aren't set to Calendar-only values
    if (!isCalendarFolder) {
      if ((_readItems ==
              FolderPermissionReadAccess.TimeAndSubjectAndLocation) ||
          (_readItems == FolderPermissionReadAccess.TimeOnly)) {
        throw ServiceLocalException("""string.Format(
                            Strings.ReadAccessInvalidForNonCalendarFolder,
                            this.readItems""");
      }

      if ((_permissionLevel ==
              FolderPermissionLevel.FreeBusyTimeAndSubjectAndLocation) ||
          (_permissionLevel == FolderPermissionLevel.FreeBusyTimeOnly)) {
        throw ServiceLocalException("""string.Format(
                            Strings.PermissionLevelInvalidForNonCalendarFolder,
                            this.permissionLevel)""");
      }
    }
  }

  /// <summary>
  /// Gets the Id of the user the permission applies to.
  /// </summary>
  property.UserId? get UserId => _userId;

  set UserId(property.UserId? value) {
    if (_userId != null) {
      _userId!.removeChangeEvent(PropertyChanged);
    }

    if (CanSetFieldValue(_userId, value)) {
      _userId = value;
      Changed();
    }

    if (UserId != null) {
      UserId!.addOnChangeEvent(PropertyChanged);
    }
  }

  /// <summary>
  /// Gets or sets a value indicating whether the user can create new items.
  /// </summary>
  bool? get CanCreateItems => _canCreateItems;

  set CanCreateItems(bool? value) {
    if (CanSetFieldValue(_canCreateItems, value)) {
      _canCreateItems = value;
      Changed();
    }
    _AdjustPermissionLevel();
  }

  /// <summary>
  /// Gets or sets a value indicating whether the user can create sub-folders.
  /// </summary>
  bool? get CanCreateSubFolders => _canCreateSubFolders;

  set CanCreateSubFolders(bool? value) {
    if (CanSetFieldValue(_canCreateSubFolders, value)) {
      _canCreateSubFolders = value;
      Changed();
    }
    _AdjustPermissionLevel();
  }

  /// <summary>
  /// Gets or sets a value indicating whether the user owns the folder.
  /// </summary>
  bool? get IsFolderOwner => _isFolderOwner;

  set IsFolderOwner(bool? value) {
    if (CanSetFieldValue(_isFolderOwner, value)) {
      _isFolderOwner = value;
      Changed();
    }
    _AdjustPermissionLevel();
  }

  /// <summary>
  /// Gets or sets a value indicating whether the folder is visible to the user.
  /// </summary>
  bool? get IsFolderVisible => _isFolderVisible;

  set IsFolderVisible(bool? value) {
    if (CanSetFieldValue(_isFolderVisible, value)) {
      _isFolderVisible = value;
      Changed();
    }
    _AdjustPermissionLevel();
  }

  /// <summary>
  /// Gets or sets a value indicating whether the user is a contact for the folder.
  /// </summary>
  bool? get IsFolderContact => _isFolderContact;

  set IsFolderContact(bool? value) {
    if (CanSetFieldValue(_isFolderContact, value)) {
      _isFolderContact = value;
      Changed();
    }
    _AdjustPermissionLevel();
  }

  /// <summary>
  /// Gets or sets a value indicating if/how the user can edit existing items.
  /// </summary>
  PermissionScope? get EditItems => _editItems;

  set EditItems(PermissionScope? value) {
    if (CanSetFieldValue(_editItems, value)) {
      _editItems = value;
      Changed();
    }
    _AdjustPermissionLevel();
  }

  /// <summary>
  /// Gets or sets a value indicating if/how the user can delete existing items.
  /// </summary>
  PermissionScope? get DeleteItems => _deleteItems;

  set DeleteItems(PermissionScope? value) {
    if (CanSetFieldValue(_deleteItems, value)) {
      _deleteItems = value;
      Changed();
    }
    _AdjustPermissionLevel();
  }

  FolderPermissionReadAccess? get ReadItems => _readItems;

  /// <summary>
  /// Gets or sets the read items access permission.
  /// </summary>
  set ReadItems(FolderPermissionReadAccess? value) {
    if (CanSetFieldValue(_readItems, value)) {
      _readItems = value;
      Changed();
    }
    _AdjustPermissionLevel();
  }

  /// <summary>
  /// Gets or sets the permission level.
  /// </summary>
  FolderPermissionLevel? get PermissionLevel => _permissionLevel;

  set PermissionLevel(FolderPermissionLevel? value) {
    if (_permissionLevel != value) {
      if (value == FolderPermissionLevel.Custom) {
        throw ServiceLocalException("Strings.CannotSetPermissionLevelToCustom");
      }

      _AssignIndividualPermissions(_defaultPermissions.Member![value!]!);
      if (CanSetFieldValue(_permissionLevel, value)) {
        _permissionLevel = value;
        Changed();
      }
    }
  }

  /// <summary>
  /// Gets the permission level that Outlook would display for this folder permission.
  /// </summary>
  FolderPermissionLevel? get DisplayPermissionLevel {
    // If permission level is set to Custom, see if there's a variant
    // that Outlook would map to the same permission level.
    if (_permissionLevel == FolderPermissionLevel.Custom) {
      for (FolderPermission variant
          in FolderPermission._levelVariants.Member!) {
        if (_IsEqualTo(variant)) {
          return variant.PermissionLevel;
        }
      }
    }

    return _permissionLevel;
  }

  /// <summary>
  /// Property was changed.
  /// </summary>
  /// <param name="complexProperty">The complex property.</param>
  /* private */
  void PropertyChanged(ComplexProperty complexProperty) {
    Changed();
  }

  /// <summary>
  /// Tries to read element from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <returns>True if element was read.</returns>
  @override
  Future<bool> TryReadElementFromXml(EwsServiceXmlReader reader) async {
    switch (reader.LocalName) {
      case XmlElementNames.UserId:
        UserId = property.UserId();
        await UserId!.LoadFromXml(reader, reader.LocalName);
        return true;
      case XmlElementNames.CanCreateItems:
        _canCreateItems = await reader.ReadValue<bool>();
        return true;
      case XmlElementNames.CanCreateSubFolders:
        _canCreateSubFolders = await reader.ReadValue<bool>();
        return true;
      case XmlElementNames.IsFolderOwner:
        _isFolderOwner = await reader.ReadValue<bool>();
        return true;
      case XmlElementNames.IsFolderVisible:
        _isFolderVisible = await reader.ReadValue<bool>();
        return true;
      case XmlElementNames.IsFolderContact:
        _isFolderContact = await reader.ReadValue<bool>();
        return true;
      case XmlElementNames.EditItems:
        _editItems = await reader.ReadValue<PermissionScope>();
        return true;
      case XmlElementNames.DeleteItems:
        _deleteItems = await reader.ReadValue<PermissionScope>();
        return true;
      case XmlElementNames.ReadItems:
        _readItems = await reader.ReadValue<FolderPermissionReadAccess>();
        return true;
      case XmlElementNames.PermissionLevel:
      case XmlElementNames.CalendarPermissionLevel:
        _permissionLevel = await reader.ReadValue<FolderPermissionLevel>();
        return true;
      default:
        return false;
    }
  }

  /// <summary>
  /// Loads from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <param name="xmlNamespace">The XML namespace.</param>
  /// <param name="xmlElementName">Name of the XML element.</param>
  @override
  Future<void> LoadFromXmlWithNamespace(
    EwsServiceXmlReader reader,
    XmlNamespace xmlNamespace,
    String? xmlElementName,
  ) async {
    await super.LoadFromXmlWithNamespace(reader, xmlNamespace, xmlElementName);

    _AdjustPermissionLevel();
  }

  /// <summary>
  /// Writes elements to XML.
  /// </summary>
  /// <param name="writer">The writer.</param>
  /// <param name="isCalendarFolder">If true, this permission is for a calendar folder.</param>
  void WriteElementsToXmlWithCalendar(
    EwsServiceXmlWriter writer,
    bool isCalendarFolder,
  ) {
    if (_userId != null) {
      _userId!.WriteToXml(writer, XmlElementNames.UserId);
    }

    if (PermissionLevel == FolderPermissionLevel.Custom) {
      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.CanCreateItems,
        CanCreateItems,
      );

      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.CanCreateSubFolders,
        CanCreateSubFolders,
      );

      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.IsFolderOwner,
        IsFolderOwner,
      );

      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.IsFolderVisible,
        IsFolderVisible,
      );

      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.IsFolderContact,
        IsFolderContact,
      );

      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.EditItems,
        EditItems,
      );

      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.DeleteItems,
        DeleteItems,
      );

      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.ReadItems,
        ReadItems,
      );
    }

    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      isCalendarFolder
          ? XmlElementNames.CalendarPermissionLevel
          : XmlElementNames.PermissionLevel,
      PermissionLevel,
    );
  }

  /// <summary>
  /// Writes to XML.
  /// </summary>
  /// <param name="writer">The writer.</param>
  /// <param name="xmlElementName">Name of the XML element.</param>
  /// <param name="isCalendarFolder">If true, this permission is for a calendar folder.</param>
  void WriteToXmlWithElementNameAndCalendar(
    EwsServiceXmlWriter writer,
    String xmlElementName,
    bool isCalendarFolder,
  ) {
    writer.WriteStartElement(Namespace, xmlElementName);
    WriteAttributesToXml(writer);
    WriteElementsToXmlWithCalendar(writer, isCalendarFolder);
    writer.WriteEndElement();
  }
}
