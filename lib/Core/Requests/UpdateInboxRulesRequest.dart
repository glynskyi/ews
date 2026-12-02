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

import 'package:ews/ComplexProperties/RuleOperation.dart';
import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/EwsServiceXmlWriter.dart';
import 'package:ews/Core/EwsUtilities.dart';
import 'package:ews/Core/Requests/SimpleServiceRequestBase.dart';
import 'package:ews/Core/Responses/UpdateInboxRulesResponse.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/ExchangeVersion.dart';
import 'package:ews/Enumerations/ServiceResult.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/Exceptions/ArgumentException.dart';
import 'package:ews/Exceptions/UpdateInboxRulesException.dart';
import 'package:ews/misc/StringUtils.dart';

/// <summary>
/// Represents a UpdateInboxRulesRequest request.
/// </summary>
class UpdateInboxRulesRequest extends SimpleServiceRequestBase {
  /// <summary>
  /// The smtp address of the mailbox from which to get the inbox rules.
  /// </summary>
  /* private */
  String? mailboxSmtpAddress;

  /// <summary>
  /// Remove OutlookRuleBlob or not.
  /// </summary>
  /* private */
  bool removeOutlookRuleBlob = false;

  /// <summary>
  /// InboxRule operation collection.
  /// </summary>
  /* private */
  Iterable<RuleOperation>? inboxRuleOperations;

  /// <summary>
  /// Initializes a new instance of the <see cref="UpdateInboxRulesRequest"/> class.
  /// </summary>
  /// <param name="service">The service.</param>
  UpdateInboxRulesRequest(super.service);

  /// <summary>
  /// Gets the name of the XML element.
  /// </summary>
  /// <returns>XML element name.</returns>
  @override
  String GetXmlElementName() {
    return XmlElementNames.UpdateInboxRules;
  }

  /// <summary>
  /// Writes XML elements.
  /// </summary>
  /// <param name="writer">The writer.</param>
  @override
  void WriteElementsToXml(EwsServiceXmlWriter writer) {
    if (!StringUtils.IsNullOrEmpty(mailboxSmtpAddress)) {
      writer.WriteElementValueWithNamespace(
        XmlNamespace.Messages,
        XmlElementNames.MailboxSmtpAddress,
        mailboxSmtpAddress,
      );
    }

    writer.WriteElementValueWithNamespace(
      XmlNamespace.Messages,
      XmlElementNames.RemoveOutlookRuleBlob,
      RemoveOutlookRuleBlob,
    );
    writer.WriteStartElement(XmlNamespace.Messages, XmlElementNames.Operations);
    for (RuleOperation operation in inboxRuleOperations!) {
      operation.WriteToXml(writer, operation.XmlElementName);
    }
    writer.WriteEndElement();
  }

  /// <summary>
  /// Gets the name of the response XML element.
  /// </summary>
  /// <returns>XML element name.</returns>
  @override
  String GetResponseXmlElementName() {
    return XmlElementNames.UpdateInboxRulesResponse;
  }

  /// <summary>
  /// Parses the response.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <returns>Response object.</returns>
  @override
  Future<Object> ParseResponse(EwsServiceXmlReader reader) async {
    UpdateInboxRulesResponse response = UpdateInboxRulesResponse();
    await response.LoadFromXml(
      reader,
      XmlElementNames.UpdateInboxRulesResponse,
    );
    return response;
  }

  /// <summary>
  /// Gets the request version.
  /// </summary>
  /// <returns>Earliest Exchange version in which this request is supported.</returns>
  @override
  ExchangeVersion GetMinimumRequiredServerVersion() {
    return ExchangeVersion.Exchange2010_SP1;
  }

  /// <summary>
  /// Validate request.
  /// </summary>
  @override
  void Validate() {
    if (inboxRuleOperations == null) {
      throw ArgumentException("RuleOperations cannot be null. (Operations)");
    }

    int operationCount = 0;
    for (RuleOperation operation in inboxRuleOperations!) {
      EwsUtilities.ValidateParam(operation, "RuleOperation");
      operationCount++;
    }

    if (operationCount == 0) {
      throw ArgumentException("RuleOperations cannot be empty. (Operations)");
    }

    Service.Validate();
  }

  /// <summary>
  /// Executes this request.
  /// </summary>
  /// <returns>Service response.</returns>
  Future<UpdateInboxRulesResponse> Execute() async {
    UpdateInboxRulesResponse serviceResponse =
        (await InternalExecute()) as UpdateInboxRulesResponse;
    if (serviceResponse.Result == ServiceResult.Error) {
      throw UpdateInboxRulesException(serviceResponse, inboxRuleOperations!);
    }
    return serviceResponse;
  }

  /// <summary>
  /// Gets or sets the address of the mailbox in which to update the inbox rules.
  /// </summary>
  String? get MailboxSmtpAddress => mailboxSmtpAddress;

  set MailboxSmtpAddress(String? value) => mailboxSmtpAddress = value;

  /// <summary>
  /// Gets or sets a value indicating whether or not to remove OutlookRuleBlob from
  /// the rule collection.
  /// </summary>
  bool get RemoveOutlookRuleBlob => removeOutlookRuleBlob;

  set RemoveOutlookRuleBlob(bool value) => removeOutlookRuleBlob = value;

  /// <summary>
  /// Gets or sets the RuleOperation collection.
  /// </summary>
  Iterable<RuleOperation>? get InboxRuleOperations => inboxRuleOperations;

  set InboxRuleOperations(Iterable<RuleOperation>? value) =>
      inboxRuleOperations = value;
}
