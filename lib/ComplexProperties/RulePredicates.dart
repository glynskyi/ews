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
import 'package:ews/ComplexProperties/EmailAddressCollection.dart';
import 'package:ews/ComplexProperties/RulePredicateDateRange.dart';
import 'package:ews/ComplexProperties/RulePredicateSizeRange.dart';
import 'package:ews/ComplexProperties/StringList.dart';
import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/EwsServiceXmlWriter.dart';
import 'package:ews/Core/EwsUtilities.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/FlaggedForAction.dart' as enumerations;
import 'package:ews/Enumerations/Importance.dart' as enumerations;
import 'package:ews/Enumerations/Sensitivity.dart' as enumerations;
import 'package:ews/Enumerations/XmlNamespace.dart';

/// <summary>
/// Represents the set of conditions and exceptions available for a rule.
/// </summary>
class RulePredicates extends ComplexProperty {
  /// <summary>
  /// The HasCategories predicate.
  /// </summary>
  /* private */
  final StringList categories = StringList();

  /// <summary>
  /// The ContainsBodyStrings predicate.
  /// </summary>
  /* private */
  final StringList containsBodyStrings = StringList();

  /// <summary>
  /// The ContainsHeaderStrings predicate.
  /// </summary>
  /* private */
  final StringList containsHeaderStrings = StringList();

  /// <summary>
  /// The ContainsRecipientStrings predicate.
  /// </summary>
  /* private */
  final StringList containsRecipientStrings = StringList();

  /// <summary>
  /// The ContainsSenderStrings predicate.
  /// </summary>
  /* private */
  final StringList containsSenderStrings = StringList();

  /// <summary>
  /// The ContainsSubjectOrBodyStrings predicate.
  /// </summary>
  /* private */
  final StringList containsSubjectOrBodyStrings = StringList();

  /// <summary>
  /// The ContainsSubjectStrings predicate.
  /// </summary>
  /* private */
  final StringList containsSubjectStrings = StringList();

  /// <summary>
  /// The FlaggedForAction predicate.
  /// </summary>
  /* private */
  enumerations.FlaggedForAction? flaggedForAction;

  /// <summary>
  /// The FromAddresses predicate.
  /// </summary>
  /* private */
  final EmailAddressCollection fromAddresses = EmailAddressCollection(
    XmlElementNames.Address,
  );

  /// <summary>
  /// The FromConnectedAccounts predicate.
  /// </summary>
  /* private */
  final StringList fromConnectedAccounts = StringList();

  /// <summary>
  /// The HasAttachments predicate.
  /// </summary>
  /* private */
  bool hasAttachments = false;

  /// <summary>
  /// The Importance predicate.
  /// </summary>
  /* private */
  enumerations.Importance? importance;

  /// <summary>
  /// The IsApprovalRequest predicate.
  /// </summary>
  /* private */
  bool isApprovalRequest = false;

  /// <summary>
  /// The IsAutomaticForward predicate.
  /// </summary>
  /* private */
  bool isAutomaticForward = false;

  /// <summary>
  /// The IsAutomaticReply predicate.
  /// </summary>
  /* private */
  bool isAutomaticReply = false;

  /// <summary>
  /// The IsEncrypted predicate.
  /// </summary>
  /* private */
  bool isEncrypted = false;

  /// <summary>
  /// The IsMeetingRequest predicate.
  /// </summary>
  /* private */
  bool isMeetingRequest = false;

  /// <summary>
  /// The IsMeetingResponse predicate.
  /// </summary>
  /* private */
  bool isMeetingResponse = false;

  /// <summary>
  /// The IsNDR predicate.
  /// </summary>
  /* private */
  bool isNonDeliveryReport = false;

  /// <summary>
  /// The IsPermissionControlled predicate.
  /// </summary>
  /* private */
  bool isPermissionControlled = false;

  /// <summary>
  /// The IsSigned predicate.
  /// </summary>
  /* private */
  bool isSigned = false;

  /// <summary>
  /// The IsVoicemail predicate.
  /// </summary>
  /* private */
  bool isVoicemail = false;

  /// <summary>
  /// The IsReadReceipt  predicate.
  /// </summary>
  /* private */
  bool isReadReceipt = false;

  /// <summary>
  /// ItemClasses predicate.
  /// </summary>
  /* private */
  final StringList itemClasses = StringList();

  /// <summary>
  /// The MessageClassifications predicate.
  /// </summary>
  /* private */
  final StringList messageClassifications = StringList();

  /// <summary>
  /// The NotSentToMe predicate.
  /// </summary>
  /* private */
  bool notSentToMe = false;

  /// <summary>
  /// SentCcMe predicate.
  /// </summary>
  /* private */
  bool sentCcMe = false;

  /// <summary>
  /// The SentOnlyToMe predicate.
  /// </summary>
  /* private */
  bool sentOnlyToMe = false;

  /// <summary>
  /// The SentToAddresses predicate.
  /// </summary>
  /* private */
  final EmailAddressCollection sentToAddresses = EmailAddressCollection(
    XmlElementNames.Address,
  );

  /// <summary>
  /// The SentToMe predicate.
  /// </summary>
  /* private */
  bool sentToMe = false;

  /// <summary>
  /// The SentToOrCcMe predicate.
  /// </summary>
  /* private */
  bool sentToOrCcMe = false;

  /// <summary>
  /// The Sensitivity predicate.
  /// </summary>
  /* private */
  enumerations.Sensitivity? sensitivity;

  /// <summary>
  /// The Sensitivity predicate.
  /// </summary>
  /* private */
  final RulePredicateDateRange withinDateRange = RulePredicateDateRange();

  /// <summary>
  /// The Sensitivity predicate.
  /// </summary>
  /* private */
  final RulePredicateSizeRange withinSizeRange = RulePredicateSizeRange();

  /// <summary>
  /// Initializes a new instance of the <see cref="RulePredicates"/> class.
  /// </summary>
  RulePredicates() : super();

  /// <summary>
  /// Gets the categories that an incoming message should be stamped with
  /// for the condition or exception to apply. To disable this predicate,
  /// empty the list.
  /// </summary>
  StringList get Categories => categories;

  /// <summary>
  /// Gets the strings that should appear in the body of incoming messages
  /// for the condition or exception to apply.
  /// To disable this predicate, empty the list.
  /// </summary>
  StringList get ContainsBodyStrings => containsBodyStrings;

  /// <summary>
  /// Gets the strings that should appear in the headers of incoming messages
  /// for the condition or exception to apply. To disable this predicate, empty
  /// the list.
  /// </summary>
  StringList get ContainsHeaderStrings => containsHeaderStrings;

  /// <summary>
  /// Gets the strings that should appear in either the To or Cc fields of
  /// incoming messages for the condition or exception to apply. To disable this
  /// predicate, empty the list.
  /// </summary>
  StringList get ContainsRecipientStrings => containsRecipientStrings;

  /// <summary>
  /// Gets the strings that should appear in the From field of incoming messages
  /// for the condition or exception to apply. To disable this predicate, empty
  /// the list.
  /// </summary>
  StringList get ContainsSenderStrings => containsSenderStrings;

  /// <summary>
  /// Gets the strings that should appear in either the body or the subject
  /// of incoming messages for the condition or exception to apply.
  /// To disable this predicate, empty the list.
  /// </summary>
  StringList get ContainsSubjectOrBodyStrings => containsSubjectOrBodyStrings;

  /// <summary>
  /// Gets the strings that should appear in the subject of incoming messages
  /// for the condition or exception to apply. To disable this predicate,
  /// empty the list.
  /// </summary>
  StringList get ContainsSubjectStrings => containsSubjectStrings;

  /// <summary>
  /// Gets or sets the flag for action value that should appear on incoming
  /// messages for the condition or execption to apply. To disable this
  /// predicate, set it to null.
  /// </summary>
  enumerations.FlaggedForAction? get FlaggedForAction => flaggedForAction;

  set FlaggedForAction(enumerations.FlaggedForAction? value) {
    if (CanSetFieldValue(flaggedForAction, value)) {
      flaggedForAction = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets the e-mail addresses of the senders of incoming messages for the
  /// condition or exception to apply. To disable this predicate, empty the
  /// list.
  /// </summary>
  EmailAddressCollection get FromAddresses => fromAddresses;

  /// <summary>
  /// Gets or sets a value indicating whether incoming messages must have
  /// attachments for the condition or exception to apply.
  /// </summary>
  bool get HasAttachments => hasAttachments;

  set HasAttachments(bool value) {
    if (CanSetFieldValue(hasAttachments, value)) {
      hasAttachments = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets the importance that should be stamped on incoming messages
  /// for the condition or exception to apply. To disable this predicate, set
  /// it to null.
  /// </summary>
  enumerations.Importance? get Importance => importance;

  set Importance(enumerations.Importance? value) {
    if (CanSetFieldValue(importance, value)) {
      importance = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets a value indicating whether incoming messages must be
  /// approval requests for the condition or exception to apply.
  /// </summary>
  bool get IsApprovalRequest => isApprovalRequest;

  set IsApprovalRequest(bool value) {
    if (CanSetFieldValue(isApprovalRequest, value)) {
      isApprovalRequest = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets a value indicating whether incoming messages must be
  /// automatic forwards for the condition or exception to apply.
  /// </summary>
  bool get IsAutomaticForward => isAutomaticForward;

  set IsAutomaticForward(bool value) {
    if (CanSetFieldValue(isAutomaticForward, value)) {
      isAutomaticForward = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets a value indicating whether incoming messages must be
  /// automatic replies for the condition or exception to apply.
  /// </summary>
  bool get IsAutomaticReply => isAutomaticReply;

  set IsAutomaticReply(bool value) {
    if (CanSetFieldValue(isAutomaticReply, value)) {
      isAutomaticReply = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets a value indicating whether incoming messages must be
  /// S/MIME encrypted for the condition or exception to apply.
  /// </summary>
  bool get IsEncrypted => isEncrypted;

  set IsEncrypted(bool value) {
    if (CanSetFieldValue(isEncrypted, value)) {
      isEncrypted = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets a value indicating whether incoming messages must be
  /// meeting requests for the condition or exception to apply.
  /// </summary>
  bool get IsMeetingRequest => isMeetingRequest;

  set IsMeetingRequest(bool value) {
    if (CanSetFieldValue(isMeetingRequest, value)) {
      isMeetingRequest = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets a value indicating whether incoming messages must be
  /// meeting responses for the condition or exception to apply.
  /// </summary>
  bool get IsMeetingResponse => isMeetingResponse;

  set IsMeetingResponse(bool value) {
    if (CanSetFieldValue(isMeetingResponse, value)) {
      isMeetingResponse = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets a value indicating whether incoming messages must be
  /// non-delivery reports (NDR) for the condition or exception to apply.
  /// </summary>
  bool get IsNonDeliveryReport => isNonDeliveryReport;

  set IsNonDeliveryReport(bool value) {
    if (CanSetFieldValue(isNonDeliveryReport, value)) {
      isNonDeliveryReport = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets a value indicating whether incoming messages must be
  /// permission controlled (RMS protected) for the condition or exception
  /// to apply.
  /// </summary>
  bool get IsPermissionControlled => isPermissionControlled;

  set IsPermissionControlled(bool value) {
    if (CanSetFieldValue(isPermissionControlled, value)) {
      isPermissionControlled = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets a value indicating whether incoming messages must be
  /// S/MIME signed for the condition or exception to apply.
  /// </summary>
  bool get IsSigned => isSigned;

  set IsSigned(bool value) {
    if (CanSetFieldValue(isSigned, value)) {
      isSigned = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets a value indicating whether incoming messages must be
  /// voice mails for the condition or exception to apply.
  /// </summary>
  bool get IsVoicemail => isVoicemail;

  set IsVoicemail(bool value) {
    if (CanSetFieldValue(isVoicemail, value)) {
      isVoicemail = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets a value indicating whether incoming messages must be
  /// read receipts for the condition or exception to apply.
  /// </summary>
  bool get IsReadReceipt => isReadReceipt;

  set IsReadReceipt(bool value) {
    if (CanSetFieldValue(isReadReceipt, value)) {
      isReadReceipt = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets the e-mail account names from which incoming messages must have
  /// been aggregated for the condition or exception to apply. To disable
  /// this predicate, empty the list.
  /// </summary>
  StringList get FromConnectedAccounts => fromConnectedAccounts;

  /// <summary>
  /// Gets the item classes that must be stamped on incoming messages for
  /// the condition or exception to apply. To disable this predicate,
  /// empty the list.
  /// </summary>
  StringList get ItemClasses => itemClasses;

  /// <summary>
  /// Gets the message classifications that must be stamped on incoming messages
  /// for the condition or exception to apply. To disable this predicate,
  /// empty the list.
  /// </summary>
  StringList get MessageClassifications => messageClassifications;

  /// <summary>
  /// Gets or sets a value indicating whether the owner of the mailbox must
  /// NOT be a To recipient of the incoming messages for the condition or
  /// exception to apply.
  /// </summary>
  bool get NotSentToMe => notSentToMe;

  set NotSentToMe(bool value) {
    if (CanSetFieldValue(notSentToMe, value)) {
      notSentToMe = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets a value indicating whether the owner of the mailbox must be
  /// a Cc recipient of incoming messages for the condition or exception to apply.
  /// </summary>
  bool get SentCcMe => sentCcMe;

  set SentCcMe(bool value) {
    if (CanSetFieldValue(sentCcMe, value)) {
      sentCcMe = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets a value indicating whether the owner of the mailbox must be
  /// the only To recipient of incoming messages for the condition or exception
  /// to apply.
  /// </summary>
  bool get SentOnlyToMe => sentOnlyToMe;

  set SentOnlyToMe(bool value) {
    if (CanSetFieldValue(sentOnlyToMe, value)) {
      sentOnlyToMe = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets the e-mail addresses incoming messages must have been sent to for
  /// the condition or exception to apply. To disable this predicate, empty
  /// the list.
  /// </summary>
  EmailAddressCollection get SentToAddresses => sentToAddresses;

  /// <summary>
  /// Gets or sets a value indicating whether the owner of the mailbox must be
  /// a To recipient of incoming messages for the condition or exception to apply.
  /// </summary>
  bool get SentToMe => sentToMe;

  set SentToMe(bool value) {
    if (CanSetFieldValue(sentToMe, value)) {
      sentToMe = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets a value indicating whether the owner of the mailbox must be
  /// either a To or Cc recipient of incoming messages for the condition or
  /// exception to apply.
  /// </summary>
  bool get SentToOrCcMe => sentToOrCcMe;

  set SentToOrCcMe(bool value) {
    if (CanSetFieldValue(sentToOrCcMe, value)) {
      sentToOrCcMe = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets the sensitivity that must be stamped on incoming messages
  /// for the condition or exception to apply. To disable this predicate, set it
  /// to null.
  /// </summary>
  enumerations.Sensitivity? get Sensitivity => sensitivity;

  set Sensitivity(enumerations.Sensitivity? value) {
    if (CanSetFieldValue(sensitivity, value)) {
      sensitivity = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets the date range within which incoming messages must have been received
  /// for the condition or exception to apply. To disable this predicate, set both
  /// its Start and End properties to null.
  /// </summary>
  RulePredicateDateRange get WithinDateRange => withinDateRange;

  /// <summary>
  /// Gets the minimum and maximum sizes incoming messages must have for the
  /// condition or exception to apply. To disable this predicate, set both its
  /// MinimumSize and MaximumSize properties to null.
  /// </summary>
  RulePredicateSizeRange get WithinSizeRange => withinSizeRange;

  /// <summary>
  /// Tries to read element from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <returns>True if element was read.</returns>
  @override
  Future<bool> TryReadElementFromXml(EwsServiceXmlReader reader) async {
    switch (reader.LocalName) {
      case XmlElementNames.Categories:
        await categories.LoadFromXml(reader, reader.LocalName);
        return true;
      case XmlElementNames.ContainsBodyStrings:
        await containsBodyStrings.LoadFromXml(reader, reader.LocalName);
        return true;
      case XmlElementNames.ContainsHeaderStrings:
        await containsHeaderStrings.LoadFromXml(reader, reader.LocalName);
        return true;
      case XmlElementNames.ContainsRecipientStrings:
        await containsRecipientStrings.LoadFromXml(reader, reader.LocalName);
        return true;
      case XmlElementNames.ContainsSenderStrings:
        await containsSenderStrings.LoadFromXml(reader, reader.LocalName);
        return true;
      case XmlElementNames.ContainsSubjectOrBodyStrings:
        await containsSubjectOrBodyStrings.LoadFromXml(
          reader,
          reader.LocalName,
        );
        return true;
      case XmlElementNames.ContainsSubjectStrings:
        await containsSubjectStrings.LoadFromXml(reader, reader.LocalName);
        return true;
      case XmlElementNames.FlaggedForAction:
        flaggedForAction =
            await reader.ReadElementValue<enumerations.FlaggedForAction>();
        return true;
      case XmlElementNames.FromAddresses:
        await fromAddresses.LoadFromXml(reader, reader.LocalName);
        return true;
      case XmlElementNames.FromConnectedAccounts:
        await fromConnectedAccounts.LoadFromXml(reader, reader.LocalName);
        return true;
      case XmlElementNames.HasAttachments:
        hasAttachments = await reader.ReadElementValue<bool>() ?? false;
        return true;
      case XmlElementNames.Importance:
        importance = await reader.ReadElementValue<enumerations.Importance>();
        return true;
      case XmlElementNames.IsApprovalRequest:
        isApprovalRequest = await reader.ReadElementValue<bool>() ?? false;
        return true;
      case XmlElementNames.IsAutomaticForward:
        isAutomaticForward = await reader.ReadElementValue<bool>() ?? false;
        return true;
      case XmlElementNames.IsAutomaticReply:
        isAutomaticReply = await reader.ReadElementValue<bool>() ?? false;
        return true;
      case XmlElementNames.IsEncrypted:
        isEncrypted = await reader.ReadElementValue<bool>() ?? false;
        return true;
      case XmlElementNames.IsMeetingRequest:
        isMeetingRequest = await reader.ReadElementValue<bool>() ?? false;
        return true;
      case XmlElementNames.IsMeetingResponse:
        isMeetingResponse = await reader.ReadElementValue<bool>() ?? false;
        return true;
      case XmlElementNames.IsNDR:
        isNonDeliveryReport = await reader.ReadElementValue<bool>() ?? false;
        return true;
      case XmlElementNames.IsPermissionControlled:
        isPermissionControlled = await reader.ReadElementValue<bool>() ?? false;
        return true;
      case XmlElementNames.IsSigned:
        isSigned = await reader.ReadElementValue<bool>() ?? false;
        return true;
      case XmlElementNames.IsVoicemail:
        isVoicemail = await reader.ReadElementValue<bool>() ?? false;
        return true;
      case XmlElementNames.IsReadReceipt:
        isReadReceipt = await reader.ReadElementValue<bool>() ?? false;
        return true;
      case XmlElementNames.ItemClasses:
        await itemClasses.LoadFromXml(reader, reader.LocalName);
        return true;
      case XmlElementNames.MessageClassifications:
        await messageClassifications.LoadFromXml(reader, reader.LocalName);
        return true;
      case XmlElementNames.NotSentToMe:
        notSentToMe = await reader.ReadElementValue<bool>() ?? false;
        return true;
      case XmlElementNames.SentCcMe:
        sentCcMe = await reader.ReadElementValue<bool>() ?? false;
        return true;
      case XmlElementNames.SentOnlyToMe:
        sentOnlyToMe = await reader.ReadElementValue<bool>() ?? false;
        return true;
      case XmlElementNames.SentToAddresses:
        await sentToAddresses.LoadFromXml(reader, reader.LocalName);
        return true;
      case XmlElementNames.SentToMe:
        sentToMe = await reader.ReadElementValue<bool>() ?? false;
        return true;
      case XmlElementNames.SentToOrCcMe:
        sentToOrCcMe = await reader.ReadElementValue<bool>() ?? false;
        return true;
      case XmlElementNames.Sensitivity:
        sensitivity = await reader.ReadElementValue<enumerations.Sensitivity>();
        return true;
      case XmlElementNames.WithinDateRange:
        await withinDateRange.LoadFromXml(reader, reader.LocalName);
        return true;
      case XmlElementNames.WithinSizeRange:
        await withinSizeRange.LoadFromXml(reader, reader.LocalName);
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
    if (Categories.Count > 0) {
      Categories.WriteToXml(writer, XmlElementNames.Categories);
    }

    if (ContainsBodyStrings.Count > 0) {
      ContainsBodyStrings.WriteToXml(
        writer,
        XmlElementNames.ContainsBodyStrings,
      );
    }

    if (ContainsHeaderStrings.Count > 0) {
      ContainsHeaderStrings.WriteToXml(
        writer,
        XmlElementNames.ContainsHeaderStrings,
      );
    }

    if (ContainsRecipientStrings.Count > 0) {
      ContainsRecipientStrings.WriteToXml(
        writer,
        XmlElementNames.ContainsRecipientStrings,
      );
    }

    if (ContainsSenderStrings.Count > 0) {
      ContainsSenderStrings.WriteToXml(
        writer,
        XmlElementNames.ContainsSenderStrings,
      );
    }

    if (ContainsSubjectOrBodyStrings.Count > 0) {
      ContainsSubjectOrBodyStrings.WriteToXml(
        writer,
        XmlElementNames.ContainsSubjectOrBodyStrings,
      );
    }

    if (ContainsSubjectStrings.Count > 0) {
      ContainsSubjectStrings.WriteToXml(
        writer,
        XmlElementNames.ContainsSubjectStrings,
      );
    }

    if (FlaggedForAction != null) {
      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.FlaggedForAction,
        FlaggedForAction,
      );
    }

    if (FromAddresses.Count > 0) {
      FromAddresses.WriteToXml(writer, XmlElementNames.FromAddresses);
    }

    if (FromConnectedAccounts.Count > 0) {
      FromConnectedAccounts.WriteToXml(
        writer,
        XmlElementNames.FromConnectedAccounts,
      );
    }

    if (HasAttachments != false) {
      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.HasAttachments,
        HasAttachments,
      );
    }

    if (Importance != null) {
      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.Importance,
        Importance,
      );
    }

    if (IsApprovalRequest != false) {
      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.IsApprovalRequest,
        IsApprovalRequest,
      );
    }

    if (IsAutomaticForward != false) {
      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.IsAutomaticForward,
        IsAutomaticForward,
      );
    }

    if (IsAutomaticReply != false) {
      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.IsAutomaticReply,
        IsAutomaticReply,
      );
    }

    if (IsEncrypted != false) {
      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.IsEncrypted,
        IsEncrypted,
      );
    }

    if (IsMeetingRequest != false) {
      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.IsMeetingRequest,
        IsMeetingRequest,
      );
    }

    if (IsMeetingResponse != false) {
      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.IsMeetingResponse,
        IsMeetingResponse,
      );
    }

    if (IsNonDeliveryReport != false) {
      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.IsNDR,
        IsNonDeliveryReport,
      );
    }

    if (IsPermissionControlled != false) {
      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.IsPermissionControlled,
        IsPermissionControlled,
      );
    }

    if (IsReadReceipt != false) {
      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.IsReadReceipt,
        IsReadReceipt,
      );
    }

    if (IsSigned != false) {
      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.IsSigned,
        IsSigned,
      );
    }

    if (IsVoicemail != false) {
      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.IsVoicemail,
        IsVoicemail,
      );
    }

    if (ItemClasses.Count > 0) {
      ItemClasses.WriteToXml(writer, XmlElementNames.ItemClasses);
    }

    if (MessageClassifications.Count > 0) {
      MessageClassifications.WriteToXml(
        writer,
        XmlElementNames.MessageClassifications,
      );
    }

    if (NotSentToMe != false) {
      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.NotSentToMe,
        NotSentToMe,
      );
    }

    if (SentCcMe != false) {
      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.SentCcMe,
        SentCcMe,
      );
    }

    if (SentOnlyToMe != false) {
      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.SentOnlyToMe,
        SentOnlyToMe,
      );
    }

    if (SentToAddresses.Count > 0) {
      SentToAddresses.WriteToXml(writer, XmlElementNames.SentToAddresses);
    }

    if (SentToMe != false) {
      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.SentToMe,
        SentToMe,
      );
    }

    if (SentToOrCcMe != false) {
      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.SentToOrCcMe,
        SentToOrCcMe,
      );
    }

    if (Sensitivity != null) {
      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.Sensitivity,
        Sensitivity,
      );
    }

    if (WithinDateRange.Start != null || WithinDateRange.End != null) {
      WithinDateRange.WriteToXml(writer, XmlElementNames.WithinDateRange);
    }

    if (WithinSizeRange.MaximumSize != null ||
        WithinSizeRange.MinimumSize != null) {
      WithinSizeRange.WriteToXml(writer, XmlElementNames.WithinSizeRange);
    }
  }

  /// <summary>
  /// Validates this instance.
  /// </summary>
  @override
  void InternalValidate() {
    super.InternalValidate();
    EwsUtilities.ValidateParam(fromAddresses, "FromAddresses");
    EwsUtilities.ValidateParam(sentToAddresses, "SentToAddresses");
    EwsUtilities.ValidateParam(withinDateRange, "WithinDateRange");
    EwsUtilities.ValidateParam(withinSizeRange, "WithinSizeRange");
  }
}
