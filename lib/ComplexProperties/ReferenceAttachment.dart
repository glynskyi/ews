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

import 'package:ews/ComplexProperties/Attachment.dart';
import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/EwsServiceXmlWriter.dart';
import 'package:ews/Core/EwsUtilities.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/ExchangeVersion.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';

/// <summary>
/// Represents an attachment by reference.
/// </summary>
class ReferenceAttachment extends Attachment {
  /// <summary>
  /// The AttachLongPathName of the attachment.
  /// </summary>
  String? _attachLongPathName;

  /// <summary>
  /// The ProviderType of the attachment.
  /// </summary>
  String? _providerType;

  /// <summary>
  /// The ProviderEndpointUrl of the attachment.
  /// </summary>
  String? _providerEndpointUrl;

  /// <summary>
  /// The AttachmentThumbnailUrl of the attachment.
  /// </summary>
  String? _attachmentThumbnailUrl;

  /// <summary>
  /// The AttachmentPreviewUrl of the attachment.
  /// </summary>
  String? _attachmentPreviewUrl;

  /// <summary>
  /// The PermissionType of the attachment.
  /// </summary>
  int? _permissionType;

  /// <summary>
  /// The AttachmentIsFolder of the attachment.
  /// </summary>
  bool? _attachmentIsFolder;

  /// <summary>
  /// Initializes a new instance of the <see cref="ReferenceAttachment"/> class.
  /// </summary>
  /// <param name="owner">The owner.</param>
  ReferenceAttachment.withOwner(super.owner) : super.withOwner() {
    EwsUtilities.ValidateClassVersion(
      Owner!.Service,
      ExchangeVersion.Exchange2015,
      runtimeType.toString(),
    );
  }

  /// <summary>
  /// Gets the name of the XML element.
  /// </summary>
  /// <returns>XML element name.</returns>
  @override
  String GetXmlElementName() {
    return XmlElementNames.ReferenceAttachment;
  }

  /// <summary>
  /// Tries to read element from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <returns>True if element was read.</returns>
  @override
  Future<bool> TryReadElementFromXml(EwsServiceXmlReader reader) async {
    bool result = await super.TryReadElementFromXml(reader);

    if (!result) {
      if (reader.LocalName == XmlElementNames.AttachLongPathName) {
        _attachLongPathName = await reader.ReadElementValue<String>();
        return true;
      }

      if (reader.LocalName == XmlElementNames.ProviderType) {
        _providerType = await reader.ReadElementValue<String>();
        return true;
      }

      if (reader.LocalName == XmlElementNames.ProviderEndpointUrl) {
        _providerEndpointUrl = await reader.ReadElementValue<String>();
        return true;
      }

      if (reader.LocalName == XmlElementNames.AttachmentThumbnailUrl) {
        _attachmentThumbnailUrl = await reader.ReadElementValue<String>();
        return true;
      }

      if (reader.LocalName == XmlElementNames.AttachmentPreviewUrl) {
        _attachmentPreviewUrl = await reader.ReadElementValue<String>();
        return true;
      }

      if (reader.LocalName == XmlElementNames.PermissionType) {
        _permissionType = await reader.ReadElementValue<int>();
        return true;
      }

      if (reader.LocalName == XmlElementNames.AttachmentIsFolder) {
        _attachmentIsFolder = await reader.ReadElementValue<bool>();
        return true;
      }
    }

    return result;
  }

  /// <summary>
  /// For ReferenceAttachment, the only thing need to patch is the AttachmentId.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <returns>True if element was read.</returns>
  @override
  Future<bool> TryReadElementFromXmlToPatch(EwsServiceXmlReader reader) async {
    return super.TryReadElementFromXml(reader);
  }

  /// <summary>
  /// Writes elements and content to XML.
  /// </summary>
  /// <param name="writer">The writer.</param>
  @override
  void WriteElementsToXml(EwsServiceXmlWriter writer) {
    super.WriteElementsToXml(writer);

    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.AttachLongPathName,
      AttachmentLongPathName,
    );
    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.ProviderType,
      ProviderType,
    );
    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.ProviderEndpointUrl,
      ProviderEndpointUrl,
    );
    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.AttachmentThumbnailUrl,
      AttachmentThumbnailUrl,
    );
    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.AttachmentPreviewUrl,
      AttachmentPreviewUrl,
    );
    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.PermissionType,
      PermissionType,
    );
    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.AttachmentIsFolder,
      AttachmentIsFolder,
    );
  }

  /// <summary>
  /// Gets or sets a fully-qualified path identifying the attachment.
  /// </summary>
  String? get AttachmentLongPathName => _attachLongPathName;

  set AttachmentLongPathName(String? value) {
    if (CanSetFieldValue(_attachLongPathName, value)) {
      _attachLongPathName = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets the type of the attachment provider.
  /// </summary>
  String? get ProviderType => _providerType;

  set ProviderType(String? value) {
    if (CanSetFieldValue(_providerType, value)) {
      _providerType = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets the URL of the attachment provider.
  /// </summary>
  String? get ProviderEndpointUrl => _providerEndpointUrl;

  set ProviderEndpointUrl(String? value) {
    if (CanSetFieldValue(_providerEndpointUrl, value)) {
      _providerEndpointUrl = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets the URL of the attachment thumbnail.
  /// </summary>
  String? get AttachmentThumbnailUrl => _attachmentThumbnailUrl;

  set AttachmentThumbnailUrl(String? value) {
    if (CanSetFieldValue(_attachmentThumbnailUrl, value)) {
      _attachmentThumbnailUrl = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets the URL of the attachment preview.
  /// </summary>
  String? get AttachmentPreviewUrl => _attachmentPreviewUrl;

  set AttachmentPreviewUrl(String? value) {
    if (CanSetFieldValue(_attachmentPreviewUrl, value)) {
      _attachmentPreviewUrl = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets the permission of the attachment.
  /// </summary>
  int? get PermissionType => _permissionType;

  set PermissionType(int? value) {
    if (CanSetFieldValue(_permissionType, value)) {
      _permissionType = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets a value indicating whether the attachment points to a folder.
  /// </summary>
  bool? get AttachmentIsFolder => _attachmentIsFolder;

  set AttachmentIsFolder(bool? value) {
    if (CanSetFieldValue(_attachmentIsFolder, value)) {
      _attachmentIsFolder = value;
      Changed();
    }
  }
}
