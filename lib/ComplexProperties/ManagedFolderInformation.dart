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
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/misc/OutParam.dart';

/// <summary>
/// Represents information for a managed folder.
/// </summary>
class ManagedFolderInformation extends ComplexProperty {
  bool? _canDelete;

  bool? _canRenameOrMove;

  bool? _mustDisplayComment;

  bool? _hasQuota;

  bool? _isManagedFoldersRoot;

  String? _managedFolderId;

  String? _comment;

  int? _storageQuota;

  int? _folderSize;

  String? _homePage;

  /// <summary>
  /// Initializes a new instance of the <see cref="ManagedFolderInformation"/> class.
  /// </summary>
  ManagedFolderInformation() : super();

  /// <summary>
  /// Tries to read element from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <returns>True if element was read.</returns>
  @override
  Future<bool> TryReadElementFromXml(EwsServiceXmlReader reader) async {
    switch (reader.LocalName) {
      case XmlElementNames.CanDelete:
        _canDelete = await reader.ReadValue<bool>();
        return true;
      case XmlElementNames.CanRenameOrMove:
        _canRenameOrMove = await reader.ReadValue<bool>();
        return true;
      case XmlElementNames.MustDisplayComment:
        _mustDisplayComment = await reader.ReadValue<bool>();
        return true;
      case XmlElementNames.HasQuota:
        _hasQuota = await reader.ReadValue<bool>();
        return true;
      case XmlElementNames.IsManagedFoldersRoot:
        _isManagedFoldersRoot = await reader.ReadValue<bool>();
        return true;
      case XmlElementNames.ManagedFolderId:
        _managedFolderId = await reader.ReadValue<String>();
        return true;
      case XmlElementNames.Comment:
        OutParam<String> commentOutParam = OutParam<String>();
        if (await reader.TryReadValue(commentOutParam)) {
          _comment = commentOutParam.param;
        }
        return true;
      case XmlElementNames.StorageQuota:
        _storageQuota = await reader.ReadValue<int>();
        return true;
      case XmlElementNames.FolderSize:
        _folderSize = await reader.ReadValue<int>();
        return true;
      case XmlElementNames.HomePage:
        OutParam<String> homePageOutParam = OutParam<String>();
        if (await reader.TryReadValue(homePageOutParam)) {
          _homePage = homePageOutParam.param;
        }
        return true;
      default:
        return false;
    }
  }

  /// <summary>
  /// Gets a value indicating whether the user can delete objects in the folder.
  /// </summary>
  bool? get CanDelete => _canDelete;

  /// <summary>
  /// Gets a value indicating whether the user can rename or move objects in the folder.
  /// </summary>
  bool? get CanRenameOrMove => _canRenameOrMove;

  /// <summary>
  /// Gets a value indicating whether the client application must display the Comment property to the user.
  /// </summary>
  bool? get MustDisplayComment => _mustDisplayComment;

  /// <summary>
  /// Gets a value indicating whether the folder has a quota.
  /// </summary>
  bool? get HasQuota => _hasQuota;

  /// <summary>
  /// Gets a value indicating whether the folder is the root of the managed folder hierarchy.
  /// </summary>
  bool? get IsManagedFoldersRoot => _isManagedFoldersRoot;

  /// <summary>
  /// Gets the Managed Folder Id of the folder.
  /// </summary>
  String? get ManagedFolderId => _managedFolderId;

  /// <summary>
  /// Gets the comment associated with the folder.
  /// </summary>
  String? get Comment => _comment;

  /// <summary>
  /// Gets the storage quota of the folder.
  /// </summary>
  int? get StorageQuota => _storageQuota;

  /// <summary>
  /// Gets the size of the folder.
  /// </summary>
  int? get FolderSize => _folderSize;

  /// <summary>
  /// Gets the home page associated with the folder.
  /// </summary>
  String? get HomePage => _homePage;
}
