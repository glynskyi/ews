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
import 'package:ews/ComplexProperties/ConversationId.dart' as complex;
import 'package:ews/ComplexProperties/Flag.dart';
import 'package:ews/ComplexProperties/FolderId.dart';
import 'package:ews/ComplexProperties/ItemIdCollection.dart';
import 'package:ews/ComplexProperties/StringList.dart';
import 'package:ews/Core/EwsUtilities.dart';
import 'package:ews/Core/PropertySet.dart';
import 'package:ews/Core/Requests/ApplyConversationActionRequest.dart';
import 'package:ews/Core/Responses/ServiceResponse.dart';
import 'package:ews/Core/Responses/ServiceResponseCollection.dart';
import 'package:ews/Core/ServiceObjects/Schemas/ConversationSchema.dart';
import 'package:ews/Core/ServiceObjects/Schemas/ServiceObjectSchema.dart';
import 'package:ews/Core/ServiceObjects/ServiceObject.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/AffectedTaskOccurrence.dart';
import 'package:ews/Enumerations/ConversationAction.dart';
import 'package:ews/Enumerations/ConversationFlagStatus.dart';
import 'package:ews/Enumerations/DeleteMode.dart';
import 'package:ews/Enumerations/ExchangeVersion.dart';
import 'package:ews/Enumerations/IconIndex.dart' as enumerations;
import 'package:ews/Enumerations/Importance.dart' as enumerations;
import 'package:ews/Enumerations/ItemFlagStatus.dart';
import 'package:ews/Enumerations/RetentionType.dart';
import 'package:ews/Enumerations/SendCancellationsMode.dart';
import 'package:ews/Enumerations/ServiceErrorHandling.dart';
import 'package:ews/Exceptions/NotSupportedException.dart';
import 'package:ews/PropertyDefinitions/PropertyDefinition.dart';
import 'package:ews/misc/ConversationAction.dart';
import 'package:ews/misc/FolderIdWrapper.dart';
import 'package:ews/misc/OutParam.dart';
import 'package:ews/misc/Uuid.dart';

/// <summary>
/// Represents a collection of Conversation related properties.
/// Properties available on this object are defined in the ConversationSchema class.
/// </summary>
//    [ServiceObjectDefinition(XmlElementNames.Conversation)]
class Conversation extends ServiceObject {
  /// <summary>
  /// Initializes an unsaved local instance of <see cref="Conversation"/>.
  /// </summary>
  /// <param name="service">The ExchangeService object to which the item will be bound.</param>
  Conversation(super.service);

  @override
  ServiceObjectDefinitionAttribute getServiceObjectDefinitionAttribute() {
    return ServiceObjectDefinitionAttribute(XmlElementNames.Conversation);
  }

  /// <summary>
  /// method to return the schema associated with this type of object.
  /// </summary>
  /// <returns>The schema associated with this type of object.</returns>
  @override
  ServiceObjectSchema GetSchema() {
    return ConversationSchema.Instance;
  }

  /// <summary>
  /// Gets the minimum required server version.
  /// </summary>
  /// <returns>Earliest Exchange version in which this service object type is supported.</returns>
  @override
  ExchangeVersion GetMinimumRequiredServerVersion() {
    return ExchangeVersion.Exchange2010_SP1;
  }

  /// <summary>
  /// The property definition for the Id of this object.
  /// </summary>
  /// <returns>A PropertyDefinition instance.</returns>
  @override
  PropertyDefinition GetIdPropertyDefinition() {
    return ConversationSchema.Id;
  }

  // #region Not Supported Methods or properties

  /// <summary>
  /// This method is not supported in this object.
  /// Loads the specified set of properties on the object.
  /// </summary>
  /// <param name="propertySet">The properties to load.</param>
  @override
  Future<void> InternalLoad(PropertySet propertySet) {
    throw NotSupportedException();
  }

  /// <summary>
  /// This is not supported in this object.
  /// Deletes the object.
  /// </summary>
  /// <param name="deleteMode">The deletion mode.</param>
  /// <param name="sendCancellationsMode">Indicates whether meeting cancellation messages should be sent.</param>
  /// <param name="affectedTaskOccurrences">Indicate which occurrence of a recurring task should be deleted.</param>
  @override
  Future<void> InternalDelete(
    DeleteMode deleteMode,
    SendCancellationsMode? sendCancellationsMode,
    AffectedTaskOccurrence? affectedTaskOccurrences,
  ) {
    throw NotSupportedException();
  }

  /// <summary>
  /// This method is not supported in this object.
  /// Gets the name of the change XML element.
  /// </summary>
  /// <returns>XML element name,</returns>
  @override
  String GetChangeXmlElementName() {
    throw NotSupportedException();
  }

  /// <summary>
  /// This method is not supported in this object.
  /// Gets the name of the delete field XML element.
  /// </summary>
  /// <returns>XML element name,</returns>
  @override
  String GetDeleteFieldXmlElementName() {
    throw NotSupportedException();
  }

  /// <summary>
  /// This method is not supported in this object.
  /// Gets the name of the set field XML element.
  /// </summary>
  /// <returns>XML element name,</returns>
  @override
  String GetSetFieldXmlElementName() {
    throw NotSupportedException();
  }

  /// <summary>
  /// This method is not supported in this object.
  /// Gets a value indicating whether a time zone SOAP header should be emitted in a CreateItem
  /// or UpdateItem request so this item can be property saved or updated.
  /// </summary>
  /// <param name="isUpdateOperation">Indicates whether the operation being petrformed is an update operation.</param>
  /// <returns><c>true</c> if a time zone SOAP header should be emitted; otherwise, <c>false</c>.</returns>
  @override
  bool GetIsTimeZoneHeaderRequired(bool isUpdateOperation) {
    throw NotSupportedException();
  }

  // #endregion

  // #region Conversation Action Methods

  /// <summary>
  /// Sets up a conversation so that any item received within that conversation is always categorized.
  /// Calling this method results in a call to EWS.
  /// </summary>
  /// <param name="categories">The categories that should be stamped on items in the conversation.</param>
  /// <param name="processSynchronously">Indicates whether the method should return only once enabling this rule and stamping existing items
  /// in the conversation is completely done. If processSynchronously is false, the method returns immediately.
  /// </param>
  Future<void> EnableAlwaysCategorizeItems(
    Iterable<String> categories,
    bool processSynchronously,
  ) async {
    // ExchangeService.EnableAlwaysCategorizeItemsInConversations
    EwsUtilities.ValidateParamCollection(categories, "categories");
    (await _ApplyConversationAction(
      ConversationActionType.AlwaysCategorize,
      [Id!],
      processSynchronously,
      StringList.fromStrings(categories),
      false,
      null,
      ServiceErrorHandling.ReturnErrors,
    ))[0].ThrowIfNecessary();
  }

  /// <summary>
  /// Sets up a conversation so that any item received within that conversation is no longer categorized.
  /// Calling this method results in a call to EWS.
  /// </summary>
  /// <param name="processSynchronously">Indicates whether the method should return only once disabling this rule and removing the categories from existing items
  /// in the conversation is completely done. If processSynchronously is false, the method returns immediately.
  /// </param>
  Future<void> DisableAlwaysCategorizeItems(bool processSynchronously) async {
    // ExchangeService.DisableAlwaysCategorizeItemsInConversations
    (await _ApplyConversationAction(
      ConversationActionType.AlwaysCategorize,
      [Id!],
      processSynchronously,
      null,
      false,
      null,
      ServiceErrorHandling.ReturnErrors,
    ))[0].ThrowIfNecessary();
  }

  /// <summary>
  /// Sets up a conversation so that any item received within that conversation is always moved to Deleted Items folder.
  /// Calling this method results in a call to EWS.
  /// </summary>
  /// <param name="processSynchronously">Indicates whether the method should return only once enabling this rule and deleting existing items
  /// in the conversation is completely done. If processSynchronously is false, the method returns immediately.
  /// </param>
  Future<void> EnableAlwaysDeleteItems(bool processSynchronously) async {
    // ExchangeService.EnableAlwaysDeleteItemsInConversations
    (await _ApplyConversationAction(
      ConversationActionType.AlwaysDelete,
      [Id!],
      processSynchronously,
      null,
      true,
      null,
      ServiceErrorHandling.ReturnErrors,
    ))[0].ThrowIfNecessary();
  }

  /// <summary>
  /// Sets up a conversation so that any item received within that conversation is no longer moved to Deleted Items folder.
  /// Calling this method results in a call to EWS.
  /// </summary>
  /// <param name="processSynchronously">Indicates whether the method should return only once disabling this rule and restoring the items
  /// in the conversation is completely done. If processSynchronously is false, the method returns immediately.
  /// </param>
  Future<void> DisableAlwaysDeleteItems(bool processSynchronously) async {
    // ExchangeService.DisableAlwaysDeleteItemsInConversations
    (await _ApplyConversationAction(
      ConversationActionType.AlwaysDelete,
      [Id!],
      processSynchronously,
      null,
      false,
      null,
      ServiceErrorHandling.ReturnErrors,
    ))[0].ThrowIfNecessary();
  }

  /// <summary>
  /// Sets up a conversation so that any item received within that conversation is always moved to a specific folder.
  /// Calling this method results in a call to EWS.
  /// </summary>
  /// <param name="destinationFolderId">The Id of the folder to which conversation items should be moved.</param>
  /// <param name="processSynchronously">Indicates whether the method should return only once enabling this rule
  /// and moving existing items in the conversation is completely done. If processSynchronously is false, the method
  /// returns immediately.
  /// </param>
  Future<void> EnableAlwaysMoveItems(
    FolderId destinationFolderId,
    bool processSynchronously,
  ) async {
    // ExchangeService.EnableAlwaysMoveItemsInConversations
    EwsUtilities.ValidateParam(destinationFolderId, "destinationFolderId");
    (await _ApplyConversationAction(
      ConversationActionType.AlwaysMove,
      [Id!],
      processSynchronously,
      null,
      false,
      destinationFolderId,
      ServiceErrorHandling.ReturnErrors,
    ))[0].ThrowIfNecessary();
  }

  /// <summary>
  /// Sets up a conversation so that any item received within that conversation is no longer moved to a specific
  /// folder. Calling this method results in a call to EWS.
  /// </summary>
  /// <param name="processSynchronously">Indicates whether the method should return only once disabling this
  /// rule is completely done. If processSynchronously is false, the method returns immediately.
  /// </param>
  Future<void> DisableAlwaysMoveItemsInConversation(
    bool processSynchronously,
  ) async {
    // ExchangeService.DisableAlwaysMoveItemsInConversations
    (await _ApplyConversationAction(
      ConversationActionType.AlwaysMove,
      [Id!],
      processSynchronously,
      null,
      false,
      null,
      ServiceErrorHandling.ReturnErrors,
    ))[0].ThrowIfNecessary();
  }

  /// <summary>
  /// Deletes items in the specified conversation.
  /// Calling this method results in a call to EWS.
  /// </summary>
  /// <param name="contextFolderId">The Id of the folder items must belong to in order to be deleted. If contextFolderId is
  /// null, items across the entire mailbox are deleted.</param>
  /// <param name="deleteMode">The deletion mode.</param>
  Future<void> DeleteItems(
    FolderId? contextFolderId,
    DeleteMode deleteMode,
  ) async {
    // ExchangeService.DeleteItemsInConversations
    (await _ApplyConversationOneTimeAction(
      ConversationActionType.Delete,
      [MapEntry(Id!, GlobalLastDeliveryTime)],
      contextFolderId,
      null,
      deleteMode,
      null,
      null,
      null,
      null,
      null,
      ServiceErrorHandling.ReturnErrors,
    ))[0].ThrowIfNecessary();
  }

  /// <summary>
  /// Moves items in the specified conversation to a specific folder.
  /// Calling this method results in a call to EWS.
  /// </summary>
  /// <param name="contextFolderId">The Id of the folder items must belong to in order to be moved. If contextFolderId is null,
  /// items across the entire mailbox are moved.</param>
  /// <param name="destinationFolderId">The Id of the destination folder.</param>
  Future<void> MoveItemsInConversation(
    FolderId? contextFolderId,
    FolderId destinationFolderId,
  ) async {
    // ExchangeService.MoveItemsInConversations
    EwsUtilities.ValidateParam(destinationFolderId, "destinationFolderId");
    (await _ApplyConversationOneTimeAction(
      ConversationActionType.Move,
      [MapEntry(Id!, GlobalLastDeliveryTime)],
      contextFolderId,
      destinationFolderId,
      null,
      null,
      null,
      null,
      null,
      null,
      ServiceErrorHandling.ReturnErrors,
    ))[0].ThrowIfNecessary();
  }

  /// <summary>
  /// Copies items in the specified conversation to a specific folder. Calling this method results in a call to EWS.
  /// </summary>
  /// <param name="contextFolderId">The Id of the folder items must belong to in order to be copied. If contextFolderId
  /// is null, items across the entire mailbox are copied.</param>
  /// <param name="destinationFolderId">The Id of the destination folder.</param>
  Future<void> CopyItemsInConversation(
    FolderId? contextFolderId,
    FolderId destinationFolderId,
  ) async {
    // ExchangeService.CopyItemsInConversations
    EwsUtilities.ValidateParam(destinationFolderId, "destinationFolderId");
    (await _ApplyConversationOneTimeAction(
      ConversationActionType.Copy,
      [MapEntry(Id!, GlobalLastDeliveryTime)],
      contextFolderId,
      destinationFolderId,
      null,
      null,
      null,
      null,
      null,
      null,
      ServiceErrorHandling.ReturnErrors,
    ))[0].ThrowIfNecessary();
  }

  /// <summary>
  /// Sets the read state of items in the specified conversation. Calling this method results in a call to EWS.
  /// </summary>
  /// <param name="contextFolderId">The Id of the folder items must belong to in order for their read state to
  /// be set. If contextFolderId is null, the read states of items across the entire mailbox are set.</param>
  /// <param name="isRead">if set to <c>true</c>, conversation items are marked as read; otherwise they are
  /// marked as unread.</param>
  Future<void> SetReadStateForItemsInConversation(
    FolderId? contextFolderId,
    bool isRead,
  ) async {
    // ExchangeService.SetReadStateForItemsInConversations
    (await _ApplyConversationOneTimeAction(
      ConversationActionType.SetReadState,
      [MapEntry(Id!, GlobalLastDeliveryTime)],
      contextFolderId,
      null,
      null,
      isRead,
      null,
      null,
      null,
      null,
      ServiceErrorHandling.ReturnErrors,
    ))[0].ThrowIfNecessary();
  }

  /// <summary>
  /// Sets the read state of items in the specified conversation. Calling this method results in a call to EWS.
  /// </summary>
  /// <param name="contextFolderId">The Id of the folder items must belong to in order for their read state to
  /// be set. If contextFolderId is null, the read states of items across the entire mailbox are set.</param>
  /// <param name="isRead">if set to <c>true</c>, conversation items are marked as read; otherwise they are
  /// marked as unread.</param>
  /// <param name="suppressReadReceipts">if set to <c>true</c> read receipts are suppressed.</param>
  Future<void> SetReadStateForItemsInConversationWithSuppressReadReceipts(
    FolderId? contextFolderId,
    bool isRead,
    bool suppressReadReceipts,
  ) async {
    // ExchangeService.SetReadStateForItemsInConversations (with suppressReadReceipts)
    EwsUtilities.ValidateMethodVersion(
      Service,
      ExchangeVersion.Exchange2013,
      "SetReadStateForItemsInConversations",
    );
    (await _ApplyConversationOneTimeAction(
      ConversationActionType.SetReadState,
      [MapEntry(Id!, GlobalLastDeliveryTime)],
      contextFolderId,
      null,
      null,
      isRead,
      null,
      null,
      null,
      suppressReadReceipts,
      ServiceErrorHandling.ReturnErrors,
    ))[0].ThrowIfNecessary();
  }

  /// <summary>
  /// Sets the retention policy of items in the specified conversation. Calling this method results in a call to EWS.
  /// </summary>
  /// <param name="contextFolderId">The Id of the folder items must belong to in order for their retention policy to
  /// be set. If contextFolderId is null, the retention policy of items across the entire mailbox are set.</param>
  /// <param name="retentionPolicyType">Retention policy type.</param>
  /// <param name="retentionPolicyTagId">Retention policy tag id.  Null will clear the policy.</param>
  Future<void> SetRetentionPolicyForItemsInConversation(
    FolderId? contextFolderId,
    RetentionType retentionPolicyType,
    Uuid? retentionPolicyTagId,
  ) async {
    // ExchangeService.SetRetentionPolicyForItemsInConversations
    (await _ApplyConversationOneTimeAction(
      ConversationActionType.SetRetentionPolicy,
      [MapEntry(Id!, GlobalLastDeliveryTime)],
      contextFolderId,
      null,
      null,
      null,
      retentionPolicyType,
      retentionPolicyTagId,
      null,
      null,
      ServiceErrorHandling.ReturnErrors,
    ))[0].ThrowIfNecessary();
  }

  /// <summary>
  /// Flag conversation items as complete. Calling this method results in a call to EWS.
  /// </summary>
  /// <param name="contextFolderId">The Id of the folder items must belong to in order to be flagged as complete. If contextFolderId is
  /// null, items in conversation across the entire mailbox are marked as complete.</param>
  /// <param name="completeDate">The complete date (can be null).</param>
  Future<void> FlagItemsComplete(
    FolderId? contextFolderId,
    DateTime? completeDate,
  ) async {
    Flag flag = Flag()..FlagStatus = ItemFlagStatus.Complete;

    if (completeDate != null) {
      flag.CompleteDate = completeDate;
    }

    await _SetFlagStatusForItemsInConversation(contextFolderId, flag);
  }

  /// <summary>
  /// Clear flags for conversation items. Calling this method results in a call to EWS.
  /// </summary>
  /// <param name="contextFolderId">The Id of the folder items must belong to in order to be unflagged. If contextFolderId is
  /// null, flags for items in conversation across the entire mailbox are cleared.</param>
  Future<void> ClearItemFlags(FolderId? contextFolderId) async {
    Flag flag = Flag()..FlagStatus = ItemFlagStatus.NotFlagged;

    await _SetFlagStatusForItemsInConversation(contextFolderId, flag);
  }

  /// <summary>
  /// Flags conversation items. Calling this method results in a call to EWS.
  /// </summary>
  /// <param name="contextFolderId">The Id of the folder items must belong to in order to be flagged. If contextFolderId is
  /// null, items in conversation across the entire mailbox are flagged.</param>
  /// <param name="startDate">The start date (can be null).</param>
  /// <param name="dueDate">The due date (can be null).</param>
  Future<void> FlagItems(
    FolderId? contextFolderId,
    DateTime? startDate,
    DateTime? dueDate,
  ) async {
    Flag flag = Flag()..FlagStatus = ItemFlagStatus.Flagged;

    if (startDate != null) {
      flag.StartDate = startDate;
    }

    if (dueDate != null) {
      flag.DueDate = dueDate;
    }

    await _SetFlagStatusForItemsInConversation(contextFolderId, flag);
  }

  /// <summary>
  /// Mirrors ExchangeService.SetFlagStatusForItemsInConversations for this conversation.
  /// </summary>
  Future<void> _SetFlagStatusForItemsInConversation(
    FolderId? contextFolderId,
    Flag flagStatus,
  ) async {
    EwsUtilities.ValidateMethodVersion(
      Service,
      ExchangeVersion.Exchange2013,
      "SetFlagStatusForItemsInConversations",
    );
    (await _ApplyConversationOneTimeAction(
      ConversationActionType.Flag,
      [MapEntry(Id!, GlobalLastDeliveryTime)],
      contextFolderId,
      null,
      null,
      null,
      null,
      null,
      flagStatus,
      null,
      ServiceErrorHandling.ReturnErrors,
    ))[0].ThrowIfNecessary();
  }

  /// <summary>
  /// Applies ConversationAction on the specified conversation.
  /// Mirrors the private ExchangeService.ApplyConversationAction.
  /// </summary>
  /// <param name="actionType">ConversationAction</param>
  /// <param name="conversationIds">The conversation ids.</param>
  /// <param name="processRightAway">True to process at once . This is blocking
  /// and false to let the Assitant process it in the back ground</param>
  /// <param name="categories">Catgories that need to be stamped can be null or empty</param>
  /// <param name="enableAlwaysDelete">True moves every current conversation item to deleted items.
  /// False moves every current conversation item from deleted folder and disables always delete.</param>
  /// <param name="destinationFolderId">Applicable if the action is AlwaysMove. This moves every current message and future
  /// message in the conversation to the folder. Can be null.</param>
  /// <param name="errorHandlingMode">The error handling mode.</param>
  /// <returns>A ServiceResponseCollection providing response for each of the specified conversation ids.</returns>
  Future<ServiceResponseCollection<ServiceResponse>> _ApplyConversationAction(
    ConversationActionType actionType,
    Iterable<complex.ConversationId> conversationIds,
    bool processRightAway,
    StringList? categories,
    bool enableAlwaysDelete,
    FolderId? destinationFolderId,
    ServiceErrorHandling errorHandlingMode,
  ) {
    EwsUtilities.Assert(
      actionType == ConversationActionType.AlwaysCategorize ||
          actionType == ConversationActionType.AlwaysMove ||
          actionType == ConversationActionType.AlwaysDelete,
      "ApplyConversationAction",
      "Invalid actionType",
    );

    EwsUtilities.ValidateParam(conversationIds, "conversationId");
    EwsUtilities.ValidateMethodVersion(
      Service,
      ExchangeVersion.Exchange2010_SP1,
      "ApplyConversationAction",
    );

    ApplyConversationActionRequest request = ApplyConversationActionRequest(
      Service,
      errorHandlingMode,
    );

    for (final conversationId in conversationIds) {
      ConversationAction action = ConversationAction();

      action.Action = actionType;
      action.ConversationId = conversationId;
      action.ProcessRightAway = processRightAway;
      action.Categories = categories;
      action.EnableAlwaysDelete = enableAlwaysDelete;
      action.DestinationFolderId = destinationFolderId != null
          ? FolderIdWrapper(destinationFolderId)
          : null;

      request.ConversationActions.add(action);
    }

    return request.Execute();
  }

  /// <summary>
  /// Applies one time conversation action on items in specified folder inside
  /// the conversation. Mirrors the private ExchangeService.ApplyConversationOneTimeAction.
  /// </summary>
  /// <param name="actionType">The action.</param>
  /// <param name="idTimePairs">The id time pairs.</param>
  /// <param name="contextFolderId">The context folder id.</param>
  /// <param name="destinationFolderId">The destination folder id.</param>
  /// <param name="deleteType">Type of the delete.</param>
  /// <param name="isRead">The is read.</param>
  /// <param name="retentionPolicyType">Retention policy type.</param>
  /// <param name="retentionPolicyTagId">Retention policy tag id.  Null will clear the policy.</param>
  /// <param name="flag">Flag status.</param>
  /// <param name="suppressReadReceipts">Suppress read receipts flag.</param>
  /// <param name="errorHandlingMode">The error handling mode.</param>
  /// <returns></returns>
  Future<ServiceResponseCollection<ServiceResponse>>
  _ApplyConversationOneTimeAction(
    ConversationActionType actionType,
    Iterable<MapEntry<complex.ConversationId, DateTime?>> idTimePairs,
    FolderId? contextFolderId,
    FolderId? destinationFolderId,
    DeleteMode? deleteType,
    bool? isRead,
    RetentionType? retentionPolicyType,
    Uuid? retentionPolicyTagId,
    Flag? flag,
    bool? suppressReadReceipts,
    ServiceErrorHandling errorHandlingMode,
  ) {
    EwsUtilities.Assert(
      actionType == ConversationActionType.Move ||
          actionType == ConversationActionType.Delete ||
          actionType == ConversationActionType.SetReadState ||
          actionType == ConversationActionType.SetRetentionPolicy ||
          actionType == ConversationActionType.Copy ||
          actionType == ConversationActionType.Flag,
      "ApplyConversationOneTimeAction",
      "Invalid actionType",
    );

    EwsUtilities.ValidateParamCollection(idTimePairs, "idTimePairs");
    EwsUtilities.ValidateMethodVersion(
      Service,
      ExchangeVersion.Exchange2010_SP1,
      "ApplyConversationAction",
    );

    ApplyConversationActionRequest request = ApplyConversationActionRequest(
      Service,
      errorHandlingMode,
    );

    for (final idTimePair in idTimePairs) {
      ConversationAction action = ConversationAction();

      action.Action = actionType;
      action.ConversationId = idTimePair.key;
      action.ContextFolderId = contextFolderId != null
          ? FolderIdWrapper(contextFolderId)
          : null;
      action.DestinationFolderId = destinationFolderId != null
          ? FolderIdWrapper(destinationFolderId)
          : null;
      action.ConversationLastSyncTime = idTimePair.value;
      action.IsRead = isRead;
      action.DeleteType = deleteType;
      action.RetentionPolicyType = retentionPolicyType;
      action.RetentionPolicyTagId = retentionPolicyTagId;
      action.Flag = flag;
      action.SuppressReadReceipts = suppressReadReceipts;

      request.ConversationActions.add(action);
    }

    return request.Execute();
  }

  // #endregion

  // #region Properties

  /// <summary>
  /// Gets the Id of this Conversation.
  /// </summary>
  complex.ConversationId? get Id =>
      PropertyBag[GetIdPropertyDefinition()] as complex.ConversationId?;

  /// <summary>
  /// Gets the topic of this Conversation.
  /// </summary>
  String get Topic {
    // This property need not be present hence the property bag may not contain it.
    // Check for the presence of this property before accessing it.
    if (PropertyBag.Contains(ConversationSchema.Topic)) {
      OutParam<String> returnValue = OutParam<String>();
      PropertyBag.TryGetPropertyTypeGeneric<String>(
        ConversationSchema.Topic,
        returnValue,
      );
      return returnValue.param ?? "";
    }

    return "";
  }

  /// <summary>
  /// Gets a list of all the people who have received messages in this conversation in the current folder only.
  /// </summary>
  StringList? get UniqueRecipients =>
      PropertyBag[ConversationSchema.UniqueRecipients] as StringList?;

  /// <summary>
  /// Gets a list of all the people who have received messages in this conversation across all folders in the mailbox.
  /// </summary>
  StringList? get GlobalUniqueRecipients =>
      PropertyBag[ConversationSchema.GlobalUniqueRecipients] as StringList?;

  /// <summary>
  /// Gets a list of all the people who have sent messages that are currently unread in this conversation in the current folder only.
  /// </summary>
  StringList? get UniqueUnreadSenders =>
      _TryGetOptional<StringList>(ConversationSchema.UniqueUnreadSenders);

  /// <summary>
  /// Gets a list of all the people who have sent messages that are currently unread in this conversation across all folders in the mailbox.
  /// </summary>
  StringList? get GlobalUniqueUnreadSenders =>
      _TryGetOptional<StringList>(ConversationSchema.GlobalUniqueUnreadSenders);

  /// <summary>
  /// Gets a list of all the people who have sent messages in this conversation in the current folder only.
  /// </summary>
  StringList? get UniqueSenders =>
      PropertyBag[ConversationSchema.UniqueSenders] as StringList?;

  /// <summary>
  /// Gets a list of all the people who have sent messages in this conversation across all folders in the mailbox.
  /// </summary>
  StringList? get GlobalUniqueSenders =>
      PropertyBag[ConversationSchema.GlobalUniqueSenders] as StringList?;

  /// <summary>
  /// Gets the delivery time of the message that was last received in this conversation in the current folder only.
  /// </summary>
  DateTime? get LastDeliveryTime =>
      PropertyBag[ConversationSchema.LastDeliveryTime] as DateTime?;

  /// <summary>
  /// Gets the delivery time of the message that was last received in this conversation across all folders in the mailbox.
  /// </summary>
  DateTime? get GlobalLastDeliveryTime =>
      PropertyBag[ConversationSchema.GlobalLastDeliveryTime] as DateTime?;

  /// <summary>
  /// Gets a list summarizing the categories stamped on messages in this conversation, in the current folder only.
  /// </summary>
  StringList? get Categories =>
      _TryGetOptional<StringList>(ConversationSchema.Categories);

  /// <summary>
  /// Gets a list summarizing the categories stamped on messages in this conversation, across all folders in the mailbox.
  /// </summary>
  StringList? get GlobalCategories =>
      _TryGetOptional<StringList>(ConversationSchema.GlobalCategories);

  /// <summary>
  /// Gets the flag status for this conversation, calculated by aggregating individual messages flag status in the current folder.
  /// </summary>
  ConversationFlagStatus get FlagStatus =>
      _TryGetOptional<ConversationFlagStatus>(ConversationSchema.FlagStatus) ??
      ConversationFlagStatus.NotFlagged;

  /// <summary>
  /// Gets the flag status for this conversation, calculated by aggregating individual messages flag status across all folders in the mailbox.
  /// </summary>
  ConversationFlagStatus get GlobalFlagStatus =>
      _TryGetOptional<ConversationFlagStatus>(
        ConversationSchema.GlobalFlagStatus,
      ) ??
      ConversationFlagStatus.NotFlagged;

  /// <summary>
  /// Gets a value indicating if at least one message in this conversation, in the current folder only, has an attachment.
  /// </summary>
  bool? get HasAttachments =>
      PropertyBag[ConversationSchema.HasAttachments] as bool?;

  /// <summary>
  /// Gets a value indicating if at least one message in this conversation, across all folders in the mailbox, has an attachment.
  /// </summary>
  bool? get GlobalHasAttachments =>
      PropertyBag[ConversationSchema.GlobalHasAttachments] as bool?;

  /// <summary>
  /// Gets the total number of messages in this conversation in the current folder only.
  /// </summary>
  int? get MessageCount => PropertyBag[ConversationSchema.MessageCount] as int?;

  /// <summary>
  /// Gets the total number of messages in this conversation across all folders in the mailbox.
  /// </summary>
  int? get GlobalMessageCount =>
      PropertyBag[ConversationSchema.GlobalMessageCount] as int?;

  /// <summary>
  /// Gets the total number of unread messages in this conversation in the current folder only.
  /// </summary>
  int get UnreadCount =>
      _TryGetOptional<int>(ConversationSchema.UnreadCount) ?? 0;

  /// <summary>
  /// Gets the total number of unread messages in this conversation across all folders in the mailbox.
  /// </summary>
  int get GlobalUnreadCount =>
      _TryGetOptional<int>(ConversationSchema.GlobalUnreadCount) ?? 0;

  /// <summary>
  /// Gets the size of this conversation, calculated by adding the sizes of all messages in the conversation in the current folder only.
  /// </summary>
  int? get Size => PropertyBag[ConversationSchema.Size] as int?;

  /// <summary>
  /// Gets the size of this conversation, calculated by adding the sizes of all messages in the conversation across all folders in the mailbox.
  /// </summary>
  int? get GlobalSize => PropertyBag[ConversationSchema.GlobalSize] as int?;

  /// <summary>
  /// Gets a list summarizing the classes of the items in this conversation, in the current folder only.
  /// </summary>
  StringList? get ItemClasses =>
      PropertyBag[ConversationSchema.ItemClasses] as StringList?;

  /// <summary>
  /// Gets a list summarizing the classes of the items in this conversation, across all folders in the mailbox.
  /// </summary>
  StringList? get GlobalItemClasses =>
      PropertyBag[ConversationSchema.GlobalItemClasses] as StringList?;

  /// <summary>
  /// Gets the importance of this conversation, calculated by aggregating individual messages importance in the current folder only.
  /// </summary>
  enumerations.Importance? get Importance =>
      PropertyBag[ConversationSchema.Importance] as enumerations.Importance?;

  /// <summary>
  /// Gets the importance of this conversation, calculated by aggregating individual messages importance across all folders in the mailbox.
  /// </summary>
  enumerations.Importance? get GlobalImportance =>
      PropertyBag[ConversationSchema.GlobalImportance]
          as enumerations.Importance?;

  /// <summary>
  /// Gets the Ids of the messages in this conversation, in the current folder only.
  /// </summary>
  ItemIdCollection? get ItemIds =>
      PropertyBag[ConversationSchema.ItemIds] as ItemIdCollection?;

  /// <summary>
  /// Gets the Ids of the messages in this conversation, across all folders in the mailbox.
  /// </summary>
  ItemIdCollection? get GlobalItemIds =>
      PropertyBag[ConversationSchema.GlobalItemIds] as ItemIdCollection?;

  /// <summary>
  /// Gets the date and time this conversation was last modified.
  /// </summary>
  DateTime? get LastModifiedTime =>
      PropertyBag[ConversationSchema.LastModifiedTime] as DateTime?;

  /// <summary>
  /// Gets the conversation instance key.
  /// </summary>
  Uint8List? get InstanceKey =>
      PropertyBag[ConversationSchema.InstanceKey] as Uint8List?;

  /// <summary>
  /// Gets the conversation Preview.
  /// </summary>
  String? get Preview => PropertyBag[ConversationSchema.Preview] as String?;

  /// <summary>
  /// Gets the conversation IconIndex.
  /// </summary>
  enumerations.IconIndex? get IconIndex =>
      PropertyBag[ConversationSchema.IconIndex] as enumerations.IconIndex?;

  /// <summary>
  /// Gets the conversation global IconIndex.
  /// </summary>
  enumerations.IconIndex? get GlobalIconIndex =>
      PropertyBag[ConversationSchema.GlobalIconIndex]
          as enumerations.IconIndex?;

  /// <summary>
  /// Gets the draft item ids.
  /// </summary>
  ItemIdCollection? get DraftItemIds =>
      PropertyBag[ConversationSchema.DraftItemIds] as ItemIdCollection?;

  /// <summary>
  /// Gets a value indicating if at least one message in this conversation, in the current folder only, is an IRM.
  /// </summary>
  bool? get HasIrm => PropertyBag[ConversationSchema.HasIrm] as bool?;

  /// <summary>
  /// Gets a value indicating if at least one message in this conversation, across all folders in the mailbox, is an IRM.
  /// </summary>
  bool? get GlobalHasIrm =>
      PropertyBag[ConversationSchema.GlobalHasIrm] as bool?;

  /// <summary>
  /// Reads an optional property: the property need not be present, hence
  /// the property bag may not contain it.
  /// </summary>
  T? _TryGetOptional<T>(PropertyDefinition propertyDefinition) {
    if (PropertyBag.Contains(propertyDefinition)) {
      OutParam<T> returnValue = OutParam<T>();
      PropertyBag.TryGetPropertyTypeGeneric<T>(propertyDefinition, returnValue);
      return returnValue.param;
    }
    return null;
  }

  // #endregion
}
