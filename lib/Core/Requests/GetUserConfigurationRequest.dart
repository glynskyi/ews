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

import 'package:ews/ComplexProperties/FolderId.dart';
import 'package:ews/Core/EwsServiceXmlWriter.dart';
import 'package:ews/Core/EwsUtilities.dart';
import 'package:ews/Core/ExchangeService.dart';
import 'package:ews/Core/Requests/MultiResponseServiceRequest.dart';
import 'package:ews/Core/Responses/GetUserConfigurationResponse.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/ExchangeVersion.dart';
import 'package:ews/Enumerations/ServiceErrorHandling.dart';
import 'package:ews/Enumerations/UserConfigurationProperties.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/misc/UserConfiguration.dart' as misc;

/// <summary>
/// Represents a GetUserConfiguration request.
/// </summary>
class GetUserConfigurationRequest
    extends MultiResponseServiceRequest<GetUserConfigurationResponse> {
  String? _name;
  FolderId? _parentFolderId;
  Set<UserConfigurationProperties> _properties = {};
  misc.UserConfiguration? _userConfiguration;

  /// <summary>
  /// Initializes a new instance of the <see cref="GetUserConfigurationRequest"/> class.
  /// </summary>
  /// <param name="service">The service.</param>
  GetUserConfigurationRequest(ExchangeService service)
    : super(service, ServiceErrorHandling.ThrowOnError);

  /// <summary>
  /// Validate request.
  /// </summary>
  @override
  void Validate() {
    super.Validate();

    EwsUtilities.ValidateParam(_name, "name");
    EwsUtilities.ValidateParam(_parentFolderId, "parentFolderId");
    ParentFolderId!.ValidateExchangeVersion(Service.RequestedServerVersion);
  }

  /// <summary>
  /// Creates the service response.
  /// </summary>
  /// <param name="service">The service.</param>
  /// <param name="responseIndex">Index of the response.</param>
  /// <returns>Service response.</returns>
  @override
  GetUserConfigurationResponse CreateServiceResponse(
    ExchangeService service,
    int responseIndex,
  ) {
    // In the case of UserConfiguration.Load(), this.userConfiguration is set.
    if (_userConfiguration == null) {
      _userConfiguration = misc.UserConfiguration.withProperties(
        service,
        _properties,
      );
      _userConfiguration!.Name = _name;
      _userConfiguration!.ParentFolderId = _parentFolderId;
    }

    return GetUserConfigurationResponse(_userConfiguration!);
  }

  /// <summary>
  /// Gets the request version.
  /// </summary>
  /// <returns>Earliest Exchange version in which this request is supported.</returns>
  @override
  ExchangeVersion GetMinimumRequiredServerVersion() {
    return ExchangeVersion.Exchange2010;
  }

  /// <summary>
  /// Gets the expected response message count.
  /// </summary>
  /// <returns>Number of expected response messages.</returns>
  @override
  int GetExpectedResponseMessageCount() {
    return 1;
  }

  /// <summary>
  /// Gets the name of the XML element.
  /// </summary>
  /// <returns>XML element name,</returns>
  @override
  String GetXmlElementName() {
    return XmlElementNames.GetUserConfiguration;
  }

  /// <summary>
  /// Gets the name of the response XML element.
  /// </summary>
  /// <returns>XML element name,</returns>
  @override
  String GetResponseXmlElementName() {
    return XmlElementNames.GetUserConfigurationResponse;
  }

  /// <summary>
  /// Gets the name of the response message XML element.
  /// </summary>
  /// <returns>XML element name,</returns>
  @override
  String GetResponseMessageXmlElementName() {
    return XmlElementNames.GetUserConfigurationResponseMessage;
  }

  /// <summary>
  /// Writes XML elements.
  /// </summary>
  /// <param name="writer">The writer.</param>
  @override
  void WriteElementsToXml(EwsServiceXmlWriter writer) {
    // Write UserConfiguationName element
    misc.UserConfiguration.WriteUserConfigurationNameToXml(
      writer,
      XmlNamespace.Messages,
      _name,
      _parentFolderId,
    );

    // Write UserConfigurationProperties element
    writer.WriteElementValueWithNamespace(
      XmlNamespace.Messages,
      XmlElementNames.UserConfigurationProperties,
      UserConfigurationProperties.ToXmlString(_properties),
    );
  }

  /// <summary>
  /// Gets or sets the name.
  /// </summary>
  /// <value>The name.</value>
  String? get Name => _name;

  set Name(String? value) => _name = value;

  /// <summary>
  /// Gets or sets the parent folder Id.
  /// </summary>
  /// <value>The parent folder Id.</value>
  FolderId? get ParentFolderId => _parentFolderId;

  set ParentFolderId(FolderId? value) => _parentFolderId = value;

  /// <summary>
  /// Gets or sets the user configuration.
  /// </summary>
  /// <value>The user configuration.</value>
  misc.UserConfiguration? get UserConfiguration => _userConfiguration;

  set UserConfiguration(misc.UserConfiguration? value) {
    _userConfiguration = value;

    _name = _userConfiguration!.Name;
    _parentFolderId = _userConfiguration!.ParentFolderId;
  }

  /// <summary>
  /// Gets or sets the properties.
  /// </summary>
  /// <value>The properties.</value>
  Set<UserConfigurationProperties> get Properties => _properties;

  set Properties(Set<UserConfigurationProperties> value) => _properties = value;
}
