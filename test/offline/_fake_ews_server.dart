import 'dart:convert';
import 'dart:io';

import 'package:ews/ews.dart';
import 'package:xml/xml.dart' as xml;

/// Shared helpers for offline tests: a local HTTP server that plays the role
/// of an EWS endpoint, records each SOAP request and answers with a canned
/// response.

const ewsMessagesNs =
    'http://schemas.microsoft.com/exchange/services/2006/messages';
const ewsTypesNs = 'http://schemas.microsoft.com/exchange/services/2006/types';

/// Wraps [body] (the content of `s:Body`) in a SOAP envelope with the
/// `ServerVersionInfo` header Exchange sends. Use the `m:` and `t:` prefixes
/// in [body]; they are declared on the envelope.
String soapEnvelope(String body) =>
    '''<?xml version="1.0" encoding="utf-8"?>
<s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/" xmlns:m="$ewsMessagesNs" xmlns:t="$ewsTypesNs">
  <s:Header>
    <h:ServerVersionInfo MajorVersion="15" MinorVersion="20" MajorBuildNumber="1" MinorBuildNumber="1" Version="V2018_01_08" xmlns:h="$ewsTypesNs"/>
  </s:Header>
  <s:Body>$body</s:Body>
</s:Envelope>''';

/// Removes whitespace between tags, matching the compact XML Exchange
/// returns (the reader does not skip whitespace-only text nodes).
String minifyXml(String xml) => xml.replaceAll(RegExp(r'>\s+<'), '><').trim();

class FakeEwsServer {
  FakeEwsServer._(this._server) {
    _server.listen((request) async {
      requests.add(await utf8.decoder.bind(request).join());
      final body = responses.isNotEmpty ? responses.removeAt(0) : nextResponse;
      request.response
        ..statusCode = HttpStatus.ok
        ..headers.contentType = ContentType('text', 'xml', charset: 'utf-8')
        ..write(minifyXml(body));
      await request.response.close();
    });
  }

  static Future<FakeEwsServer> start() async =>
      FakeEwsServer._(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));

  final HttpServer _server;

  /// Raw SOAP requests received, in order.
  final List<String> requests = [];

  /// Responses served in order; once empty, [nextResponse] is served.
  final List<String> responses = [];
  String nextResponse = '';

  Uri get url => Uri.parse(
    'http://${_server.address.host}:${_server.port}/ews/exchange.asmx',
  );

  /// The last request parsed as XML.
  xml.XmlDocument get lastRequest => xml.XmlDocument.parse(requests.last);

  /// Creates a service pointing at this server.
  ExchangeService service([
    ExchangeVersion version = ExchangeVersion.Exchange2013_SP1,
  ]) => ExchangeService.withVersion(version)
    ..Url = url
    ..Credentials = BasicCredentials('user', 'password', null);

  Future<void> close() => _server.close(force: true);
}

/// Finds elements by local name in any namespace.
Iterable<xml.XmlElement> elements(xml.XmlNode node, String localName) =>
    node.findAllElements(localName, namespaceUri: '*');
