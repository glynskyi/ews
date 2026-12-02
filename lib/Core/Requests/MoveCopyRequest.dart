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
import 'package:ews/Core/Requests/MultiResponseServiceRequest.dart';
import 'package:ews/Core/Responses/ServiceResponse.dart';
import 'package:ews/Core/ServiceObjects/ServiceObject.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';

/// <summary>
/// Represents an abstract Move/Copy request.
/// </summary>
/// <typeparam name="TServiceObject">The type of the service object.</typeparam>
/// <typeparam name="TResponse">The type of the response.</typeparam>
abstract class MoveCopyRequest<
  TServiceObject extends ServiceObject,
  TResponse extends ServiceResponse
>
    extends MultiResponseServiceRequest<TResponse> {
  FolderId? _destinationFolderId;

  /// <summary>
  /// Validates request.
  /// </summary>
  @override
  void Validate() {
    EwsUtilities.ValidateParam(DestinationFolderId, "DestinationFolderId");
    DestinationFolderId!.ValidateExchangeVersion(
      Service.RequestedServerVersion,
    );
  }

  /// <summary>
  /// Initializes a new instance of the <see cref="MoveCopyRequest&lt;TServiceObject, TResponse&gt;"/> class.
  /// </summary>
  /// <param name="service">The service.</param>
  /// <param name="errorHandlingMode"> Indicates how errors should be handled.</param>
  MoveCopyRequest(super.service, super.errorHandlingMode);

  /// <summary>
  /// Writes the ids as XML.
  /// </summary>
  /// <param name="writer">The writer.</param>
  void WriteIdsToXml(EwsServiceXmlWriter writer);

  /// <summary>
  /// Writes XML elements.
  /// </summary>
  /// <param name="writer">The writer.</param>
  @override
  void WriteElementsToXml(EwsServiceXmlWriter writer) {
    writer.WriteStartElement(XmlNamespace.Messages, XmlElementNames.ToFolderId);
    DestinationFolderId!.WriteToXmlElemenetName(writer);
    writer.WriteEndElement();

    WriteIdsToXml(writer);
  }

  /// <summary>
  /// Gets or sets the destination folder id.
  /// </summary>
  /// <value>The destination folder id.</value>
  FolderId? get DestinationFolderId => _destinationFolderId;

  set DestinationFolderId(FolderId? value) => _destinationFolderId = value;
}
