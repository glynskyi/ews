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

import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/EwsServiceXmlWriter.dart';
import 'package:ews/Core/Requests/SimpleServiceRequestBase.dart';
import 'package:ews/Core/Responses/SetUserPhotoResponse.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/ExchangeVersion.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/Exceptions/ServiceLocalException.dart';
import 'package:ews/Http/WebHeaderCollection.dart';
import 'package:ktx/collections.dart';
import 'package:ktx/strings.dart';

/// <summary>
/// Represents a request of a set user photo operation
/// </summary>
class SetUserPhotoRequest extends SimpleServiceRequestBase {
  /// <summary>
  /// Default constructor
  /// </summary>
  /// <param name="service">The service.</param>
  SetUserPhotoRequest(super.service);

  /// <summary>
  /// email address accessor
  /// </summary>
  String? EmailAddress;

  /// <summary>
  /// photo accessor
  /// </summary>
  Uint8List? Photo;

  /// <summary>
  /// Validate request.
  /// </summary>
  @override
  void Validate() {
    if (EmailAddress.isNullOrEmpty()) {
      throw ServiceLocalException("The e-mail address is invalid.");
    }

    if (Photo.isNullOrEmpty()) {
      throw ServiceLocalException("The user photo must be specified.");
    }

    super.Validate();
  }

  /// <summary>
  /// Writes XML attributes.
  /// </summary>
  /// <param name="writer">The writer.</param>
  @override
  void WriteAttributesToXml(EwsServiceXmlWriter writer) {
    super.WriteAttributesToXml(writer);
  }

  /// <summary>
  /// Writes XML elements.
  /// </summary>
  /// <param name="writer">The writer.</param>
  @override
  void WriteElementsToXml(EwsServiceXmlWriter writer) {
    // Emit the EmailAddress element
    writer.WriteStartElement(XmlNamespace.Messages, XmlElementNames.Email);
    writer.WriteValue(EmailAddress, XmlElementNames.Email);
    writer.WriteEndElement();

    String encodedPhoto = base64.encode(Photo!);
    writer.WriteStartElement(XmlNamespace.Messages, XmlElementNames.Content);
    writer.WriteValue(encodedPhoto, XmlElementNames.Content);
    writer.WriteEndElement();
  }

  /// <summary>
  /// Adds header values to the request
  /// </summary>
  /// <param name="webHeaderCollection">The request web header collection</param>
  @override
  void AddHeaders(WebHeaderCollection? webHeaderCollection) {}

  /// <summary>
  /// Parses the response.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <param name="responseHeaders">Response headers</param>
  /// <returns>Response object.</returns>
  @override
  Future<Object> ParseResponseWithHeaders(
    EwsServiceXmlReader reader,
    WebHeaderCollection responseHeaders,
  ) async {
    SetUserPhotoResponse response = SetUserPhotoResponse();
    await response.LoadFromXml(reader, XmlElementNames.SetUserPhotoResponse);
    response.ReadHeader(responseHeaders);
    return response;
  }

  /// <summary>
  /// Parses the response.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <returns>Response object.</returns>
  @override
  Future<Object> ParseResponse(EwsServiceXmlReader reader) async {
    return ParseResponseWithHeaders(reader, WebHeaderCollection());
  }

  /// <summary>
  /// Gets the name of the XML element.
  /// </summary>
  /// <returns>XML element name,</returns>
  @override
  String GetXmlElementName() {
    return XmlElementNames.SetUserPhoto;
  }

  /// <summary>
  /// Gets the name of the response XML element.
  /// </summary>
  /// <returns>XML element name,</returns>
  @override
  String GetResponseXmlElementName() {
    return XmlElementNames.SetUserPhotoResponse;
  }

  /// <summary>
  /// Gets the request version.
  /// </summary>
  /// <returns>Earliest Exchange version in which this request is supported.</returns>
  @override
  ExchangeVersion GetMinimumRequiredServerVersion() {
    return ExchangeVersion.Exchange2016;
  }

  /// <summary>
  /// Executes this request.
  /// </summary>
  /// <returns>Service response.</returns>
  Future<SetUserPhotoResponse> Execute() async {
    return (await InternalExecute()) as SetUserPhotoResponse;
  }
}
