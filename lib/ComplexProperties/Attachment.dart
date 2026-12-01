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

import 'package:ews/ComplexProperties/ComplexProperty.dart';
import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/EwsServiceXmlWriter.dart';
import 'package:ews/Core/EwsUtilities.dart';
import 'package:ews/Core/ExchangeService.dart';
import 'package:ews/Core/ServiceObjects/Items/Item.dart';
import 'package:ews/Core/XmlAttributeNames.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/BodyType.dart';
import 'package:ews/Enumerations/ExchangeVersion.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/Exceptions/InvalidOperationException.dart';
import 'package:ews/PropertyDefinitions/PropertyDefinitionBase.dart';
import 'package:ews/misc/StringUtils.dart';

/// <summary>
/// Represents an attachment to an item.
/// </summary>
abstract class Attachment extends ComplexProperty {
  Item? _owner;
  String? _id;
  String? _name;
  String? _contentType;
  String? _contentId;
  String? _contentLocation;
  int? _size;
  core.DateTime? _lastModifiedTime;
  bool? _isInline;
  final ExchangeService _service;

  /// <summary>
  /// Initializes a new instance of the <see cref="Attachment"/> class.
  /// </summary>
  /// <param name="owner">The owner.</param>
  Attachment.withOwner(Item owner) : _service = owner.Service {
    _owner = owner;
  }

  /// <summary>
  /// Initializes a new instance of the <see cref="Attachment"/> class.
  /// </summary>
  /// <param name="service">The service.</param>
  Attachment.withExchangeService(this._service);

  /// <summary>
  /// Throws exception if this is not a new service object.
  /// </summary>
  void ThrowIfThisIsNotNew() {
    if (!IsNew) {
      throw InvalidOperationException("Strings.AttachmentCannotBeUpdated");
    }
  }

  /// <summary>
  /// Sets value of field.
  /// </summary>
  /// <remarks>
  /// We override the base implementation. Attachments cannot be modified so any attempts
  /// the change a property on an existing attachment is an error.
  /// </remarks>
  /// <typeparam name="T">Field type.</typeparam>
  /// <param name="field">The field.</param>
  /// <param name="value">The value.</param>
  @override
  bool CanSetFieldValue<T>(T field, T value) {
    ThrowIfThisIsNotNew();
    return super.CanSetFieldValue<T>(field, value);
  }

  /// <summary>
  /// Gets the Id of the attachment.
  /// </summary>
  String? get Id => _id;

  set Id(String? value) {
    _id = value;
  }

  /// <summary>
  /// Gets or sets the name of the attachment.
  /// </summary>
  String? get Name => _name;

  set Name(String? value) {
    if (CanSetFieldValue(_name, value)) {
      _name = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets the content type of the attachment.
  /// </summary>
  String? get ContentType => _contentType;

  set ContentType(String? value) {
    if (CanSetFieldValue(_contentType, value)) {
      _contentType = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets the content Id of the attachment. ContentId can be used as a custom way to identify
  /// an attachment in order to reference it from within the body of the item the attachment belongs to.
  /// </summary>
  String? get ContentId => _contentId;

  set ContentId(String? value) {
    if (CanSetFieldValue(_contentId, value)) {
      _contentId = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets the content location of the attachment. ContentLocation can be used to associate
  /// an attachment with a Url defining its location on the Web.
  /// </summary>
  String? get ContentLocation => _contentLocation;

  set ContentLocation(String? value) {
    if (CanSetFieldValue(_contentLocation, value)) {
      _contentLocation = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets the size of the attachment.
  /// </summary>
  int? get Size {
    EwsUtilities.ValidatePropertyVersion(
      _service,
      ExchangeVersion.Exchange2010,
      "Size",
    );

    return _size;
  }

  set Size(int? value) {
    EwsUtilities.ValidatePropertyVersion(
      _service,
      ExchangeVersion.Exchange2010,
      "Size",
    );
    if (CanSetFieldValue(_size, value)) {
      _size = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets the date and time when this attachment was last modified.
  /// </summary>
  core.DateTime? get LastModifiedTime {
    EwsUtilities.ValidatePropertyVersion(
      _service,
      ExchangeVersion.Exchange2010,
      "LastModifiedTime",
    );

    return _lastModifiedTime;
  }

  set DateTime(core.DateTime value) {
    EwsUtilities.ValidatePropertyVersion(
      _service,
      ExchangeVersion.Exchange2010,
      "LastModifiedTime",
    );

    if (CanSetFieldValue(_lastModifiedTime, value)) {
      _lastModifiedTime = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets a value indicating whether this is an inline attachment.
  /// Inline attachments are not visible to end users.
  /// </summary>
  bool? get IsInline {
    EwsUtilities.ValidatePropertyVersion(
      _service,
      ExchangeVersion.Exchange2010,
      "IsInline",
    );

    return _isInline;
  }

  set IsInline(bool? value) {
    EwsUtilities.ValidatePropertyVersion(
      _service,
      ExchangeVersion.Exchange2010,
      "IsInline",
    );

    if (CanSetFieldValue(_isInline, value)) {
      _isInline = value;
      Changed();
    }
  }

  /// <summary>
  /// True if the attachment has not yet been saved, false otherwise.
  /// </summary>
  bool get IsNew => StringUtils.IsNullOrEmpty(Id);

  /// <summary>
  /// Gets the owner of the attachment.
  /// </summary>
  Item? get Owner => _owner;

  /// <summary>
  /// Gets the related exchange service.
  /// </summary>
  ExchangeService get Service => _service;

  /// <summary>
  /// Gets the name of the XML element.
  /// </summary>
  /// <returns>XML element name.</returns>
  String GetXmlElementName();

  /// <summary>
  /// Tries to read element from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <returns>True if element was read.</returns>
  @override
  Future<bool> TryReadElementFromXml(EwsServiceXmlReader reader) async {
    switch (reader.LocalName) {
      case XmlElementNames.AttachmentId:
        _id = reader.ReadAttributeValue(XmlAttributeNames.Id);

        if (Owner != null) {
          String? rootItemChangeKey = reader.ReadAttributeValue(
            XmlAttributeNames.RootItemChangeKey,
          );

          if (!StringUtils.IsNullOrEmpty(rootItemChangeKey)) {
            Owner!.RootItemId!.ChangeKey = rootItemChangeKey;
          }
        }
        await reader.ReadEndElementIfNecessary(
          XmlNamespace.Types,
          XmlElementNames.AttachmentId,
        );
        return true;
      case XmlElementNames.Name:
        _name = await reader.ReadElementValue<String>();
        return true;
      case XmlElementNames.ContentType:
        _contentType = await reader.ReadElementValue<String>();
        return true;
      case XmlElementNames.ContentId:
        _contentId = await reader.ReadElementValue<String>();
        return true;
      case XmlElementNames.ContentLocation:
        _contentLocation = await reader.ReadElementValue<String>();
        return true;
      case XmlElementNames.Size:
        _size = await reader.ReadElementValue<int>();
        return true;
      case XmlElementNames.LastModifiedTime:
        _lastModifiedTime = await reader.ReadElementValueAsDateTime();
        return true;
      case XmlElementNames.IsInline:
        _isInline = await reader.ReadElementValue<bool>();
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
    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.Name,
      Name,
    );
    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.ContentType,
      ContentType,
    );
    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.ContentId,
      ContentId,
    );
    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.ContentLocation,
      ContentLocation,
    );
    if (writer.Service.RequestedServerVersion.index >
        ExchangeVersion.Exchange2007_SP1.index) {
      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.IsInline,
        IsInline,
      );
    }
  }

  /// <summary>
  /// Load the attachment.
  /// </summary>
  /// <param name="bodyType">Type of the body.</param>
  /// <param name="additionalProperties">The additional properties.</param>
  Future<void> InternalLoad(
    BodyType? bodyType,
    Iterable<PropertyDefinitionBase>? additionalProperties,
  ) {
    return _service.GetAttachment(this, bodyType, additionalProperties);
  }

  /// <summary>
  /// Validates this instance.
  /// </summary>
  /// <param name="attachmentIndex">Index of this attachment.</param>
  void ValidateWithIndex(int attachmentIndex) {}

  /// <summary>
  /// Loads the attachment. Calling this method results in a call to EWS.
  /// </summary>
  Future<void> Load() {
    return InternalLoad(null, null);
  }
}
