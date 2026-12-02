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

import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/EwsServiceXmlWriter.dart';
import 'package:ews/Core/Requests/SimpleServiceRequestBase.dart';
import 'package:ews/Core/Responses/FindConversationResponse.dart';
import 'package:ews/Core/XmlAttributeNames.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/ExchangeVersion.dart';
import 'package:ews/Enumerations/MailboxSearchLocation.dart';
import 'package:ews/Enumerations/ServiceObjectType.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/Exceptions/ServiceVersionException.dart';
import 'package:ews/Search/SeekToConditionItemView.dart';
import 'package:ews/Search/ViewBase.dart';
import 'package:ews/misc/FolderIdWrapper.dart';
import 'package:ews/misc/StringUtils.dart';

/// <summary>
/// Represents a request to a Find Conversation operation
/// </summary>
class FindConversationRequest extends SimpleServiceRequestBase {
  ViewBase? _view;
  FolderIdWrapper? _folderId;
  String? _queryString;
  bool _returnHighlightTerms = false;
  MailboxSearchLocation? _mailboxScope;

  /// <summary>
  /// </summary>
  /// <param name="service"></param>
  FindConversationRequest(super.service);

  /// <summary>
  /// Gets or sets the view controlling the number of conversations returned.
  /// </summary>
  ViewBase? get View => _view;

  set View(ViewBase? value) {
    _view = value;
    if (_view is SeekToConditionItemView) {
      (_view as SeekToConditionItemView).SetServiceObjectType(
        ServiceObjectType.Conversation,
      );
    }
  }

  /// <summary>
  /// Gets or sets folder id
  /// </summary>
  FolderIdWrapper? get FolderId => _folderId;

  set FolderId(FolderIdWrapper? value) => _folderId = value;

  /// <summary>
  /// Gets or sets the query String for search value.
  /// </summary>
  String? get QueryString => _queryString;

  set QueryString(String? value) => _queryString = value;

  /// <summary>
  /// Gets or sets the query String highlight terms.
  /// </summary>
  bool get ReturnHighlightTerms => _returnHighlightTerms;

  set ReturnHighlightTerms(bool value) => _returnHighlightTerms = value;

  /// <summary>
  /// Gets or sets the mailbox search location to include in the search.
  /// </summary>
  MailboxSearchLocation? get MailboxScope => _mailboxScope;

  set MailboxScope(MailboxSearchLocation? value) => _mailboxScope = value;

  /// <summary>
  /// Validate request.
  /// </summary>
  @override
  void Validate() {
    super.Validate();
    _view!.InternalValidate(this);

    // query String parameter is only valid for Exchange2013 or higher
    //
    if (!StringUtils.IsNullOrEmpty(_queryString) &&
        Service.RequestedServerVersion.index <
            ExchangeVersion.Exchange2013.index) {
      throw ServiceVersionException("""string.Format(
                        Strings.ParameterIncompatibleWithRequestVersion,
                        "queryString",
                        ExchangeVersion.Exchange2013)""");
    }

    // ReturnHighlightTerms parameter is only valid for Exchange2013 or higher
    //
    if (ReturnHighlightTerms &&
        Service.RequestedServerVersion.index <
            ExchangeVersion.Exchange2013.index) {
      throw ServiceVersionException("""string.Format(
                        Strings.ParameterIncompatibleWithRequestVersion,
                        "returnHighlightTerms",
                        ExchangeVersion.Exchange2013)""");
    }

    // SeekToConditionItemView is only valid for Exchange2013 or higher
    //
    if ((View is SeekToConditionItemView) &&
        Service.RequestedServerVersion.index <
            ExchangeVersion.Exchange2013.index) {
      throw ServiceVersionException("""string.Format(
                        Strings.ParameterIncompatibleWithRequestVersion,
                        "SeekToConditionItemView",
                        ExchangeVersion.Exchange2013)""");
    }

    // MailboxScope is only valid for Exchange2013 or higher
    //
    if (MailboxScope != null &&
        Service.RequestedServerVersion.index <
            ExchangeVersion.Exchange2013.index) {
      throw ServiceVersionException("""string.Format(
                        Strings.ParameterIncompatibleWithRequestVersion,
                        "MailboxScope",
                        ExchangeVersion.Exchange2013)""");
    }
  }

  /// <summary>
  /// Writes XML attributes.
  /// </summary>
  /// <param name="writer">The writer.</param>
  @override
  void WriteAttributesToXml(EwsServiceXmlWriter writer) {
    View!.WriteAttributesToXml(writer);
  }

  /// <summary>
  /// Writes XML elements.
  /// </summary>
  /// <param name="writer">The writer.</param>
  @override
  void WriteElementsToXml(EwsServiceXmlWriter writer) {
    // Emit the view element
    //
    View!.WriteToXml(writer, null);

    // Emit the Sort Order
    //
    View!.WriteOrderByToXml(writer);

    // Emit the Parent Folder Id
    //
    writer.WriteStartElement(
      XmlNamespace.Messages,
      XmlElementNames.ParentFolderId,
    );
    FolderId!.WriteToXml(writer);
    writer.WriteEndElement();

    // Emit the MailboxScope flag
    //
    if (MailboxScope != null) {
      writer.WriteElementValueWithNamespace(
        XmlNamespace.Messages,
        XmlElementNames.MailboxScope,
        MailboxScope,
      );
    }

    if (!StringUtils.IsNullOrEmpty(_queryString)) {
      // Emit the QueryString
      //
      writer.WriteStartElement(
        XmlNamespace.Messages,
        XmlElementNames.QueryString,
      );

      if (ReturnHighlightTerms) {
        writer.WriteAttributeString(
          XmlAttributeNames.ReturnHighlightTerms,
          ReturnHighlightTerms.toString().toLowerCase(),
        );
      }

      writer.WriteValue(_queryString, XmlElementNames.QueryString);
      writer.WriteEndElement();
    }

    if (Service.RequestedServerVersion.index >=
        ExchangeVersion.Exchange2013.index) {
      if (View!.PropertySet != null) {
        View!.PropertySet!.WriteToXml(writer, ServiceObjectType.Conversation);
      }
    }
  }

  /// <summary>
  /// Parses the response.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <returns>Response object.</returns>
  @override
  Future<Object> ParseResponse(EwsServiceXmlReader reader) async {
    FindConversationResponse response = FindConversationResponse();
    await response.LoadFromXml(
      reader,
      XmlElementNames.FindConversationResponse,
    );
    return response;
  }

  /// <summary>
  /// Gets the name of the XML element.
  /// </summary>
  /// <returns>XML element name.</returns>
  @override
  String GetXmlElementName() {
    return XmlElementNames.FindConversation;
  }

  /// <summary>
  /// Gets the name of the response XML element.
  /// </summary>
  /// <returns>XML element name.</returns>
  @override
  String GetResponseXmlElementName() {
    return XmlElementNames.FindConversationResponse;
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
  /// Executes this request.
  /// </summary>
  /// <returns>Service response.</returns>
  Future<FindConversationResponse> Execute() async {
    FindConversationResponse serviceResponse =
        (await InternalExecute()) as FindConversationResponse;
    serviceResponse.ThrowIfNecessary();
    return serviceResponse;
  }
}
