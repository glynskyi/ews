import 'package:ews/Autodiscover/AutodiscoverService.dart';
import 'package:ews/Autodiscover/ConfigurationSettings/Outlook/OutlookConfigurationSettings.dart';
import 'package:ews/Autodiscover/Requests/GetDomainSettingsRequest.dart';
import 'package:ews/Autodiscover/Requests/GetUserSettingsRequest.dart';
import 'package:ews/Autodiscover/Responses/GetDomainSettingsResponse.dart';
import 'package:ews/Autodiscover/Responses/GetDomainSettingsResponseCollection.dart';
import 'package:ews/Autodiscover/Responses/GetUserSettingsResponse.dart';
import 'package:ews/Autodiscover/Responses/GetUserSettingsResponseCollection.dart';
import 'package:ews/Core/EwsXmlReader.dart';
import 'package:ews/Enumerations/UserSettingName.dart';
import 'package:ews/Xml/XmlReader.dart';
import 'package:ews/ews.dart';
import 'package:test/test.dart';

void main() {
  test('Outlook settings select requested fields across protocols', () async {
    const xml = '''
<Autodiscover><Response>
  <User><DisplayName>Alex</DisplayName></User>
  <Account>
    <Action>settings</Action>
    <Protocol><Type>EXCH</Type><EwsUrl>https://internal.example/ews</EwsUrl></Protocol>
    <Protocol><Type>EXPR</Type><EwsUrl>https://external.example/ews</EwsUrl></Protocol>
  </Account>
</Response></Autodiscover>''';
    final settings = OutlookConfigurationSettings();
    await settings.LoadFromXml(EwsXmlReader(XmlReader(Stream.value(xml))));
    final response = settings.ConvertSettings('alex@example.com', [
      UserSettingName.ExternalEwsUrl,
      UserSettingName.MailboxVersion,
      UserSettingName.UserDisplayName,
      UserSettingName.UserDN,
      UserSettingName.ExternalMailboxServerRequiresSSL,
      UserSettingName.InternalEwsUrl,
      UserSettingName.ExternalEwsUrl,
      UserSettingName.MobileMailboxPolicy,
    ]);

    expect(response.Settings, {
      UserSettingName.UserDisplayName: 'Alex',
      UserSettingName.InternalEwsUrl: 'https://internal.example/ews',
      UserSettingName.ExternalEwsUrl: 'https://external.example/ews',
    });
    expect(response.UserSettingErrors.map((error) => error.SettingName), [
      UserSettingName.MailboxVersion.toString(),
      UserSettingName.MobileMailboxPolicy.toString(),
    ]);
    expect(
      response.UserSettingErrors.map((error) => error.ErrorCode),
      everyElement(AutodiscoverErrorCode.InvalidSetting),
    );
    expect(
      settings.ConvertSettings('alex@example.com', [
        UserSettingName.ExternalEwsUrl,
      ]).Settings,
      {UserSettingName.ExternalEwsUrl: 'https://external.example/ews'},
    );
  });

  test('throttled responses retain their request positions', () {
    const version = ExchangeVersion.Exchange2013_SP1;
    final service = AutodiscoverService.withExchangeServiceAndExchangeVersion(
      ExchangeService.withVersion(version),
      version,
    );
    final url = Uri.parse('https://mail.example.com/autodiscover');
    final users = GetUserSettingsRequest(service, url)
      ..SmtpAddresses = ['a@example.com', 'b@example.com', 'c@example.com'];
    final userResults = GetUserSettingsResponseCollection();
    userResults.Responses!.addAll([
      GetUserSettingsResponse(),
      GetUserSettingsResponse(),
    ]);
    users.PostProcessResponses(userResults);
    expect(userResults.map((r) => r.SmtpAddress), [
      'a@example.com',
      'b@example.com',
    ]);

    final domains = GetDomainSettingsRequest(service, url)
      ..Domains = ['example.org', 'example.net'];
    final domainResults = GetDomainSettingsResponseCollection();
    domainResults.Responses!.add(GetDomainSettingsResponse());
    domains.PostProcessResponses(domainResults);
    expect(domainResults.single.Domain, 'example.org');
  });
}
