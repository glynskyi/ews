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

import 'package:ews/Autodiscover/Responses/GetUserSettingsResponse.dart';
import 'package:ews/Autodiscover/WebClientUrl.dart';
import 'package:ews/Autodiscover/WebClientUrlCollection.dart';
import 'package:ews/Core/EwsXmlReader.dart';
import 'package:ews/Core/LazyMember.dart';
import 'package:ews/Core/XmlAttributeNames.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/OutlookProtocolType.dart';
import 'package:ews/Enumerations/UserSettingName.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/Xml/XmlNodeType.dart';
import 'package:ews/misc/MapiTypeConverterMapEntry.dart';
import 'package:ews/misc/StringUtils.dart';

/// <summary>
/// Represents a supported Outlook protocol in an Outlook configurations settings account.
/// </summary>
class OutlookProtocol {
  static const String _EXCH = "EXCH";
  static const String _EXPR = "EXPR";
  static const String _WEB = "WEB";

  /// <summary>
  /// Converters to translate common Outlook protocol settings.
  /// Each entry maps to a lambda expression used to get the matching property from the OutlookProtocol instance.
  /// </summary>
  /* private */
  static LazyMember<Map<UserSettingName, Func<OutlookProtocol, Object?>>>
  commonProtocolSettings =
      LazyMember<Map<UserSettingName, Func<OutlookProtocol, Object?>>>(() {
        final Map<UserSettingName, Object? Function(OutlookProtocol)> results =
            <UserSettingName, Func<OutlookProtocol, Object>>{};
        results[UserSettingName.EcpDeliveryReportUrlFragment] = (p) =>
            p.ecpUrlMt;
        results[UserSettingName.EcpEmailSubscriptionsUrlFragment] = (p) =>
            p.ecpUrlAggr;
        results[UserSettingName.EcpPublishingUrlFragment] = (p) =>
            p.ecpUrlPublish;
        results[UserSettingName.EcpPhotoUrlFragment] = (p) => p.ecpUrlPhoto;
        results[UserSettingName.EcpRetentionPolicyTagsUrlFragment] = (p) =>
            p.ecpUrlRet;
        results[UserSettingName.EcpTextMessagingUrlFragment] = (p) =>
            p.ecpUrlSms;
        results[UserSettingName.EcpVoicemailUrlFragment] = (p) => p.ecpUrlUm;
        results[UserSettingName.EcpConnectUrlFragment] = (p) => p.ecpUrlConnect;
        results[UserSettingName.EcpTeamMailboxUrlFragment] = (p) => p.ecpUrlTm;
        results[UserSettingName.EcpTeamMailboxCreatingUrlFragment] = (p) =>
            p.ecpUrlTmCreating;
        results[UserSettingName.EcpTeamMailboxEditingUrlFragment] = (p) =>
            p.ecpUrlTmEditing;
        results[UserSettingName.EcpExtensionInstallationUrlFragment] = (p) =>
            p.ecpUrlExtInstall;
        results[UserSettingName.SiteMailboxCreationURL] = (p) =>
            p.siteMailboxCreationURL;
        return results;
      });

  /// <summary>
  /// Converters to translate (EXCH) Outlook protocol settings.
  /// Each entry maps to a lambda expression used to get the matching property from the OutlookProtocol instance.
  /// </summary>
  /* private */
  static LazyMember<Map<UserSettingName, Func<OutlookProtocol, Object?>>>
  internalProtocolSettings =
      LazyMember<Map<UserSettingName, Func<OutlookProtocol, Object?>>>(() {
        Map<UserSettingName, Object? Function(OutlookProtocol)> results =
            <UserSettingName, Func<OutlookProtocol, Object>>{};
        results[UserSettingName.ActiveDirectoryServer] = (p) =>
            p.activeDirectoryServer;
        results[UserSettingName.CrossOrganizationSharingEnabled] = (p) =>
            p.sharingEnabled.toString();
        results[UserSettingName.InternalEcpUrl] = (p) => p.ecpUrl;
        results[UserSettingName.InternalEcpDeliveryReportUrl] = (p) =>
            p.ConvertEcpFragmentToUrl(p.ecpUrlMt);
        results[UserSettingName.InternalEcpEmailSubscriptionsUrl] = (p) =>
            p.ConvertEcpFragmentToUrl(p.ecpUrlAggr);
        results[UserSettingName.InternalEcpPublishingUrl] = (p) =>
            p.ConvertEcpFragmentToUrl(p.ecpUrlPublish);
        results[UserSettingName.InternalEcpPhotoUrl] = (p) =>
            p.ConvertEcpFragmentToUrl(p.ecpUrlPhoto);
        results[UserSettingName.InternalEcpRetentionPolicyTagsUrl] = (p) =>
            p.ConvertEcpFragmentToUrl(p.ecpUrlRet);
        results[UserSettingName.InternalEcpTextMessagingUrl] = (p) =>
            p.ConvertEcpFragmentToUrl(p.ecpUrlSms);
        results[UserSettingName.InternalEcpVoicemailUrl] = (p) =>
            p.ConvertEcpFragmentToUrl(p.ecpUrlUm);
        results[UserSettingName.InternalEcpConnectUrl] = (p) =>
            p.ConvertEcpFragmentToUrl(p.ecpUrlConnect);
        results[UserSettingName.InternalEcpTeamMailboxUrl] = (p) =>
            p.ConvertEcpFragmentToUrl(p.ecpUrlTm);
        results[UserSettingName.InternalEcpTeamMailboxCreatingUrl] = (p) =>
            p.ConvertEcpFragmentToUrl(p.ecpUrlTmCreating);
        results[UserSettingName.InternalEcpTeamMailboxEditingUrl] = (p) =>
            p.ConvertEcpFragmentToUrl(p.ecpUrlTmEditing);
        results[UserSettingName.InternalEcpTeamMailboxHidingUrl] = (p) =>
            p.ConvertEcpFragmentToUrl(p.ecpUrlTmHiding);
        results[UserSettingName.InternalEcpExtensionInstallationUrl] = (p) =>
            p.ConvertEcpFragmentToUrl(p.ecpUrlExtInstall);
        results[UserSettingName.InternalEwsUrl] = (p) =>
            p.exchangeWebServicesUrl ?? p.availabilityServiceUrl;
        results[UserSettingName.InternalEmwsUrl] = (p) =>
            p.exchangeManagementWebServicesUrl;
        results[UserSettingName.InternalMailboxServerDN] = (p) => p.serverDN;
        results[UserSettingName.InternalRpcClientServer] = (p) => p.server;
        results[UserSettingName.InternalOABUrl] = (p) =>
            p.offlineAddressBookUrl;
        results[UserSettingName.InternalUMUrl] = (p) => p.unifiedMessagingUrl;
        results[UserSettingName.MailboxDN] = (p) => p.mailboxDN;
        results[UserSettingName.PublicFolderServer] = (p) =>
            p.publicFolderServer;
        results[UserSettingName.InternalServerExclusiveConnect] = (p) =>
            p.serverExclusiveConnect;
        return results;
      });

  /// <summary>
  /// Converters to translate external (EXPR) Outlook protocol settings.
  /// Each entry maps to a lambda expression used to get the matching property from the OutlookProtocol instance.
  /// </summary>
  /* private */
  static LazyMember<Map<UserSettingName, Func<OutlookProtocol, Object?>>>
  externalProtocolSettings =
      LazyMember<Map<UserSettingName, Func<OutlookProtocol, Object?>>>(() {
        Map<UserSettingName, Object? Function(OutlookProtocol)> results =
            <UserSettingName, Func<OutlookProtocol, Object>>{};
        results[UserSettingName.ExternalEcpDeliveryReportUrl] = (p) =>
            p.ConvertEcpFragmentToUrl(p.ecpUrlRet);
        results[UserSettingName.ExternalEcpEmailSubscriptionsUrl] = (p) =>
            p.ConvertEcpFragmentToUrl(p.ecpUrlAggr);
        results[UserSettingName.ExternalEcpPublishingUrl] = (p) =>
            p.ConvertEcpFragmentToUrl(p.ecpUrlPublish);
        results[UserSettingName.ExternalEcpPhotoUrl] = (p) =>
            p.ConvertEcpFragmentToUrl(p.ecpUrlPhoto);
        results[UserSettingName.ExternalEcpRetentionPolicyTagsUrl] = (p) =>
            p.ConvertEcpFragmentToUrl(p.ecpUrlRet);
        results[UserSettingName.ExternalEcpTextMessagingUrl] = (p) =>
            p.ConvertEcpFragmentToUrl(p.ecpUrlSms);
        results[UserSettingName.ExternalEcpUrl] = (p) => p.ecpUrl;
        results[UserSettingName.ExternalEcpVoicemailUrl] = (p) =>
            p.ConvertEcpFragmentToUrl(p.ecpUrlUm);
        results[UserSettingName.ExternalEcpConnectUrl] = (p) =>
            p.ConvertEcpFragmentToUrl(p.ecpUrlConnect);
        results[UserSettingName.ExternalEcpTeamMailboxUrl] = (p) =>
            p.ConvertEcpFragmentToUrl(p.ecpUrlTm);
        results[UserSettingName.ExternalEcpTeamMailboxCreatingUrl] = (p) =>
            p.ConvertEcpFragmentToUrl(p.ecpUrlTmCreating);
        results[UserSettingName.ExternalEcpTeamMailboxEditingUrl] = (p) =>
            p.ConvertEcpFragmentToUrl(p.ecpUrlTmEditing);
        results[UserSettingName.ExternalEcpTeamMailboxHidingUrl] = (p) =>
            p.ConvertEcpFragmentToUrl(p.ecpUrlTmHiding);
        results[UserSettingName.ExternalEcpExtensionInstallationUrl] = (p) =>
            p.ConvertEcpFragmentToUrl(p.ecpUrlExtInstall);
        results[UserSettingName.ExternalEwsUrl] = (p) =>
            p.exchangeWebServicesUrl ?? p.availabilityServiceUrl;
        results[UserSettingName.ExternalEmwsUrl] = (p) =>
            p.exchangeManagementWebServicesUrl;
        results[UserSettingName.ExternalMailboxServer] = (p) => p.server;
        results[UserSettingName.ExternalMailboxServerAuthenticationMethods] = (
          p,
        ) => p.authPackage;
        results[UserSettingName.ExternalMailboxServerRequiresSSL] = (p) =>
            p.sslEnabled.toString();
        results[UserSettingName.ExternalOABUrl] = (p) =>
            p.offlineAddressBookUrl;
        results[UserSettingName.ExternalUMUrl] = (p) => p.unifiedMessagingUrl;
        results[UserSettingName.ExchangeRpcUrl] = (p) => p.exchangeRpcUrl;
        results[UserSettingName.EwsPartnerUrl] = (p) =>
            p.exchangeWebServicesPartnerUrl;
        results[UserSettingName.ExternalServerExclusiveConnect] = (p) =>
            p.serverExclusiveConnect.toString();
        results[UserSettingName.CertPrincipalName] = (p) => p.certPrincipalName;
        results[UserSettingName.GroupingInformation] = (p) =>
            p.groupingInformation;
        return results;
      });

  /// <summary>
  /// Merged converter dictionary for translating (EXCH) Outlook protocol settings.
  /// Each entry maps to a lambda expression used to get the matching property from the OutlookProtocol instance.
  /// </summary>
  /* private */
  static LazyMember<Map<UserSettingName, Func<OutlookProtocol, Object?>>>
  internalProtocolConverterDictionary =
      LazyMember<Map<UserSettingName, Func<OutlookProtocol, Object?>>>(() {
        Map<UserSettingName, Object? Function(OutlookProtocol)> results =
            <UserSettingName, Func<OutlookProtocol, Object>>{};
        commonProtocolSettings.Member!.forEach(
          (key, value) => results[key] = value,
        );
        internalProtocolSettings.Member!.forEach(
          (key, value) => results[key] = value,
        );
        return results;
      });

  /// <summary>
  /// Merged converter dictionary for translating external (EXPR) Outlook protocol settings.
  /// Each entry maps to a lambda expression used to get the matching property from the OutlookProtocol instance.
  /// </summary>
  /* private */
  static LazyMember<Map<UserSettingName, Func<OutlookProtocol, Object?>>>
  externalProtocolConverterDictionary =
      LazyMember<Map<UserSettingName, Func<OutlookProtocol, Object?>>>(() {
        Map<UserSettingName, Object? Function(OutlookProtocol)> results =
            <UserSettingName, Func<OutlookProtocol, Object>>{};
        commonProtocolSettings.Member!.forEach(
          (key, value) => results[key] = value,
        );
        externalProtocolSettings.Member!.forEach(
          (key, value) => results[key] = value,
        );
        return results;
      });

  /// <summary>
  /// Converters to translate Web (WEB) Outlook protocol settings.
  /// Each entry maps to a lambda expression used to get the matching property from the OutlookProtocol instance.
  /// </summary>
  /* private */
  static LazyMember<Map<UserSettingName, Func<OutlookProtocol, Object?>>>
  webProtocolConverterDictionary =
      LazyMember<Map<UserSettingName, Func<OutlookProtocol, Object?>>>(() {
        Map<UserSettingName, Object? Function(OutlookProtocol)> results =
            <UserSettingName, Func<OutlookProtocol, Object>>{};
        results[UserSettingName.InternalWebClientUrls] = (p) =>
            p.internalOutlookWebAccessUrls;
        results[UserSettingName.ExternalWebClientUrls] = (p) =>
            p.externalOutlookWebAccessUrls;
        return results;
      });

  /// <summary>
  /// The collection of available user settings for all OutlookProtocol types.
  /// </summary>
  /* private */
  static LazyMember<List<UserSettingName>> availableUserSettings =
      LazyMember<List<UserSettingName>>(() {
        var results = <UserSettingName>[];
        results.addAll(commonProtocolSettings.Member!.keys);
        results.addAll(internalProtocolSettings.Member!.keys);
        results.addAll(externalProtocolSettings.Member!.keys);
        results.addAll(webProtocolConverterDictionary.Member!.keys);
        return results;
      });

  /// <summary>
  /// Map Outlook protocol name to type.
  /// </summary>
  /* private */
  static LazyMember<Map<String, OutlookProtocolType>> protocolNameToTypeMap =
      LazyMember<Map<String, OutlookProtocolType>>(() {
        Map<String, OutlookProtocolType> results =
            <String, OutlookProtocolType>{};
        results[OutlookProtocol._EXCH] = OutlookProtocolType.Rpc;
        results[OutlookProtocol._EXPR] = OutlookProtocolType.RpcOverHttp;
        results[OutlookProtocol._WEB] = OutlookProtocolType.Web;
        return results;
      });

  /* private */
  String? activeDirectoryServer;

  /* private */
  String? authPackage;

  /* private */
  String? availabilityServiceUrl;

  /* private */
  String? ecpUrl;

  /* private */
  String? ecpUrlAggr;

  /* private */
  String? ecpUrlMt;

  /* private */
  String? ecpUrlPublish;

  /* private */
  String? ecpUrlPhoto;

  /* private */
  String? ecpUrlConnect;

  /* private */
  String? ecpUrlRet;

  /* private */
  String? ecpUrlSms;

  /* private */
  String? ecpUrlUm;

  /* private */
  String? ecpUrlTm;

  /* private */
  String? ecpUrlTmCreating;

  /* private */
  String? ecpUrlTmEditing;

  /* private */
  String? ecpUrlTmHiding;

  /* private */
  String? siteMailboxCreationURL;

  /* private */
  String? ecpUrlExtInstall;

  /* private */
  String? exchangeWebServicesUrl;

  /* private */
  String? exchangeManagementWebServicesUrl;

  /* private */
  String? mailboxDN;

  /* private */
  String? offlineAddressBookUrl;

  /* private */
  String? exchangeRpcUrl;

  /* private */
  String? exchangeWebServicesPartnerUrl;

  /* private */
  String? publicFolderServer;

  /* private */
  String? server;

  /* private */
  String? serverDN;

  /* private */
  String? unifiedMessagingUrl;

  /* private */
  bool? sharingEnabled;

  /* private */
  bool? sslEnabled;

  /* private */
  bool? serverExclusiveConnect;

  /* private */
  String? certPrincipalName;

  /* private */
  String? groupingInformation;

  /* private */
  WebClientUrlCollection? externalOutlookWebAccessUrls;

  /* private */
  WebClientUrlCollection? internalOutlookWebAccessUrls;

  /// <summary>
  /// Initializes a new instance of the <see cref="OutlookProtocol"/> class.
  /// </summary>
  OutlookProtocol() {
    internalOutlookWebAccessUrls = WebClientUrlCollection();
    externalOutlookWebAccessUrls = WebClientUrlCollection();
  }

  /// <summary>
  /// Loads from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  Future<void> LoadFromXml(EwsXmlReader reader) async {
    do {
      await reader.Read();

      if (reader.NodeType == XmlNodeType.Element) {
        switch (reader.LocalName) {
          case XmlElementNames.Type:
            ProtocolType = OutlookProtocol.ProtocolNameToType(
              await reader.ReadElementValue<String>(),
            );
            break;
          case XmlElementNames.AuthPackage:
            authPackage = await reader.ReadElementValue<String>();
            break;
          case XmlElementNames.Server:
            server = await reader.ReadElementValue<String>();
            break;
          case XmlElementNames.ServerDN:
            serverDN = await reader.ReadElementValue<String>();
            break;
          case XmlElementNames.ServerVersion:
            // just read it out
            await reader.ReadElementValue<String>();
            break;
          case XmlElementNames.AD:
            activeDirectoryServer = await reader.ReadElementValue<String>();
            break;
          case XmlElementNames.MdbDN:
            mailboxDN = await reader.ReadElementValue<String>();
            break;
          case XmlElementNames.EWSUrl:
            exchangeWebServicesUrl = await reader.ReadElementValue<String>();
            break;
          case XmlElementNames.EmwsUrl:
            exchangeManagementWebServicesUrl =
                await reader.ReadElementValue<String>();
            break;
          case XmlElementNames.ASUrl:
            availabilityServiceUrl = await reader.ReadElementValue<String>();
            break;
          case XmlElementNames.OOFUrl:
            // just read it out
            await reader.ReadElementValue<String>();
            break;
          case XmlElementNames.UMUrl:
            unifiedMessagingUrl = await reader.ReadElementValue<String>();
            break;
          case XmlElementNames.OABUrl:
            offlineAddressBookUrl = await reader.ReadElementValue<String>();
            break;
          case XmlElementNames.PublicFolderServer:
            publicFolderServer = await reader.ReadElementValue<String>();
            break;
          case XmlElementNames.Internal:
            await OutlookProtocol.LoadWebClientUrlsFromXml(
              reader,
              internalOutlookWebAccessUrls,
              reader.LocalName,
            );
            break;
          case XmlElementNames.External:
            await OutlookProtocol.LoadWebClientUrlsFromXml(
              reader,
              externalOutlookWebAccessUrls,
              reader.LocalName,
            );
            break;
          case XmlElementNames.Ssl:
            String sslStr = (await reader.ReadElementValue<String>())!;
            sslEnabled = sslStr.toLowerCase() == "on";
            break;
          case XmlElementNames.SharingUrl:
            sharingEnabled =
                (await reader.ReadElementValue<String>())!.isNotEmpty;
            break;
          case XmlElementNames.EcpUrl:
            ecpUrl = await reader.ReadElementValue<String>();
            break;
          case XmlElementNames.EcpUrl_um:
            ecpUrlUm = await reader.ReadElementValue<String>();
            break;
          case XmlElementNames.EcpUrl_aggr:
            ecpUrlAggr = await reader.ReadElementValue<String>();
            break;
          case XmlElementNames.EcpUrl_sms:
            ecpUrlSms = await reader.ReadElementValue<String>();
            break;
          case XmlElementNames.EcpUrl_mt:
            ecpUrlMt = await reader.ReadElementValue<String>();
            break;
          case XmlElementNames.EcpUrl_ret:
            ecpUrlRet = await reader.ReadElementValue<String>();
            break;
          case XmlElementNames.EcpUrl_publish:
            ecpUrlPublish = await reader.ReadElementValue<String>();
            break;
          case XmlElementNames.EcpUrl_photo:
            ecpUrlPhoto = await reader.ReadElementValue<String>();
            break;
          case XmlElementNames.ExchangeRpcUrl:
            exchangeRpcUrl = await reader.ReadElementValue<String>();
            break;
          case XmlElementNames.EwsPartnerUrl:
            exchangeWebServicesPartnerUrl =
                await reader.ReadElementValue<String>();
            break;
          case XmlElementNames.EcpUrl_connect:
            ecpUrlConnect = await reader.ReadElementValue<String>();
            break;
          case XmlElementNames.EcpUrl_tm:
            ecpUrlTm = await reader.ReadElementValue<String>();
            break;
          case XmlElementNames.EcpUrl_tmCreating:
            ecpUrlTmCreating = await reader.ReadElementValue<String>();
            break;
          case XmlElementNames.EcpUrl_tmEditing:
            ecpUrlTmEditing = await reader.ReadElementValue<String>();
            break;
          case XmlElementNames.EcpUrl_tmHiding:
            ecpUrlTmHiding = await reader.ReadElementValue<String>();
            break;
          case XmlElementNames.SiteMailboxCreationURL:
            siteMailboxCreationURL = await reader.ReadElementValue<String>();
            break;
          case XmlElementNames.EcpUrl_extinstall:
            ecpUrlExtInstall = await reader.ReadElementValue<String>();
            break;
          case XmlElementNames.ServerExclusiveConnect:
            String serverExclusiveConnectStr =
                (await reader.ReadElementValue<String>())!;
            serverExclusiveConnect =
                serverExclusiveConnectStr.toLowerCase() == "on";
            break;
          case XmlElementNames.CertPrincipalName:
            certPrincipalName = await reader.ReadElementValue<String>();
            break;
          case XmlElementNames.GroupingInformation:
            groupingInformation = await reader.ReadElementValue<String>();
            break;
          default:
            await reader.SkipCurrentElement();
            break;
        }
      }
    } while (!reader.IsEndElementWithNamespace(
      XmlNamespace.NotSpecified,
      XmlElementNames.Protocol,
    ));
  }

  /// <summary>
  /// Convert protocol name to protocol type.
  /// </summary>
  /// <param name="protocolName">Name of the protocol.</param>
  /// <returns>OutlookProtocolType</returns>
  /* private */
  static OutlookProtocolType? ProtocolNameToType(String? protocolName) {
    OutlookProtocolType? protocolType;
    if (!protocolNameToTypeMap.Member!.containsKey(protocolName)) {
      protocolType = OutlookProtocolType.Unknown;
    }
    return protocolType;
  }

  /// <summary>
  /// Loads web client urls from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <param name="webClientUrls">The web client urls.</param>
  /// <param name="elementName">Name of the element.</param>
  /* private */
  static Future<void> LoadWebClientUrlsFromXml(
    EwsXmlReader reader,
    WebClientUrlCollection? webClientUrls,
    String elementName,
  ) async {
    do {
      await reader.Read();

      if (reader.NodeType == XmlNodeType.Element) {
        switch (reader.LocalName) {
          case XmlElementNames.OWAUrl:
            String? authMethod = reader.ReadAttributeValue(
              XmlAttributeNames.AuthenticationMethod,
            );
            String? owaUrl = await reader.ReadElementValue<String>();
            WebClientUrl webClientUrl = WebClientUrl(authMethod, owaUrl);
            webClientUrls!.Urls!.add(webClientUrl);
            break;
          default:
            await reader.SkipCurrentElement();
            break;
        }
      }
    } while (!reader.IsEndElementWithNamespace(
      XmlNamespace.NotSpecified,
      elementName,
    ));
  }

  /// <summary>
  /// Convert ECP fragment to full ECP URL.
  /// </summary>
  /// <param name="fragment">The fragment.</param>
  /// <returns>Full URL String (or null if either portion is empty.</returns>
  /* private */
  String? ConvertEcpFragmentToUrl(String? fragment) {
    return (StringUtils.IsNullOrEmpty(ecpUrl) ||
            StringUtils.IsNullOrEmpty(fragment))
        ? null
        : (ecpUrl! + fragment!);
  }

  /// <summary>
  /// Convert OutlookProtocol to GetUserSettings response.
  /// </summary>
  /// <param name="requestedSettings">The requested settings.</param>
  /// <param name="response">The response.</param>
  void ConvertToUserSettings(
    List<UserSettingName> requestedSettings,
    GetUserSettingsResponse response,
  ) {
    if (ConverterDictionary != null) {
      // In English: collect converters that are contained in the requested settings.
      var converterQuery = ConverterDictionary!.entries.where(
        (converter) => requestedSettings.contains(converter.key),
      );
      //                var converterQuery = from converter in this.ConverterDictionary
      //                                     where requestedSettings.Contains(converter.Key)
      //                                     select converter;

      for (MapEntry<UserSettingName, Func<OutlookProtocol, Object?>> kv
          in converterQuery) {
        Object? value = kv.value(this);
        if (value != null) {
          response.Settings[kv.key] = value;
        }
      }
    }
  }

  /// <summary>
  /// Gets the type of the protocol.
  /// </summary>
  /// <value>The type of the protocol.</value>
  OutlookProtocolType? ProtocolType;

  /// <summary>
  /// Gets the converter dictionary for protocol type.
  /// </summary>
  /// <value>The converter dictionary.</value>
  /* private */
  Map<UserSettingName, Func<OutlookProtocol, Object?>>?
  get ConverterDictionary {
    switch (ProtocolType) {
      case OutlookProtocolType.Rpc:
        return internalProtocolConverterDictionary.Member;
      case OutlookProtocolType.RpcOverHttp:
        return externalProtocolConverterDictionary.Member;
      case OutlookProtocolType.Web:
        return webProtocolConverterDictionary.Member;
      default:
        return null;
    }
  }

  /// <summary>
  /// Gets the available user settings.
  /// </summary>
  static List<UserSettingName>? get AvailableUserSettings =>
      availableUserSettings.Member;
}
