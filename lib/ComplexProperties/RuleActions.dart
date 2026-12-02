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

import 'package:ews/ComplexProperties/ComplexProperty.dart';
import 'package:ews/ComplexProperties/EmailAddress.dart';
import 'package:ews/ComplexProperties/EmailAddressCollection.dart';
import 'package:ews/ComplexProperties/FolderId.dart';
import 'package:ews/ComplexProperties/ItemId.dart';
import 'package:ews/ComplexProperties/StringList.dart';
import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/EwsServiceXmlWriter.dart';
import 'package:ews/Core/EwsUtilities.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/Importance.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/misc/MobilePhone.dart';

/// <summary>
/// Represents the set of actions available for a rule.
/// </summary>
class RuleActions extends ComplexProperty {
  /// <summary>
  /// SMS recipient address type.
  /// </summary>
  /* private */
  static const String MobileType = "MOBILE";

  /// <summary>
  /// The AssignCategories action.
  /// </summary>
  /* private */
  final StringList assignCategories = StringList();

  /// <summary>
  /// The CopyToFolder action.
  /// </summary>
  /* private */
  FolderId? copyToFolder;

  /// <summary>
  /// The Delete action.
  /// </summary>
  /* private */
  bool delete = false;

  /// <summary>
  /// The ForwardAsAttachmentToRecipients action.
  /// </summary>
  /* private */
  final EmailAddressCollection forwardAsAttachmentToRecipients =
      EmailAddressCollection(XmlElementNames.Address);

  /// <summary>
  /// The ForwardToRecipients action.
  /// </summary>
  /* private */
  final EmailAddressCollection forwardToRecipients = EmailAddressCollection(
    XmlElementNames.Address,
  );

  /// <summary>
  /// The MarkImportance action.
  /// </summary>
  /* private */
  Importance? markImportance;

  /// <summary>
  /// The MarkAsRead action.
  /// </summary>
  /* private */
  bool markAsRead = false;

  /// <summary>
  /// The MoveToFolder action.
  /// </summary>
  /* private */
  FolderId? moveToFolder;

  /// <summary>
  /// The PermanentDelete action.
  /// </summary>
  /* private */
  bool permanentDelete = false;

  /// <summary>
  /// The RedirectToRecipients action.
  /// </summary>
  /* private */
  final EmailAddressCollection redirectToRecipients = EmailAddressCollection(
    XmlElementNames.Address,
  );

  /// <summary>
  /// The SendSMSAlertToRecipients action.
  /// </summary>
  /* private */
  List<MobilePhone> sendSMSAlertToRecipients = <MobilePhone>[];

  /// <summary>
  /// The ServerReplyWithMessage action.
  /// </summary>
  /* private */
  ItemId? serverReplyWithMessage;

  /// <summary>
  /// The StopProcessingRules action.
  /// </summary>
  /* private */
  bool stopProcessingRules = false;

  /// <summary>
  /// Initializes a new instance of the <see cref="RulePredicates"/> class.
  /// </summary>
  RuleActions() : super();

  /// <summary>
  /// Gets the categories that should be stamped on incoming messages.
  /// To disable stamping incoming messages with categories, set
  /// AssignCategories to null.
  /// </summary>
  StringList get AssignCategories => assignCategories;

  /// <summary>
  /// Gets or sets the Id of the folder incoming messages should be copied to.
  /// To disable copying incoming messages to a folder, set CopyToFolder to null.
  /// </summary>
  FolderId? get CopyToFolder => copyToFolder;

  set CopyToFolder(FolderId? value) {
    if (CanSetFieldValue(copyToFolder, value)) {
      copyToFolder = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets a value indicating whether incoming messages should be
  /// automatically moved to the Deleted Items folder.
  /// </summary>
  bool get Delete => delete;

  set Delete(bool value) {
    if (CanSetFieldValue(delete, value)) {
      delete = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets the e-mail addresses to which incoming messages should be
  /// forwarded as attachments. To disable forwarding incoming messages
  /// as attachments, empty the ForwardAsAttachmentToRecipients list.
  /// </summary>
  EmailAddressCollection get ForwardAsAttachmentToRecipients =>
      forwardAsAttachmentToRecipients;

  /// <summary>
  /// Gets the e-mail addresses to which incoming messages should be forwarded.
  /// To disable forwarding incoming messages, empty the ForwardToRecipients list.
  /// </summary>
  EmailAddressCollection get ForwardToRecipients => forwardToRecipients;

  /// <summary>
  /// Gets or sets the importance that should be stamped on incoming
  /// messages. To disable the stamping of incoming messages with an
  /// importance, set MarkImportance to null.
  /// </summary>
  Importance? get MarkImportance => markImportance;

  set MarkImportance(Importance? value) {
    if (CanSetFieldValue(markImportance, value)) {
      markImportance = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets a value indicating whether incoming messages should be
  /// marked as read.
  /// </summary>
  bool get MarkAsRead => markAsRead;

  set MarkAsRead(bool value) {
    if (CanSetFieldValue(markAsRead, value)) {
      markAsRead = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets the Id of the folder to which incoming messages should be
  /// moved. To disable the moving of incoming messages to a folder, set
  /// CopyToFolder to null.
  /// </summary>
  FolderId? get MoveToFolder => moveToFolder;

  set MoveToFolder(FolderId? value) {
    if (CanSetFieldValue(moveToFolder, value)) {
      moveToFolder = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets a value indicating whether incoming messages should be
  /// permanently deleted. When a message is permanently deleted, it is never
  /// saved into the recipient's mailbox. To delete a message after it has
  /// been saved into the recipient's mailbox, use the Delete action.
  /// </summary>
  bool get PermanentDelete => permanentDelete;

  set PermanentDelete(bool value) {
    if (CanSetFieldValue(permanentDelete, value)) {
      permanentDelete = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets the e-mail addresses to which incoming messages should be
  /// redirecteded. To disable redirection of incoming messages, empty
  /// the RedirectToRecipients list. Unlike forwarded mail, redirected mail
  /// maintains the original sender and recipients.
  /// </summary>
  EmailAddressCollection get RedirectToRecipients => redirectToRecipients;

  /// <summary>
  /// Gets the phone numbers to which an SMS alert should be sent. To disable
  /// sending SMS alerts for incoming messages, empty the
  /// SendSMSAlertToRecipients list.
  /// </summary>
  List<MobilePhone> get SendSMSAlertToRecipients => sendSMSAlertToRecipients;

  /// <summary>
  /// Gets or sets the Id of the template message that should be sent
  /// as a reply to incoming messages. To disable automatic replies, set
  /// ServerReplyWithMessage to null.
  /// </summary>
  ItemId? get ServerReplyWithMessage => serverReplyWithMessage;

  set ServerReplyWithMessage(ItemId? value) {
    if (CanSetFieldValue(serverReplyWithMessage, value)) {
      serverReplyWithMessage = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets a value indicating whether subsequent rules should be
  /// evaluated.
  /// </summary>
  bool get StopProcessingRules => stopProcessingRules;

  set StopProcessingRules(bool value) {
    if (CanSetFieldValue(stopProcessingRules, value)) {
      stopProcessingRules = value;
      Changed();
    }
  }

  /// <summary>
  /// Tries to read element from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <returns>True if element was read.</returns>
  @override
  Future<bool> TryReadElementFromXml(EwsServiceXmlReader reader) async {
    switch (reader.LocalName) {
      case XmlElementNames.AssignCategories:
        await assignCategories.LoadFromXml(reader, reader.LocalName);
        return true;
      case XmlElementNames.CopyToFolder:
        await reader.ReadStartElementWithNamespace(
          XmlNamespace.NotSpecified,
          XmlElementNames.FolderId,
        );
        copyToFolder = FolderId();
        await copyToFolder!.LoadFromXml(reader, XmlElementNames.FolderId);
        await reader.ReadEndElementWithNamespace(
          XmlNamespace.NotSpecified,
          XmlElementNames.CopyToFolder,
        );
        return true;
      case XmlElementNames.Delete:
        delete = await reader.ReadElementValue<bool>() ?? false;
        return true;
      case XmlElementNames.ForwardAsAttachmentToRecipients:
        await forwardAsAttachmentToRecipients.LoadFromXml(
          reader,
          reader.LocalName,
        );
        return true;
      case XmlElementNames.ForwardToRecipients:
        await forwardToRecipients.LoadFromXml(reader, reader.LocalName);
        return true;
      case XmlElementNames.MarkImportance:
        markImportance = await reader.ReadElementValue<Importance>();
        return true;
      case XmlElementNames.MarkAsRead:
        markAsRead = await reader.ReadElementValue<bool>() ?? false;
        return true;
      case XmlElementNames.MoveToFolder:
        await reader.ReadStartElementWithNamespace(
          XmlNamespace.NotSpecified,
          XmlElementNames.FolderId,
        );
        moveToFolder = FolderId();
        await moveToFolder!.LoadFromXml(reader, XmlElementNames.FolderId);
        await reader.ReadEndElementWithNamespace(
          XmlNamespace.NotSpecified,
          XmlElementNames.MoveToFolder,
        );
        return true;
      case XmlElementNames.PermanentDelete:
        permanentDelete = await reader.ReadElementValue<bool>() ?? false;
        return true;
      case XmlElementNames.RedirectToRecipients:
        await redirectToRecipients.LoadFromXml(reader, reader.LocalName);
        return true;
      case XmlElementNames.SendSMSAlertToRecipients:
        EmailAddressCollection smsRecipientCollection = EmailAddressCollection(
          XmlElementNames.Address,
        );
        await smsRecipientCollection.LoadFromXml(reader, reader.LocalName);
        sendSMSAlertToRecipients =
            _ConvertSMSRecipientsFromEmailAddressCollectionToMobilePhoneCollection(
              smsRecipientCollection,
            );
        return true;
      case XmlElementNames.ServerReplyWithMessage:
        serverReplyWithMessage = ItemId();
        await serverReplyWithMessage!.LoadFromXml(reader, reader.LocalName);
        return true;
      case XmlElementNames.StopProcessingRules:
        stopProcessingRules = await reader.ReadElementValue<bool>() ?? false;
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
    if (AssignCategories.Count > 0) {
      AssignCategories.WriteToXml(writer, XmlElementNames.AssignCategories);
    }

    if (CopyToFolder != null) {
      writer.WriteStartElement(
        XmlNamespace.Types,
        XmlElementNames.CopyToFolder,
      );
      CopyToFolder!.WriteToXmlElemenetName(writer);
      writer.WriteEndElement();
    }

    if (Delete != false) {
      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.Delete,
        Delete,
      );
    }

    if (ForwardAsAttachmentToRecipients.Count > 0) {
      ForwardAsAttachmentToRecipients.WriteToXml(
        writer,
        XmlElementNames.ForwardAsAttachmentToRecipients,
      );
    }

    if (ForwardToRecipients.Count > 0) {
      ForwardToRecipients.WriteToXml(
        writer,
        XmlElementNames.ForwardToRecipients,
      );
    }

    if (MarkImportance != null) {
      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.MarkImportance,
        MarkImportance,
      );
    }

    if (MarkAsRead != false) {
      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.MarkAsRead,
        MarkAsRead,
      );
    }

    if (MoveToFolder != null) {
      writer.WriteStartElement(
        XmlNamespace.Types,
        XmlElementNames.MoveToFolder,
      );
      MoveToFolder!.WriteToXmlElemenetName(writer);
      writer.WriteEndElement();
    }

    if (PermanentDelete != false) {
      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.PermanentDelete,
        PermanentDelete,
      );
    }

    if (RedirectToRecipients.Count > 0) {
      RedirectToRecipients.WriteToXml(
        writer,
        XmlElementNames.RedirectToRecipients,
      );
    }

    if (SendSMSAlertToRecipients.isNotEmpty) {
      EmailAddressCollection emailCollection =
          _ConvertSMSRecipientsFromMobilePhoneCollectionToEmailAddressCollection(
            SendSMSAlertToRecipients,
          );
      emailCollection.WriteToXml(
        writer,
        XmlElementNames.SendSMSAlertToRecipients,
      );
    }

    if (ServerReplyWithMessage != null) {
      ServerReplyWithMessage!.WriteToXml(
        writer,
        XmlElementNames.ServerReplyWithMessage,
      );
    }

    if (StopProcessingRules != false) {
      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.StopProcessingRules,
        StopProcessingRules,
      );
    }
  }

  /// <summary>
  /// Validates this instance.
  /// </summary>
  @override
  void InternalValidate() {
    super.InternalValidate();
    EwsUtilities.ValidateParam(
      forwardAsAttachmentToRecipients,
      "ForwardAsAttachmentToRecipients",
    );
    EwsUtilities.ValidateParam(forwardToRecipients, "ForwardToRecipients");
    EwsUtilities.ValidateParam(redirectToRecipients, "RedirectToRecipients");
    for (MobilePhone sendSMSAlertToRecipient in sendSMSAlertToRecipients) {
      EwsUtilities.ValidateParam(
        sendSMSAlertToRecipient,
        "SendSMSAlertToRecipient",
      );
    }
  }

  /// <summary>
  /// Convert the SMS recipient list from EmailAddressCollection type to MobilePhone collection type.
  /// </summary>
  /// <param name="emailCollection">Recipient list in EmailAddressCollection type.</param>
  /// <returns>A MobilePhone collection object containing all SMS recipient in MobilePhone type. </returns>
  /* private */
  static List<MobilePhone>
  _ConvertSMSRecipientsFromEmailAddressCollectionToMobilePhoneCollection(
    EmailAddressCollection emailCollection,
  ) {
    List<MobilePhone> mobilePhoneCollection = <MobilePhone>[];
    for (EmailAddress emailAddress in emailCollection) {
      mobilePhoneCollection.add(
        MobilePhone.withNumber(emailAddress.Name, emailAddress.Address),
      );
    }
    return mobilePhoneCollection;
  }

  /// <summary>
  /// Convert the SMS recipient list from MobilePhone collection type to EmailAddressCollection type.
  /// </summary>
  /// <param name="recipientCollection">Recipient list in a MobilePhone collection type.</param>
  /// <returns>An EmailAddressCollection object containing recipients with "MOBILE" address type. </returns>
  /* private */
  static EmailAddressCollection
  _ConvertSMSRecipientsFromMobilePhoneCollectionToEmailAddressCollection(
    List<MobilePhone> recipientCollection,
  ) {
    EmailAddressCollection emailCollection = EmailAddressCollection(
      XmlElementNames.Address,
    );
    for (MobilePhone recipient in recipientCollection) {
      EmailAddress emailAddress = EmailAddress(
        name: recipient.Name,
        smtpAddress: recipient.PhoneNumber,
        routingType: RuleActions.MobileType,
      );
      emailCollection.Add(emailAddress);
    }
    return emailCollection;
  }
}
