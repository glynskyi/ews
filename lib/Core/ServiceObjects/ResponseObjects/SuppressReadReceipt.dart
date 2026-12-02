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

import 'package:ews/Attributes/ServiceObjectDefinitionAttribute.dart';
import 'package:ews/ComplexProperties/FolderId.dart';
import 'package:ews/ComplexProperties/ItemId.dart';
import 'package:ews/Core/PropertySet.dart';
import 'package:ews/Core/Requests/CreateResponseObjectRequest.dart';
import 'package:ews/Core/ServiceObjects/Items/Item.dart';
import 'package:ews/Core/ServiceObjects/Schemas/ResponseObjectSchema.dart';
import 'package:ews/Core/ServiceObjects/Schemas/ServiceObjectSchema.dart';
import 'package:ews/Core/ServiceObjects/ServiceObject.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/AffectedTaskOccurrence.dart';
import 'package:ews/Enumerations/DeleteMode.dart';
import 'package:ews/Enumerations/ExchangeVersion.dart';
import 'package:ews/Enumerations/MessageDisposition.dart';
import 'package:ews/Enumerations/SendCancellationsMode.dart';
import 'package:ews/Enumerations/ServiceErrorHandling.dart';
import 'package:ews/Exceptions/NotSupportedException.dart';

/// <summary>
/// Represents a response object created to supress read receipts for an item.
/// </summary>
//    [ServiceObjectDefinition(XmlElementNames.SuppressReadReceipt, ReturnedByServer = false)]
class SuppressReadReceipt extends ServiceObject {
  late Item _referenceItem;

  /// <summary>
  /// Initializes a new instance of the <see cref="SuppressReadReceipt"/> class.
  /// </summary>
  /// <param name="referenceItem">The reference item.</param>
  SuppressReadReceipt(Item referenceItem) : super(referenceItem.Service) {
    referenceItem.ThrowIfThisIsNew();

    _referenceItem = referenceItem;
  }

  @override
  ServiceObjectDefinitionAttribute getServiceObjectDefinitionAttribute() {
    return ServiceObjectDefinitionAttribute(
      XmlElementNames.SuppressReadReceipt,
      false,
    );
  }

  /// <summary>
  /// method to return the schema associated with this type of object.
  /// </summary>
  /// <returns>The schema associated with this type of object.</returns>
  @override
  ServiceObjectSchema GetSchema() {
    return ResponseObjectSchema.Instance;
  }

  /// <summary>
  /// Gets the minimum required server version.
  /// </summary>
  /// <returns>Earliest Exchange version in which this service object type is supported.</returns>
  @override
  ExchangeVersion GetMinimumRequiredServerVersion() {
    return ExchangeVersion.Exchange2007_SP1;
  }

  /// <summary>
  /// Loads the specified set of properties on the object.
  /// </summary>
  /// <param name="propertySet">The properties to load.</param>
  @override
  Future<void> InternalLoad(PropertySet propertySet) {
    throw NotSupportedException();
  }

  /// <summary>
  /// Deletes the object.
  /// </summary>
  /// <param name="deleteMode">The deletion mode.</param>
  /// <param name="sendCancellationsMode">Indicates whether meeting cancellation messages should be sent.</param>
  /// <param name="affectedTaskOccurrences">Indicate which occurrence of a recurring task should be deleted.</param>
  @override
  Future<void> InternalDelete(
    DeleteMode deleteMode,
    SendCancellationsMode sendCancellationsMode,
    AffectedTaskOccurrence affectedTaskOccurrences,
  ) {
    throw NotSupportedException();
  }

  /// <summary>
  /// Create the response object.
  /// </summary>
  /// <param name="parentFolderId">The parent folder id.</param>
  /// <param name="messageDisposition">The message disposition.</param>
  Future<void> InternalCreate(
    FolderId? parentFolderId,
    MessageDisposition? messageDisposition,
  ) async {
    (PropertyBag[ResponseObjectSchema.ReferenceItemId] as ItemId).Assign(
      _referenceItem.Id!,
    );

    // ExchangeService.InternalCreateResponseObject requires a non-null
    // MessageDisposition; this response object is created without one (the
    // C# API passes null), so the request is built here.
    CreateResponseObjectRequest request = CreateResponseObjectRequest(
      Service,
      ServiceErrorHandling.ThrowOnError,
    );
    request.ParentFolderId = parentFolderId;
    request.Items = [this];
    request.MessageDisposition = messageDisposition;

    await request.Execute();
  }
}
