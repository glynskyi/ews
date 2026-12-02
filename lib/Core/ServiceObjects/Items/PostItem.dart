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

import 'dart:typed_data';

import 'package:ews/Attributes/ServiceObjectDefinitionAttribute.dart';
import 'package:ews/ComplexProperties/EmailAddress.dart';
import 'package:ews/ComplexProperties/ItemId.dart';
import 'package:ews/ComplexProperties/MessageBody.dart';
import 'package:ews/Core/ExchangeService.dart';
import 'package:ews/Core/PropertySet.dart';
import 'package:ews/Core/ServiceObjects/Items/Item.dart';
import 'package:ews/Core/ServiceObjects/ResponseObjects/PostReply.dart'
    as response_objects;
import 'package:ews/Core/ServiceObjects/ResponseObjects/ResponseMessage.dart';
import 'package:ews/Core/ServiceObjects/Schemas/EmailMessageSchema.dart';
import 'package:ews/Core/ServiceObjects/Schemas/PostItemSchema.dart';
import 'package:ews/Core/ServiceObjects/Schemas/ServiceObjectSchema.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/ExchangeVersion.dart';
import 'package:ews/Enumerations/MessageDisposition.dart';
import 'package:ews/Enumerations/ResponseMessageType.dart';

/// <summary>
/// Represents a post item. Properties available on post items are defined in the PostItemSchema class.
/// </summary>
//    [Attachable]
//    [ServiceObjectDefinition(XmlElementNames.PostItem)]
class PostItem extends Item {
  /// <summary>
  /// Initializes an unsaved local instance of <see cref="PostItem"/>. To bind to an existing post item, use PostItem.Bind() instead.
  /// </summary>
  /// <param name="service">The ExchangeService object to which the e-mail message will be bound.</param>
  PostItem(super.service);

  /// <summary>
  /// Initializes a new instance of the <see cref="PostItem"/> class.
  /// </summary>
  /// <param name="parentAttachment">The parent attachment.</param>
  PostItem.withAttachment(super.parentAttachment) : super.withAttachment();

  @override
  ServiceObjectDefinitionAttribute getServiceObjectDefinitionAttribute() {
    return ServiceObjectDefinitionAttribute(XmlElementNames.PostItem);
  }

  /// <summary>
  /// Binds to an existing post item and loads the specified set of properties.
  /// Calling this method results in a call to EWS.
  /// </summary>
  /// <param name="service">The service to use to bind to the post item.</param>
  /// <param name="id">The Id of the post item to bind to.</param>
  /// <param name="propertySet">The set of properties to load.</param>
  /// <returns>An PostItem instance representing the post item corresponding to the specified Id.</returns>
  static Future<PostItem> Bind(
    ExchangeService service,
    ItemId id,
    PropertySet propertySet,
  ) {
    return service.BindToItemGeneric<PostItem>(id, propertySet);
  }

  /// <summary>
  /// Binds to an existing post item and loads its first class properties.
  /// Calling this method results in a call to EWS.
  /// </summary>
  /// <param name="service">The service to use to bind to the post item.</param>
  /// <param name="id">The Id of the post item to bind to.</param>
  /// <returns>An PostItem instance representing the post item corresponding to the specified Id.</returns>
  static Future<PostItem> BindWithItemId(ExchangeService service, ItemId id) {
    return PostItem.Bind(service, id, PropertySet.FirstClassProperties);
  }

  /// <summary>
  /// method to return the schema associated with this type of object.
  /// </summary>
  /// <returns>The schema associated with this type of object.</returns>
  @override
  ServiceObjectSchema GetSchema() {
    return PostItemSchema.Instance;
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
  /// Creates a post reply to this post item.
  /// </summary>
  /// <returns>A PostReply that can be modified and saved.</returns>
  response_objects.PostReply CreatePostReply() {
    ThrowIfThisIsNew();

    return response_objects.PostReply(this);
  }

  /// <summary>
  /// Posts a reply to this post item. Calling this method results in a call to EWS.
  /// </summary>
  /// <param name="bodyPrefix">Body prefix.</param>
  Future<void> PostReply(MessageBody bodyPrefix) async {
    response_objects.PostReply postReply = CreatePostReply();

    postReply.BodyPrefix = bodyPrefix;

    await postReply.Save();
  }

  /// <summary>
  /// Creates a e-mail reply response to the post item.
  /// </summary>
  /// <param name="replyAll">Indicates whether the reply should go to everyone involved in the thread.</param>
  /// <returns>A ResponseMessage representing the e-mail reply response that can subsequently be modified and sent.</returns>
  ResponseMessage CreateReply(bool replyAll) {
    ThrowIfThisIsNew();

    return ResponseMessage(
      this,
      replyAll ? ResponseMessageType.ReplyAll : ResponseMessageType.Reply,
    );
  }

  /// <summary>
  /// Replies to the post item. Calling this method results in a call to EWS.
  /// </summary>
  /// <param name="bodyPrefix">The prefix to prepend to the original body of the post item.</param>
  /// <param name="replyAll">Indicates whether the reply should be sent to everyone involved in the thread.</param>
  Future<void> Reply(MessageBody bodyPrefix, bool replyAll) async {
    ResponseMessage responseMessage = CreateReply(replyAll);

    responseMessage.BodyPrefix = bodyPrefix;

    // Equivalent of responseMessage.SendAndSaveCopy(), awaited.
    await responseMessage.InternalCreate(
      null,
      MessageDisposition.SendAndSaveCopy,
    );
  }

  /// <summary>
  /// Creates a forward response to the post item.
  /// </summary>
  /// <returns>A ResponseMessage representing the forward response that can subsequently be modified and sent.</returns>
  ResponseMessage CreateForward() {
    ThrowIfThisIsNew();

    return ResponseMessage(this, ResponseMessageType.Forward);
  }

  /// <summary>
  /// Forwards the post item. Calling this method results in a call to EWS.
  /// </summary>
  /// <param name="bodyPrefix">The prefix to prepend to the original body of the post item.</param>
  /// <param name="toRecipients">The recipients to forward the post item to.</param>
  Future<void> Forward(
    MessageBody bodyPrefix,
    Iterable<EmailAddress> toRecipients,
  ) async {
    ResponseMessage responseMessage = CreateForward();

    responseMessage.BodyPrefix = bodyPrefix;
    responseMessage.ToRecipients.AddRange(toRecipients);

    // Equivalent of responseMessage.SendAndSaveCopy(), awaited.
    await responseMessage.InternalCreate(
      null,
      MessageDisposition.SendAndSaveCopy,
    );
  }

  /// <summary>
  /// Gets the conversation index of the post item.
  /// </summary>
  Uint8List? get ConversationIndex =>
      PropertyBag[EmailMessageSchema.ConversationIndex] as Uint8List?;

  /// <summary>
  /// Gets the conversation topic of the post item.
  /// </summary>
  String? get ConversationTopic =>
      PropertyBag[EmailMessageSchema.ConversationTopic] as String?;

  /// <summary>
  /// Gets or sets the "on behalf" poster of the post item.
  /// </summary>
  EmailAddress? get From =>
      PropertyBag[EmailMessageSchema.From] as EmailAddress?;

  set From(EmailAddress? value) => PropertyBag[EmailMessageSchema.From] = value;

  /// <summary>
  /// Gets the Internet message Id of the post item.
  /// </summary>
  String? get InternetMessageId =>
      PropertyBag[EmailMessageSchema.InternetMessageId] as String?;

  /// <summary>
  /// Gets or sets a value indicating whether the post item is read.
  /// </summary>
  bool? get IsRead => PropertyBag[EmailMessageSchema.IsRead] as bool?;

  set IsRead(bool? value) => PropertyBag[EmailMessageSchema.IsRead] = value;

  /// <summary>
  /// Gets the the date and time when the post item was posted.
  /// </summary>
  DateTime? get PostedTime =>
      PropertyBag[PostItemSchema.PostedTime] as DateTime?;

  /// <summary>
  /// Gets or sets the references of the post item.
  /// </summary>
  String? get References =>
      PropertyBag[EmailMessageSchema.References] as String?;

  set References(String? value) =>
      PropertyBag[EmailMessageSchema.References] = value;

  /// <summary>
  /// Gets or sets the sender (poster) of the post item.
  /// </summary>
  EmailAddress? get Sender =>
      PropertyBag[EmailMessageSchema.Sender] as EmailAddress?;

  set Sender(EmailAddress? value) =>
      PropertyBag[EmailMessageSchema.Sender] = value;
}
