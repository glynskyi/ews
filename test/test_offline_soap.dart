import 'dart:convert';
import 'dart:io';

import 'package:ews/ews.dart';
import 'package:test/test.dart';
import 'package:xml/xml.dart' as xml;

/// Offline tests that run the full request/response pipeline (XML writer,
/// HTTP transport, XML reader, response parsing) against a local fake
/// EWS endpoint, so they do not require Exchange credentials.
///
/// Fixtures are written indented for readability and minified before being
/// served, matching the compact XML that Exchange actually returns.

const _envelopeStart = '''<?xml version="1.0" encoding="utf-8"?>
<s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/">
  <s:Header>
    <h:ServerVersionInfo MajorVersion="15" MinorVersion="20" MajorBuildNumber="1" MinorBuildNumber="1" Version="V2018_01_08" xmlns:h="http://schemas.microsoft.com/exchange/services/2006/types" xmlns="http://schemas.microsoft.com/exchange/services/2006/types" xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"/>
  </s:Header>
  <s:Body>''';

const _envelopeEnd = '''
  </s:Body>
</s:Envelope>''';

const _getFolderSuccess = '''$_envelopeStart
    <m:GetFolderResponse xmlns:m="http://schemas.microsoft.com/exchange/services/2006/messages" xmlns:t="http://schemas.microsoft.com/exchange/services/2006/types">
      <m:ResponseMessages>
        <m:GetFolderResponseMessage ResponseClass="Success">
          <m:ResponseCode>NoError</m:ResponseCode>
          <m:Folders>
            <t:Folder>
              <t:FolderId Id="AAMkAGInbox" ChangeKey="AQAAABYAAAA"/>
              <t:ParentFolderId Id="AAMkAGRoot" ChangeKey="AQAAAA=="/>
              <t:FolderClass>IPF.Note</t:FolderClass>
              <t:DisplayName>Inbox &amp; Co</t:DisplayName>
              <t:TotalCount>42</t:TotalCount>
              <t:ChildFolderCount>3</t:ChildFolderCount>
              <t:UnreadCount>7</t:UnreadCount>
            </t:Folder>
          </m:Folders>
        </m:GetFolderResponseMessage>
      </m:ResponseMessages>
    </m:GetFolderResponse>$_envelopeEnd''';

const _getFolderAccessDenied = '''$_envelopeStart
    <m:GetFolderResponse xmlns:m="http://schemas.microsoft.com/exchange/services/2006/messages" xmlns:t="http://schemas.microsoft.com/exchange/services/2006/types">
      <m:ResponseMessages>
        <m:GetFolderResponseMessage ResponseClass="Error">
          <m:MessageText>Access is denied.</m:MessageText>
          <m:ResponseCode>ErrorAccessDenied</m:ResponseCode>
          <m:DescriptiveLinkKey>0</m:DescriptiveLinkKey>
          <m:Folders/>
        </m:GetFolderResponseMessage>
      </m:ResponseMessages>
    </m:GetFolderResponse>$_envelopeEnd''';

const _createFolderSuccess = '''$_envelopeStart
    <m:CreateFolderResponse xmlns:m="http://schemas.microsoft.com/exchange/services/2006/messages" xmlns:t="http://schemas.microsoft.com/exchange/services/2006/types">
      <m:ResponseMessages>
        <m:CreateFolderResponseMessage ResponseClass="Success">
          <m:ResponseCode>NoError</m:ResponseCode>
          <m:Folders>
            <t:Folder>
              <t:FolderId Id="AAMkAGNewFolder" ChangeKey="AQAAABYAAAB"/>
            </t:Folder>
          </m:Folders>
        </m:CreateFolderResponseMessage>
      </m:ResponseMessages>
    </m:CreateFolderResponse>$_envelopeEnd''';

String _minify(String xml) => xml.replaceAll(RegExp(r'>\s+<'), '><').trim();

class _FakeEwsServer {
  _FakeEwsServer._(this._server) {
    _server.listen((request) async {
      requests.add(await utf8.decoder.bind(request).join());
      request.response
        ..statusCode = HttpStatus.ok
        ..headers.contentType = ContentType('text', 'xml', charset: 'utf-8')
        ..write(_minify(nextResponse));
      await request.response.close();
    });
  }

  static Future<_FakeEwsServer> start() async =>
      _FakeEwsServer._(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));

  final HttpServer _server;
  final List<String> requests = [];
  String nextResponse = '';

  Uri get url => Uri.parse(
    'http://${_server.address.host}:${_server.port}/ews/exchange.asmx',
  );

  Future<void> close() => _server.close(force: true);
}

void main() {
  late _FakeEwsServer server;
  late ExchangeService service;

  setUp(() async {
    server = await _FakeEwsServer.start();
    service = ExchangeService.withVersion(ExchangeVersion.Exchange2010_SP1)
      ..Url = server.url
      ..Credentials = BasicCredentials('user', 'password', null);
  });

  tearDown(() => server.close());

  test('binds a well-known folder and parses the response', () async {
    server.nextResponse = _getFolderSuccess;

    final folder = await Folder.BindWithWellKnownFolder(
      service,
      WellKnownFolderName.Inbox,
    );

    expect(server.requests, hasLength(1));
    final request = server.requests.single;
    expect(request, contains('GetFolder'));
    expect(request, contains('DistinguishedFolderId'));
    expect(request, contains('Id="inbox"'));
    expect(request, contains('Exchange2010_SP1'));

    expect(folder.Id?.UniqueId, 'AAMkAGInbox');
    expect(folder.Id?.ChangeKey, 'AQAAABYAAAA');
    expect(folder.DisplayName, 'Inbox & Co');
    expect(folder.TotalCount, 42);
    expect(folder.ChildFolderCount, 3);
  });

  test('maps an error response code to ServiceError', () async {
    server.nextResponse = _getFolderAccessDenied;

    await expectLater(
      Folder.BindWithWellKnownFolder(service, WellKnownFolderName.Inbox),
      throwsA(
        isA<ServiceResponseException>()
            .having(
              (e) => e.ErrorCode,
              'ErrorCode',
              ServiceError.ErrorAccessDenied,
            )
            .having(
              (e) => e.Response.ErrorMessage,
              'ErrorMessage',
              'Access is denied.',
            ),
      ),
    );
  });

  test('creates a folder and writes the expected request', () async {
    server.nextResponse = _createFolderSuccess;

    final folder = Folder(service)..DisplayName = 'Reports <2026> & more';
    await folder.SaveWithWellKnownFolderName(WellKnownFolderName.Notes);

    final request = xml.XmlDocument.parse(server.requests.single);
    expect(
      request.findAllElements('CreateFolder', namespaceUri: '*'),
      hasLength(1),
    );
    expect(
      request
          .findAllElements('DistinguishedFolderId', namespaceUri: '*')
          .single
          .getAttribute('Id'),
      'notes',
    );
    expect(
      request
          .findAllElements('DisplayName', namespaceUri: '*')
          .single
          .innerText,
      'Reports <2026> & more',
    );
    expect(folder.Id?.UniqueId, 'AAMkAGNewFolder');
  });
}
