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

import 'dart:io';

import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/EwsServiceXmlWriter.dart';
import 'package:ews/Core/Requests/SimpleServiceRequestBase.dart';
import 'package:ews/Core/Responses/GetUserPhotoResponse.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/ExchangeVersion.dart';
import 'package:ews/Enumerations/GetUserPhotoStatus.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/Exceptions/ServiceLocalException.dart';
import 'package:ews/Exceptions/ServiceRequestException.dart';
import 'package:ews/Http/WebException.dart';
import 'package:ews/Http/WebHeaderCollection.dart';
import 'package:ews/misc/HttpStatusCode.dart';
import 'package:ews/misc/StringUtils.dart';

/// <summary>
/// Represents a request of a get user photo operation
/// </summary>
class GetUserPhotoRequest extends SimpleServiceRequestBase {
  /// <summary>
  /// Default constructor
  /// </summary>
  /// <param name="service">The service.</param>
  GetUserPhotoRequest(super.service);

  /// <summary>
  /// email address accessor
  /// </summary>
  String? EmailAddress;

  /// <summary>
  /// user photo size accessor
  /// </summary>
  String? UserPhotoSize;

  /// <summary>
  /// EntityTag accessor
  /// </summary>
  String? EntityTag;

  /// <summary>
  /// Creates a NotFound instance of the result
  /// </summary>
  /// <returns>The canonical NotFound result</returns>
  static GetUserPhotoResponse GetNotFoundResponse() {
    GetUserPhotoResponse serviceResponse = GetUserPhotoResponse();
    serviceResponse.Results.Status = GetUserPhotoStatus.PhotoOrUserNotFound;
    return serviceResponse;
  }

  /// <summary>
  /// Validate request.
  /// </summary>
  @override
  void Validate() {
    if (StringUtils.IsNullOrEmpty(EmailAddress)) {
      throw ServiceLocalException("The e-mail address is invalid.");
    }

    if (StringUtils.IsNullOrEmpty(UserPhotoSize)) {
      throw ServiceLocalException("The user photo size must be specified.");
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

    writer.WriteStartElement(
      XmlNamespace.Messages,
      XmlElementNames.SizeRequested,
    );
    writer.WriteValue(UserPhotoSize, XmlElementNames.SizeRequested);
    writer.WriteEndElement();
  }

  /// <summary>
  /// Adds header values to the request
  /// </summary>
  /// <param name="webHeaderCollection">The request web header collection</param>
  @override
  void AddHeaders(WebHeaderCollection? webHeaderCollection) {
    // Check if the ETag was specified
    if (!StringUtils.IsNullOrEmpty(EntityTag)) {
      // Ensure the ETag is wrapped in quotes
      String quotedETag = EntityTag!;
      if (!EntityTag!.startsWith("\"")) {
        quotedETag = "\"$quotedETag";
      }

      if (!EntityTag!.endsWith("\"")) {
        quotedETag = "$quotedETag\"";
      }

      webHeaderCollection![HttpHeaders.ifNoneMatchHeader] = quotedETag;
    }
  }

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
    GetUserPhotoResponse response = GetUserPhotoResponse();
    await response.LoadFromXml(reader, XmlElementNames.GetUserPhotoResponse);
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
    return XmlElementNames.GetUserPhoto;
  }

  /// <summary>
  /// Gets the name of the response XML element.
  /// </summary>
  /// <returns>XML element name,</returns>
  @override
  String GetResponseXmlElementName() {
    return XmlElementNames.GetUserPhotoResponse;
  }

  /// <summary>
  /// Gets the request version.
  /// </summary>
  /// <returns>Earliest Exchange version in which this request is supported.</returns>
  @override
  ExchangeVersion GetMinimumRequiredServerVersion() {
    return ExchangeVersion.Exchange2013;
  }

  /// <summary>
  /// Executes this request.
  /// </summary>
  /// <returns>Service response.</returns>
  Future<GetUserPhotoResponse> Execute() async {
    return GetUserPhotoRequest._GetResultOrDefault(InternalExecute);
  }

  /// <summary>
  /// Gets the result or the canonical NotFound response when the server answers with HTTP 404.
  /// </summary>
  /// <param name="serviceResponseFactory">The service response factory.</param>
  /// <returns>Service response.</returns>
  static Future<GetUserPhotoResponse> _GetResultOrDefault(
    Future<Object> Function() serviceResponseFactory,
  ) async {
    try {
      return (await serviceResponseFactory()) as GetUserPhotoResponse;
    } on ServiceRequestException catch (ex) {
      // 404 is a valid return code in the case of GetUserPhoto when the photo is
      // not found, so it is necessary to catch this exception here.
      final webException = ex.innerException;
      if (webException is WebException &&
          webException.Response.statusCode == HttpStatusCode.NotFound) {
        return GetUserPhotoRequest.GetNotFoundResponse();
      }

      rethrow;
    }
  }
}
