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

import 'dart:convert';
import 'dart:typed_data';

import 'package:ews/ComplexProperties/FolderId.dart';
import 'package:ews/ComplexProperties/ItemId.dart' as complex_properties;
import 'package:ews/ComplexProperties/UserConfigurationDictionary.dart';
import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/EwsServiceXmlWriter.dart';
import 'package:ews/Core/EwsUtilities.dart';
import 'package:ews/Core/ExchangeService.dart';
import 'package:ews/Core/Requests/CreateUserConfigurationRequest.dart';
import 'package:ews/Core/Requests/DeleteUserConfigurationRequest.dart';
import 'package:ews/Core/Requests/GetUserConfigurationRequest.dart';
import 'package:ews/Core/Requests/UpdateUserConfigurationRequest.dart';
import 'package:ews/Core/XmlAttributeNames.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/ExchangeVersion.dart';
import 'package:ews/Enumerations/UserConfigurationProperties.dart';
import 'package:ews/Enumerations/WellKnownFolderName.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/Exceptions/InvalidOperationException.dart';
import 'package:ews/Exceptions/PropertyException.dart';
import 'package:ews/Exceptions/ServiceVersionException.dart';
import 'package:ews/Xml/XmlNodeType.dart';

/// <summary>
/// Represents an object that can be used to store user-defined configuration settings.
/// </summary>
class UserConfiguration {
  static const ExchangeVersion _ObjectVersion = ExchangeVersion.Exchange2010;

  // For consistency with ServiceObject behavior, access to ItemId is permitted for a new object.
  static const Set<UserConfigurationProperties>
  _PropertiesAvailableForNewObject = {
    UserConfigurationProperties.BinaryData,
    UserConfigurationProperties.Dictionary,
    UserConfigurationProperties.XmlData,
  };

  static const Set<UserConfigurationProperties> _NoProperties = {};

  final ExchangeService _service;
  String? _name;
  FolderId? _parentFolderId;
  complex_properties.ItemId? _itemId;
  UserConfigurationDictionary _dictionary = UserConfigurationDictionary();
  Uint8List? _xmlData;
  Uint8List? _binaryData;
  Set<UserConfigurationProperties> _propertiesAvailableForAccess = {};
  Set<UserConfigurationProperties> _updatedProperties = {};

  /// <summary>
  /// Indicates whether changes trigger an update or create operation.
  /// </summary>
  bool _isNew = false;

  /// <summary>
  /// Initializes a new instance of <see cref="UserConfiguration"/> class.
  /// </summary>
  /// <param name="service">The service to which the user configuration is bound.</param>
  UserConfiguration(ExchangeService service)
    : this.withProperties(service, _PropertiesAvailableForNewObject);

  /// <summary>
  /// Writes a byte array to Xml.
  /// </summary>
  /// <param name="writer">The writer.</param>
  /// <param name="byteArray">Byte array to write.</param>
  /// <param name="xmlElementName">Name of the Xml element.</param>
  static void _WriteByteArrayToXml(
    EwsServiceXmlWriter writer,
    Uint8List? byteArray,
    String xmlElementName,
  ) {
    writer.WriteStartElement(XmlNamespace.Types, xmlElementName);

    if (byteArray != null && byteArray.isNotEmpty) {
      writer.WriteValue(base64.encode(byteArray), xmlElementName);
    }

    writer.WriteEndElement();
  }

  /// <summary>
  /// Writes to Xml.
  /// </summary>
  /// <param name="writer">The writer.</param>
  /// <param name="xmlNamespace">The XML namespace.</param>
  /// <param name="name">The user configuration name.</param>
  /// <param name="parentFolderId">The Id of the folder containing the user configuration.</param>
  static void WriteUserConfigurationNameToXml(
    EwsServiceXmlWriter writer,
    XmlNamespace xmlNamespace,
    String? name,
    FolderId? parentFolderId,
  ) {
    EwsUtilities.Assert(
      name != null,
      "UserConfiguration.WriteUserConfigurationNameToXml",
      "name is null",
    );
    EwsUtilities.Assert(
      parentFolderId != null,
      "UserConfiguration.WriteUserConfigurationNameToXml",
      "parentFolderId is null",
    );

    writer.WriteStartElement(
      xmlNamespace,
      XmlElementNames.UserConfigurationName,
    );

    writer.WriteAttributeValue(XmlAttributeNames.Name, name);

    parentFolderId!.WriteToXmlElemenetName(writer);

    writer.WriteEndElement();
  }

  /// <summary>
  /// Initializes a new instance of <see cref="UserConfiguration"/> class.
  /// </summary>
  /// <param name="service">The service to which the user configuration is bound.</param>
  /// <param name="requestedProperties">The properties requested for this user configuration.</param>
  UserConfiguration.withProperties(
    ExchangeService service,
    Set<UserConfigurationProperties> requestedProperties,
  ) : _service = service {
    EwsUtilities.ValidateParam(service, "service");

    if (service.RequestedServerVersion.index <
        UserConfiguration._ObjectVersion.index) {
      throw ServiceVersionException(
        "The object type UserConfiguration is only valid for Exchange Server version ${UserConfiguration._ObjectVersion.name} or later versions.",
      );
    }

    _isNew = true;

    _InitializeProperties(requestedProperties);
  }

  /// <summary>
  /// Gets the name of the user configuration.
  /// </summary>
  String? get Name => _name;

  set Name(String? value) => _name = value;

  /// <summary>
  /// Gets the Id of the folder containing the user configuration.
  /// </summary>
  FolderId? get ParentFolderId => _parentFolderId;

  set ParentFolderId(FolderId? value) => _parentFolderId = value;

  /// <summary>
  /// Gets the Id of the user configuration.
  /// </summary>
  complex_properties.ItemId? get ItemId => _itemId;

  /// <summary>
  /// Gets the dictionary of the user configuration.
  /// </summary>
  UserConfigurationDictionary get Dictionary => _dictionary;

  /// <summary>
  /// Gets or sets the xml data of the user configuration.
  /// </summary>
  Uint8List? get XmlData {
    _ValidatePropertyAccess(UserConfigurationProperties.XmlData);

    return _xmlData;
  }

  set XmlData(Uint8List? value) {
    _xmlData = value;

    _MarkPropertyForUpdate(UserConfigurationProperties.XmlData);
  }

  /// <summary>
  /// Gets or sets the binary data of the user configuration.
  /// </summary>
  Uint8List? get BinaryData {
    _ValidatePropertyAccess(UserConfigurationProperties.BinaryData);

    return _binaryData;
  }

  set BinaryData(Uint8List? value) {
    _binaryData = value;
    _MarkPropertyForUpdate(UserConfigurationProperties.BinaryData);
  }

  /// <summary>
  /// Gets a value indicating whether this user configuration has been modified.
  /// </summary>
  bool get IsDirty => _updatedProperties.isNotEmpty || _dictionary.IsDirty;

  /// <summary>
  /// Binds to an existing user configuration and loads the specified properties.
  /// Calling this method results in a call to EWS.
  /// </summary>
  /// <param name="service">The service to which the user configuration is bound.</param>
  /// <param name="name">The name of the user configuration.</param>
  /// <param name="parentFolderId">The Id of the folder containing the user configuration.</param>
  /// <param name="properties">The properties to load.</param>
  /// <returns>A user configuration instance.</returns>
  static Future<UserConfiguration> Bind(
    ExchangeService service,
    String name,
    FolderId parentFolderId,
    Set<UserConfigurationProperties> properties,
  ) async {
    // service.GetUserConfiguration(name, parentFolderId, properties)
    EwsUtilities.ValidateParam(name, "name");
    EwsUtilities.ValidateParam(parentFolderId, "parentFolderId");

    GetUserConfigurationRequest request = GetUserConfigurationRequest(service);

    request.Name = name;
    request.ParentFolderId = parentFolderId;
    request.Properties = properties;

    UserConfiguration result = (await request.Execute())[0].UserConfiguration;

    result._isNew = false;

    return result;
  }

  /// <summary>
  /// Binds to an existing user configuration and loads the specified properties.
  /// Calling this method results in a call to EWS.
  /// </summary>
  /// <param name="service">The service to which the user configuration is bound.</param>
  /// <param name="name">The name of the user configuration.</param>
  /// <param name="parentFolderName">The name of the folder containing the user configuration.</param>
  /// <param name="properties">The properties to load.</param>
  /// <returns>A user configuration instance.</returns>
  static Future<UserConfiguration> BindWithWellKnownFolder(
    ExchangeService service,
    String name,
    WellKnownFolderName parentFolderName,
    Set<UserConfigurationProperties> properties,
  ) {
    return UserConfiguration.Bind(
      service,
      name,
      FolderId.fromWellKnownFolder(parentFolderName),
      properties,
    );
  }

  /// <summary>
  /// Saves the user configuration. Calling this method results in a call to EWS.
  /// </summary>
  /// <param name="name">The name of the user configuration.</param>
  /// <param name="parentFolderId">The Id of the folder in which to save the user configuration.</param>
  Future<void> Save(String name, FolderId parentFolderId) async {
    EwsUtilities.ValidateParam(name, "name");
    EwsUtilities.ValidateParam(parentFolderId, "parentFolderId");

    parentFolderId.ValidateExchangeVersion(_service.RequestedServerVersion);

    if (!_isNew) {
      throw InvalidOperationException(
        "Calling Save isn't allowed because this user configuration isn't new. To apply local changes to this user configuration, call Update instead.",
      );
    }

    _parentFolderId = parentFolderId;
    _name = name;

    // service.CreateUserConfiguration(this)
    CreateUserConfigurationRequest request = CreateUserConfigurationRequest(
      _service,
    );
    request.UserConfiguration = this;
    await request.Execute();

    _isNew = false;

    _ResetIsDirty();
  }

  /// <summary>
  /// Saves the user configuration. Calling this method results in a call to EWS.
  /// </summary>
  /// <param name="name">The name of the user configuration.</param>
  /// <param name="parentFolderName">The name of the folder in which to save the user configuration.</param>
  Future<void> SaveWithWellKnownFolderName(
    String name,
    WellKnownFolderName parentFolderName,
  ) {
    return Save(name, FolderId.fromWellKnownFolder(parentFolderName));
  }

  /// <summary>
  /// Updates the user configuration by applying local changes to the Exchange server.
  /// Calling this method results in a call to EWS.
  /// </summary>
  Future<void> Update() async {
    if (_isNew) {
      throw InvalidOperationException(
        "This user configuration can't be updated because it's never been saved.",
      );
    }

    if (_IsPropertyUpdated(UserConfigurationProperties.BinaryData) ||
        _IsPropertyUpdated(UserConfigurationProperties.Dictionary) ||
        _IsPropertyUpdated(UserConfigurationProperties.XmlData)) {
      // service.UpdateUserConfiguration(this)
      UpdateUserConfigurationRequest request = UpdateUserConfigurationRequest(
        _service,
      );
      request.UserConfiguration = this;
      await request.Execute();
    }

    _ResetIsDirty();
  }

  /// <summary>
  /// Deletes the user configuration. Calling this method results in a call to EWS.
  /// </summary>
  Future<void> Delete() async {
    if (_isNew) {
      throw InvalidOperationException(
        "This user configuration object can't be deleted because it's never been saved.",
      );
    } else {
      // service.DeleteUserConfiguration(this.name, this.parentFolderId)
      EwsUtilities.ValidateParam(_name, "name");
      EwsUtilities.ValidateParam(_parentFolderId, "parentFolderId");

      DeleteUserConfigurationRequest request = DeleteUserConfigurationRequest(
        _service,
      );
      request.Name = _name;
      request.ParentFolderId = _parentFolderId;
      await request.Execute();
    }
  }

  /// <summary>
  /// Loads the specified properties on the user configuration. Calling this method results in a call to EWS.
  /// </summary>
  /// <param name="properties">The properties to load.</param>
  Future<void> Load(Set<UserConfigurationProperties> properties) async {
    _InitializeProperties(properties);

    // service.LoadPropertiesForUserConfiguration(this, properties)
    GetUserConfigurationRequest request = GetUserConfigurationRequest(_service);
    request.UserConfiguration = this;
    request.Properties = properties;
    await request.Execute();
  }

  /// <summary>
  /// Writes to XML.
  /// </summary>
  /// <param name="writer">The writer.</param>
  /// <param name="xmlNamespace">The XML namespace.</param>
  /// <param name="xmlElementName">Name of the XML element.</param>
  void WriteToXml(
    EwsServiceXmlWriter writer,
    XmlNamespace xmlNamespace,
    String xmlElementName,
  ) {
    writer.WriteStartElement(xmlNamespace, xmlElementName);

    // Write the UserConfigurationName element
    WriteUserConfigurationNameToXml(
      writer,
      XmlNamespace.Types,
      _name,
      _parentFolderId,
    );

    // Write the Dictionary element
    if (_IsPropertyUpdated(UserConfigurationProperties.Dictionary)) {
      _dictionary.WriteToXml(writer, XmlElementNames.Dictionary);
    }

    // Write the XmlData element
    if (_IsPropertyUpdated(UserConfigurationProperties.XmlData)) {
      _WriteXmlDataToXml(writer);
    }

    // Write the BinaryData element
    if (_IsPropertyUpdated(UserConfigurationProperties.BinaryData)) {
      _WriteBinaryDataToXml(writer);
    }

    writer.WriteEndElement();
  }

  /// <summary>
  /// Determines whether the specified property was updated.
  /// </summary>
  /// <param name="property">property to evaluate.</param>
  /// <returns>Boolean indicating whether to send the property Xml.</returns>
  bool _IsPropertyUpdated(UserConfigurationProperties property) {
    bool isPropertyDirty = false;
    bool isPropertyEmpty = false;

    switch (property) {
      case UserConfigurationProperties.Dictionary:
        isPropertyDirty = Dictionary.IsDirty;
        isPropertyEmpty = Dictionary.Count == 0;
        break;
      case UserConfigurationProperties.XmlData:
        isPropertyDirty = _updatedProperties.contains(property);
        isPropertyEmpty = (_xmlData == null) || (_xmlData!.isEmpty);
        break;
      case UserConfigurationProperties.BinaryData:
        isPropertyDirty = _updatedProperties.contains(property);
        isPropertyEmpty = (_binaryData == null) || (_binaryData!.isEmpty);
        break;
      default:
        EwsUtilities.Assert(
          false,
          "UserConfiguration.IsPropertyUpdated",
          "property not supported: ${property.name}",
        );
        break;
    }

    // Consider the property updated, if it's been modified, and either
    //    . there's a value or
    //    . there's no value but the operation is update.
    return isPropertyDirty && ((!isPropertyEmpty) || (!_isNew));
  }

  /// <summary>
  /// Writes the XmlData property to Xml.
  /// </summary>
  /// <param name="writer">The writer.</param>
  void _WriteXmlDataToXml(EwsServiceXmlWriter writer) {
    _WriteByteArrayToXml(writer, _xmlData, XmlElementNames.XmlData);
  }

  /// <summary>
  /// Writes the BinaryData property to Xml.
  /// </summary>
  /// <param name="writer">The writer.</param>
  void _WriteBinaryDataToXml(EwsServiceXmlWriter writer) {
    _WriteByteArrayToXml(writer, _binaryData, XmlElementNames.BinaryData);
  }

  /// <summary>
  /// Loads from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  Future<void> LoadFromXml(EwsServiceXmlReader reader) async {
    await reader.ReadStartElementWithNamespace(
      XmlNamespace.Messages,
      XmlElementNames.UserConfiguration,
    );
    await reader.Read(); // Position at first property element

    do {
      if (reader.NodeType == XmlNodeType.Element) {
        switch (reader.LocalName) {
          case XmlElementNames.UserConfigurationName:
            String? responseName = reader.ReadAttributeStringValue(
              XmlAttributeNames.Name,
            );

            EwsUtilities.Assert(
              _name == responseName,
              "UserConfiguration.LoadFromXml",
              "UserConfigurationName does not match: Expected: $_name Name in response: $responseName",
            );

            await reader.SkipCurrentElement();
            break;

          case XmlElementNames.ItemId:
            _itemId = complex_properties.ItemId();
            await _itemId!.LoadFromXml(reader, XmlElementNames.ItemId);
            break;

          case XmlElementNames.Dictionary:
            await _dictionary.LoadFromXml(reader, XmlElementNames.Dictionary);
            break;

          case XmlElementNames.XmlData:
            _xmlData = base64.decode(
              await reader.ReadElementValue<String>() ?? "",
            );
            break;

          case XmlElementNames.BinaryData:
            _binaryData = base64.decode(
              await reader.ReadElementValue<String>() ?? "",
            );
            break;

          default:
            EwsUtilities.Assert(
              false,
              "UserConfiguration.LoadFromXml",
              "Xml element not supported: ${reader.LocalName}",
            );
            break;
        }
      }

      // If XmlData was loaded, read is skipped because GetXmlData positions the reader at the next property.
      await reader.Read();
    } while (!reader.IsEndElementWithNamespace(
      XmlNamespace.Messages,
      XmlElementNames.UserConfiguration,
    ));
  }

  /// <summary>
  /// Initializes properties.
  /// </summary>
  /// <param name="requestedProperties">The properties requested for this UserConfiguration.</param>
  /// <remarks>
  /// InitializeProperties is called in 3 cases:
  /// .  Create new object:  From the UserConfiguration constructor.
  /// .  Bind to existing object:  Again from the constructor.  The constructor is called eventually by the GetUserConfiguration request.
  /// .  Refresh properties:  From the Load method.
  /// </remarks>
  void _InitializeProperties(
    Set<UserConfigurationProperties> requestedProperties,
  ) {
    _itemId = null;
    _dictionary = UserConfigurationDictionary();
    _xmlData = null;
    _binaryData = null;
    _propertiesAvailableForAccess = Set.of(requestedProperties);

    _ResetIsDirty();
  }

  /// <summary>
  /// Resets flags to indicate that properties haven't been modified.
  /// </summary>
  void _ResetIsDirty() {
    _updatedProperties = Set.of(_NoProperties);
    _dictionary.IsDirty = false;
  }

  /// <summary>
  /// Determines whether the specified property may be accessed.
  /// </summary>
  /// <param name="property">Property to access.</param>
  void _ValidatePropertyAccess(UserConfigurationProperties property) {
    if (!_propertiesAvailableForAccess.contains(property)) {
      throw PropertyException(
        "You must load or assign this property before you can read its value.",
        property.name,
      );
    }
  }

  /// <summary>
  /// Adds the passed property to updatedProperties.
  /// </summary>
  /// <param name="property">Property to update.</param>
  void _MarkPropertyForUpdate(UserConfigurationProperties property) {
    _updatedProperties.add(property);
    _propertiesAvailableForAccess.add(property);
  }
}
