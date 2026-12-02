import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:ews/Core/ExchangeService.dart';
import 'package:ews/Enumerations/ExchangeVersion.dart';
import 'package:ews/Enumerations/TraceFlags.dart';
import 'package:ews/Http/BasicCredentials.dart';

BasicCredentials primaryUserCredential = BasicCredentials(
  Platform.environment["USER_NAME"]!,
  Platform.environment["USER_PASSWORD"]!,
  null,
);

BasicCredentials secondaryUserCredential = BasicCredentials(
  Platform.environment["USER_NAME_SECONDARY"]!,
  Platform.environment["USER_PASSWORD_SECONDARY"]!,
  null,
);

BasicCredentials wrongUserCredential = BasicCredentials(
  "user",
  "password",
  null,
);

/// Accepts self-signed certificates, for local test servers such as grommunio.
/// Enabled with EWS_ACCEPT_ANY_CERT=1; never use it against real servers.
class _AcceptAnyCertificate extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      super.createHttpClient(context)
        ..badCertificateCallback = (_, _, _) => true;
}

ExchangeService prepareExchangeService(
  BasicCredentials credentials, [
  requestedExchangeVersion = ExchangeVersion.Exchange2010_SP1,
]) {
  if (Platform.environment["EWS_ACCEPT_ANY_CERT"] == "1") {
    HttpOverrides.global = _AcceptAnyCertificate();
  }
  return ExchangeService.withVersion(requestedExchangeVersion)
    ..Url = Uri.parse(
      Platform.environment["EWS_URL"] ??
          "https://outlook.office365.com/ews/exchange.asmx",
    )
    ..Credentials = credentials
    ..TraceFlags = [TraceFlags.EwsRequest, TraceFlags.EwsResponse]
    ..TraceEnabled = true;
}

String randomString({int len = 8}) {
  var random = Random.secure();
  var values = List<int>.generate(len, (i) => random.nextInt(255));
  return base64UrlEncode(values);
}
