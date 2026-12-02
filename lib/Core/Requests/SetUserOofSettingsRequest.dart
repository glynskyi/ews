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

import 'package:ews/ComplexProperties/Availability/OofSettings.dart' as complex;
import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/EwsServiceXmlWriter.dart';
import 'package:ews/Core/EwsUtilities.dart';
import 'package:ews/Core/Requests/SimpleServiceRequestBase.dart';
import 'package:ews/Core/Responses/ServiceResponse.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/ExchangeVersion.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';

/// <summary>
/// Represents a SetUserOofSettings request.
/// </summary>
class SetUserOofSettingsRequest extends SimpleServiceRequestBase {
  String? _smtpAddress;
  complex.OofSettings? _oofSettings;

  /// <summary>
  /// Gets the name of the XML element.
  /// </summary>
  /// <returns>XML element name.</returns>
  @override
  String GetXmlElementName() {
    return XmlElementNames.SetUserOofSettingsRequest;
  }

  /// <summary>
  /// Validate request..
  /// </summary>
  @override
  void Validate() {
    super.Validate();

    EwsUtilities.ValidateParam(SmtpAddress, "SmtpAddress");
    EwsUtilities.ValidateParam(OofSettings, "OofSettings");
  }

  /// <summary>
  /// Writes the elements to XML.
  /// </summary>
  /// <param name="writer">The writer.</param>
  @override
  void WriteElementsToXml(EwsServiceXmlWriter writer) {
    writer.WriteStartElement(XmlNamespace.Types, XmlElementNames.Mailbox);

    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.Address,
      SmtpAddress,
    );

    writer.WriteEndElement(); // Mailbox

    OofSettings!.WriteToXml(writer, XmlElementNames.UserOofSettings);
  }

  /// <summary>
  /// Gets the name of the response XML element.
  /// </summary>
  /// <returns>XML element name.</returns>
  @override
  String GetResponseXmlElementName() {
    return XmlElementNames.SetUserOofSettingsResponse;
  }

  /// <summary>
  /// Parses the response.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <returns>Service response.</returns>
  @override
  Future<Object> ParseResponse(EwsServiceXmlReader reader) async {
    ServiceResponse serviceResponse = ServiceResponse();

    await serviceResponse.LoadFromXml(reader, XmlElementNames.ResponseMessage);

    return serviceResponse;
  }

  /// <summary>
  /// Gets the request version.
  /// </summary>
  /// <returns>Earliest Exchange version in which this request is supported.</returns>
  @override
  ExchangeVersion GetMinimumRequiredServerVersion() {
    return ExchangeVersion.Exchange2007_SP1;
  }

  /// <summary>
  /// Initializes a new instance of the <see cref="SetUserOofSettingsRequest"/> class.
  /// </summary>
  /// <param name="service">The service.</param>
  SetUserOofSettingsRequest(super.service);

  /// <summary>
  /// Executes this request.
  /// </summary>
  /// <returns>Service response.</returns>
  Future<ServiceResponse> Execute() async {
    ServiceResponse serviceResponse =
        (await InternalExecute()) as ServiceResponse;

    serviceResponse.ThrowIfNecessary();

    return serviceResponse;
  }

  /// <summary>
  /// Gets or sets the SMTP address.
  /// </summary>
  String? get SmtpAddress => _smtpAddress;

  set SmtpAddress(String? value) => _smtpAddress = value;

  /// <summary>
  /// Gets or sets the oof settings.
  /// </summary>
  complex.OofSettings? get OofSettings => _oofSettings;

  set OofSettings(complex.OofSettings? value) => _oofSettings = value;
}
