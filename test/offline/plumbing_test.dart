import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:ews/Core/EwsServiceXmlWriter.dart';
import 'package:ews/Core/Requests/GetFolderRequest.dart';
import 'package:ews/Core/Requests/GetStreamingEventsRequest.dart';
import 'package:ews/Exceptions/ArgumentException.dart';
import 'package:ews/Exceptions/ObjectDisposedException.dart';
import 'package:ews/Exceptions/ServerBusyException.dart';
import 'package:ews/Exceptions/ServiceVersionException.dart';
import 'package:ews/Exceptions/ServiceXmlDeserializationException.dart';
import 'package:ews/Exceptions/ServiceXmlSerializationException.dart';
import 'package:ews/Notifications/ItemEvent.dart';
import 'package:ews/Notifications/NotificationEventArgs.dart';
import 'package:ews/Notifications/SubscriptionErrorEventArgs.dart';
import 'package:ews/Xml/XmlNodeType.dart';
import 'package:ews/Xml/XmlReader.dart';
import 'package:ews/ews.dart';
import 'package:ews/misc/MapiTypeConverter.dart';
import 'package:ews/misc/OutParam.dart';
import 'package:ews/misc/Uuid.dart';
import 'package:test/test.dart';
import 'package:xml/xml.dart' as xml;

import '_fake_ews_server.dart';

const _soapNs = 'http://schemas.xmlsoap.org/soap/envelope/';

/// A local HTTP server that sends canned bodies exactly as given (no
/// minification), with a chosen status code. A handler can also take over a
/// request completely (e.g. to stream a hanging response).
class _RawServer {
  _RawServer._(this._server) {
    _server.listen((request) async {
      requests.add(await utf8.decoder.bind(request).join());
      final handler = handlers.isNotEmpty ? handlers.removeAt(0) : null;
      if (handler != null) {
        await handler(request);
        return;
      }
      request.response
        ..statusCode = statusCode
        ..headers.contentType = ContentType('text', 'xml', charset: 'utf-8')
        ..write(body);
      await request.response.close();
    });
  }

  static Future<_RawServer> start() async =>
      _RawServer._(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));

  final HttpServer _server;
  final List<String> requests = [];
  final List<Future<void> Function(HttpRequest request)> handlers = [];
  int statusCode = HttpStatus.ok;
  String body = '';

  Uri get url => Uri.parse(
    'http://${_server.address.host}:${_server.port}/ews/exchange.asmx',
  );

  xml.XmlDocument get lastRequest => xml.XmlDocument.parse(requests.last);

  ExchangeService service([
    ExchangeVersion version = ExchangeVersion.Exchange2013_SP1,
  ]) => ExchangeService.withVersion(version)
    ..Url = url
    ..Credentials = BasicCredentials('user', 'password', null);

  Future<void> close() => _server.close(force: true);
}

XmlReader _reader(String text) => XmlReader(Stream.value(text));

XmlReader _chunkedReader(List<String> chunks) =>
    XmlReader(Stream.fromIterable(chunks));

/// Reads until the reader is on a start element named [localName].
Future<void> _readTo(XmlReader reader, String localName) async {
  while (await reader.Read()) {
    if (reader.NodeType == XmlNodeType.Element &&
        reader.LocalName == localName) {
      return;
    }
  }
  fail('element $localName not found');
}

/// A pretty-printed GetFolder response (indentation and newlines between all
/// elements, a comment, a CRLF line), like non-Exchange EWS servers send.
const _prettyGetFolderResponse = '''<?xml version="1.0" encoding="utf-8"?>
<!-- served by a test double -->
<s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/">
  <s:Header>
    <h:ServerVersionInfo MajorVersion="15" MinorVersion="20" MajorBuildNumber="6" MinorBuildNumber="12"
        Version="V2018_01_08"
        xmlns:h="http://schemas.microsoft.com/exchange/services/2006/types"
        xmlns="http://schemas.microsoft.com/exchange/services/2006/types"
        xmlns:xsd="http://www.w3.org/2001/XMLSchema"
        xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" />
  </s:Header>
  <s:Body xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema">
    <m:GetFolderResponse xmlns:m="http://schemas.microsoft.com/exchange/services/2006/messages"
                         xmlns:t="http://schemas.microsoft.com/exchange/services/2006/types">
      <m:ResponseMessages>
        <m:GetFolderResponseMessage ResponseClass="Success">
          <m:ResponseCode>NoError</m:ResponseCode>
          <m:Folders>
            <t:Folder>
              <t:FolderId Id="AAMkInboxId" ChangeKey="AQAAABYAAAAo" />
              <t:ParentFolderId Id="AAMkRootId" ChangeKey="AQAAAA==" />
              <t:FolderClass>IPF.Note</t:FolderClass>
              <t:DisplayName>
                Inbox &amp; More
              </t:DisplayName>
              <t:TotalCount>12</t:TotalCount>\r
              <t:ChildFolderCount>2</t:ChildFolderCount>
              <t:UnreadCount>
                3
              </t:UnreadCount>
            </t:Folder>
          </m:Folders>
        </m:GetFolderResponseMessage>
      </m:ResponseMessages>
    </m:GetFolderResponse>
  </s:Body>
</s:Envelope>
''';

String _soapFault(String code, String message, [String messageXml = '']) =>
    '''<?xml version="1.0" encoding="utf-8"?>
<s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/">
  <s:Body>
    <s:Fault>
      <faultcode xmlns:a="http://schemas.microsoft.com/exchange/services/2006/types">a:$code</faultcode>
      <faultstring xml:lang="en-US">$message</faultstring>
      <detail>
        <e:ResponseCode xmlns:e="http://schemas.microsoft.com/exchange/services/2006/errors">$code</e:ResponseCode>
        <e:Message xmlns:e="http://schemas.microsoft.com/exchange/services/2006/errors">$message</e:Message>
        $messageXml
      </detail>
    </s:Fault>
  </s:Body>
</s:Envelope>''';

/// One GetStreamingEvents response envelope, as Exchange writes them one
/// after another on the hanging HTTP response (no XML declaration).
String _streamingEnvelope(String responseMessage) =>
    '''
<Envelope xmlns="http://schemas.xmlsoap.org/soap/envelope/">
  <soap11:Header xmlns:soap11="http://schemas.xmlsoap.org/soap/envelope/">
    <ServerVersionInfo xmlns="http://schemas.microsoft.com/exchange/services/2006/types" MajorVersion="15" MinorVersion="20" MajorBuildNumber="6" MinorBuildNumber="12" Version="V2018_01_08" />
  </soap11:Header>
  <soap11:Body xmlns:soap11="http://schemas.xmlsoap.org/soap/envelope/">
    <m:GetStreamingEventsResponse xmlns:m="$ewsMessagesNs" xmlns:t="$ewsTypesNs">
      <m:ResponseMessages>
        $responseMessage
      </m:ResponseMessages>
    </m:GetStreamingEventsResponse>
  </soap11:Body>
</Envelope>
''';

const _newMailNotification = '''
<m:GetStreamingEventsResponseMessage ResponseClass="Success">
  <m:ResponseCode>NoError</m:ResponseCode>
  <m:Notifications>
    <m:Notification>
      <t:SubscriptionId>sub-1</t:SubscriptionId>
      <t:NewMailEvent>
        <t:TimeStamp>2026-12-01T10:00:00Z</t:TimeStamp>
        <t:ItemId Id="AAMkNewMail" ChangeKey="CQAAAA==" />
        <t:ParentFolderId Id="AAMkInbox" ChangeKey="AQAAAA==" />
      </t:NewMailEvent>
    </m:Notification>
  </m:Notifications>
</m:GetStreamingEventsResponseMessage>''';

const _subscriptionError = '''
<m:GetStreamingEventsResponseMessage ResponseClass="Error">
  <m:MessageText>The specified subscription was not found.</m:MessageText>
  <m:ResponseCode>ErrorSubscriptionNotFound</m:ResponseCode>
  <m:DescriptiveLinkKey>0</m:DescriptiveLinkKey>
  <m:ErrorSubscriptionIds>
    <m:SubscriptionId>sub-2</m:SubscriptionId>
  </m:ErrorSubscriptionIds>
</m:GetStreamingEventsResponseMessage>''';

const _generalError = '''
<m:GetStreamingEventsResponseMessage ResponseClass="Error">
  <m:MessageText>Internal server error.</m:MessageText>
  <m:ResponseCode>ErrorInternalServerError</m:ResponseCode>
  <m:DescriptiveLinkKey>0</m:DescriptiveLinkKey>
</m:GetStreamingEventsResponseMessage>''';

void main() {
  test('the default user agent reports the package version', () {
    final version = File('pubspec.yaml')
        .readAsLinesSync()
        .singleWhere((line) => line.startsWith('version:'))
        .substring('version:'.length)
        .trim();
    final service = ExchangeService.withVersion(
      ExchangeVersion.Exchange2013_SP1,
    );
    expect(service.UserAgent, 'ExchangeServicesClient/dart/$version');
  });

  group('XmlReader', () {
    test(
      'drops whitespace-only text, comments and PIs between elements',
      () async {
        final reader = _reader('''<?xml version="1.0"?>
<root>
  <!-- comment -->
  <?pi data?>
  <a>  keep  </a>
  <b>
  </b>
</root>''');
        expect(await reader.Read(), isTrue);
        expect(reader.NodeType, XmlNodeType.XmlDeclaration);
        await reader.Read();
        expect(reader.LocalName, 'root');
        await reader.Read();
        expect(reader.NodeType, XmlNodeType.Element);
        expect(reader.LocalName, 'a');
        // Significant text keeps its surrounding spaces.
        expect(await reader.ReadString(), '  keep  ');
        expect(reader.NodeType, XmlNodeType.EndElement);
        await reader.Read();
        expect(reader.LocalName, 'b');
        // Whitespace-only content is ignored, like .NET IgnoreWhitespace.
        expect(await reader.ReadString(), '');
        expect(reader.NodeType, XmlNodeType.EndElement);
        expect(reader.LocalName, 'b');
        await reader.Read();
        expect(reader.NodeType, XmlNodeType.EndElement);
        expect(reader.LocalName, 'root');
        expect(await reader.Read(), isFalse);
      },
    );

    test('namespaced attributes follow the nearest prefix binding', () async {
      final reader = _chunkedReader([
        '<r xmlns="urn:default" xmlns:p="urn:outer" xmlns:q="urn:outer">',
        '<p:x xmlns:p="urn:inner" p:id="a&amp;b" id="plain"/>',
        '<p:y q:id="outer"/></r>',
      ]);
      await _readTo(reader, 'x');
      expect(reader.NamespaceURI, 'urn:inner');
      expect(reader.GetAttributeWithNamespace('id', 'urn:inner'), 'a&b');
      expect(reader.GetAttributeWithNamespace('id', 'urn:outer'), isNull);
      expect(reader.GetAttributeWithNamespace('id', 'urn:default'), isNull);
      expect(reader.GetAttributeWithNamespace('id', ''), 'plain');
      await _readTo(reader, 'y');
      expect(reader.NamespaceURI, 'urn:outer');
      expect(reader.GetAttributeWithNamespace('id', 'urn:outer'), 'outer');
      expect(await reader.Read(), isTrue);
      expect(reader.NamespaceURI, 'urn:default');
      expect(await reader.Read(), isFalse);
      expect(await reader.Read(), isFalse);
    });

    test('merges text split across chunks, CDATA and entities', () async {
      final reader = _chunkedReader([
        '<a><b>hel',
        'lo ',
        ' ',
        '&am',
        'p; wor',
        'ld</b><c>x <![CDATA[<y> & z]]> &#38;lt; &#x41;</c></a>',
      ]);
      await _readTo(reader, 'b');
      expect(await reader.ReadString(), 'hello  & world');
      await _readTo(reader, 'c');
      // Entities are decoded exactly once.
      expect(await reader.ReadString(), 'x <y> & z &lt; A');
    });

    test(
      'skips blank text and keeps the whitespace around other text',
      () async {
        final reader = _reader(
          '<a>\r\n\t <b>\u00A0 </b><c>\u2003x\n</c>\n</a>',
        );
        final nodes = <(XmlNodeType?, String)>[];
        while (await reader.Read()) {
          nodes.add((
            reader.NodeType,
            reader.NodeType == XmlNodeType.Text
                ? reader.Value
                : reader.LocalName,
          ));
        }
        expect(nodes, [
          (XmlNodeType.Element, 'a'),
          (XmlNodeType.Element, 'b'),
          (XmlNodeType.EndElement, 'b'),
          (XmlNodeType.Element, 'c'),
          (XmlNodeType.Text, '\u2003x\n'),
          (XmlNodeType.EndElement, 'c'),
          (XmlNodeType.EndElement, 'a'),
        ]);
      },
    );

    test('Value returns the decoded text of a text node', () async {
      final reader = _reader('<a>1 &lt; 2</a>');
      await reader.Read();
      expect(reader.Value, '');
      await reader.Read();
      expect(reader.NodeType, XmlNodeType.Text);
      expect(reader.Value, '1 < 2');
    });

    test(
      'ReadOuterXml declares inherited namespaces and moves past the element',
      () async {
        final reader = _reader(
          '<r xmlns:t="urn:t" xmlns="urn:d"><t:Token Id="a&amp;b"><Inner t:x="1">v &amp; w</Inner><t:E /></t:Token><After /></r>',
        );
        await _readTo(reader, 'Token');
        final outer = await reader.ReadOuterXml();
        expect(reader.NodeType, XmlNodeType.Element);
        expect(reader.LocalName, 'After');

        final doc = xml.XmlDocument.parse(outer);
        final token = doc.rootElement;
        expect(token.name.local, 'Token');
        expect(token.name.namespaceUri, 'urn:t');
        expect(token.getAttribute('Id'), 'a&b');
        final inner = token.findElements('Inner', namespaceUri: 'urn:d').single;
        expect(inner.innerText, 'v & w');
        expect(inner.getAttribute('x', namespaceUri: 'urn:t'), '1');
        expect(token.findElements('E', namespaceUri: 'urn:t'), hasLength(1));
      },
    );

    test('ReadInnerXml returns the content only', () async {
      final reader = _reader(
        '<r xmlns:t="urn:t"><t:P xmlns:q="urn:q"><q:A>1</q:A><t:B/></t:P><t:Next/></r>',
      );
      await _readTo(reader, 'P');
      final inner = await reader.ReadInnerXml();
      expect(reader.LocalName, 'Next');
      final doc = xml.XmlDocument.parse('<wrap>$inner</wrap>');
      final a = doc.rootElement.childElements.first;
      expect(a.name.namespaceUri, 'urn:q');
      expect(a.innerText, '1');
      final b = doc.rootElement.childElements.last;
      expect(b.name.namespaceUri, 'urn:t');

      final empty = _reader('<r><x/><y>text</y></r>');
      await _readTo(empty, 'x');
      expect(await empty.ReadInnerXml(), '');
      expect(empty.LocalName, 'y');
      expect(await empty.ReadInnerXml(), 'text');
      expect(empty.NodeType, XmlNodeType.EndElement);
      expect(empty.LocalName, 'r');
    });

    test('ReadSubtree reads one element with inherited namespaces', () async {
      final reader = _reader(
        '<r xmlns:t="urn:t"><t:S><t:C>1</t:C></t:S><t:Next/></r>',
      );
      await _readTo(reader, 'S');
      final subtree = await reader.ReadSubtree();
      // The original reader is left on the subtree's end element.
      expect(reader.NodeType, XmlNodeType.EndElement);
      expect(reader.LocalName, 'S');
      await reader.Read();
      expect(reader.LocalName, 'Next');

      final names = <String>[];
      while (await subtree.Read()) {
        names.add('${subtree.NodeType}:${subtree.LocalName}');
        if (subtree.NodeType == XmlNodeType.Element) {
          expect(subtree.NamespaceURI, 'urn:t');
        }
      }
      expect(names, [
        '${XmlNodeType.Element}:S',
        '${XmlNodeType.Element}:C',
        '${XmlNodeType.Text}:#text',
        '${XmlNodeType.EndElement}:C',
        '${XmlNodeType.EndElement}:S',
      ]);
    });

    test(
      'ReadToDescendant finds a descendant or stops at the end tag',
      () async {
        final reader = _reader(
          '<r xmlns:t="urn:t"><t:A><t:B><t:Target>x</t:Target></t:B></t:A><t:Z/></r>',
        );
        await _readTo(reader, 'A');
        expect(await reader.ReadToDescendant('Target', 'urn:t'), isTrue);
        expect(reader.LocalName, 'Target');

        final missing = _reader(
          '<r xmlns:t="urn:t"><t:A><t:B/></t:A><t:Target/></r>',
        );
        await _readTo(missing, 'A');
        expect(await missing.ReadToDescendant('Target', 'urn:t'), isFalse);
        expect(missing.NodeType, XmlNodeType.EndElement);
        expect(missing.LocalName, 'A');
        // Wrong namespace does not match.
        final other = _reader('<r><A><Target/></A></r>');
        await _readTo(other, 'A');
        expect(await other.ReadToDescendant('Target', 'urn:t'), isFalse);
      },
    );
  });

  group('pretty-printed responses', () {
    late _RawServer server;

    setUp(() async => server = await _RawServer.start());
    tearDown(() => server.close());

    test(
      'request objects retain statistics only from their own service',
      () async {
        final work = server.service();
        final personal = server.service();
        final statistics = <String?>[];
        for (final service in [work, personal, work, personal]) {
          server.handlers.add((request) async {
            final headers = request.response.headers;
            headers.contentType = ContentType('text', 'xml', charset: 'utf-8');
            headers.set('RequestId', service == work ? '' : 'personal');
            headers.set('request-id', service == work ? 'work' : 'ignored');
            request.response.write(_prettyGetFolderResponse);
            await request.response.close();
          });
          final operation =
              GetFolderRequest(service, ServiceErrorHandling.ThrowOnError)
                ..PropertySet = PropertySet.IdOnly
                ..FolderIds.AddFolderId(
                  FolderId.fromWellKnownFolder(WellKnownFolderName.Inbox),
                );
          final request = OutParam<IEwsHttpWebRequest>();
          final response = await operation.ValidateAndEmitRequest(request);
          response.Close();
          statistics.add(request.param!.Headers['X-ClientStatistics']);
        }
        expect(statistics, [
          null,
          null,
          startsWith('MessageId=work,'),
          startsWith('MessageId=personal,'),
        ]);
      },
    );

    test('GetFolder parses a pretty-printed response', () async {
      server.body = _prettyGetFolderResponse;
      final service = server.service();
      final folder = await Folder.BindWithWellKnownFolder(
        service,
        WellKnownFolderName.Inbox,
      );

      final request = server.lastRequest;
      final getFolder = elements(request, 'GetFolder').single;
      expect(getFolder.name.namespaceUri, ewsMessagesNs);
      final folderIds = elements(getFolder, 'FolderIds').single;
      expect(folderIds.name.namespaceUri, ewsMessagesNs);
      final distinguished = elements(folderIds, 'DistinguishedFolderId').single;
      expect(distinguished.name.namespaceUri, ewsTypesNs);
      expect(distinguished.getAttribute('Id'), 'inbox');
      expect(
        elements(getFolder, 'BaseShape').single.innerText,
        'AllProperties',
      );

      expect(folder.Id!.UniqueId, 'AAMkInboxId');
      expect(folder.Id!.ChangeKey, 'AQAAABYAAAAo');
      expect(folder.ParentFolderId!.UniqueId, 'AAMkRootId');
      expect(folder.FolderClass, 'IPF.Note');
      // Text content is kept as sent (only whitespace-only nodes are dropped).
      expect(folder.DisplayName!.trim(), 'Inbox & More');
      expect(folder.TotalCount, 12);
      expect(folder.ChildFolderCount, 2);
      expect(folder.UnreadCount, 3);
      // The pretty-printed SOAP header was read too.
      expect(service.ServerInfo!.MajorVersion, 15);
      expect(service.ServerInfo!.MinorBuildNumber, 12);
    });
  });

  group('SOAP faults (HTTP 500)', () {
    late _RawServer server;

    setUp(() async {
      server = await _RawServer.start();
      server.statusCode = HttpStatus.internalServerError;
    });
    tearDown(() => server.close());

    Future<Object> bindError(ExchangeService service) async {
      try {
        await Folder.BindWithWellKnownFolder(
          service,
          WellKnownFolderName.Inbox,
        );
      } on Object catch (e) {
        return e;
      }
      fail('expected an exception');
    }

    test(
      'ErrorServerBusy throws ServerBusyException with the back-off',
      () async {
        server.body = _soapFault(
          'ErrorServerBusy',
          'The server cannot service this request right now. Try again later.',
          '<t:MessageXml xmlns:t="$ewsTypesNs">'
              '<t:Value Name="BackOffMilliseconds">297749</t:Value>'
              '</t:MessageXml>',
        );
        final error = await bindError(server.service());
        expect(error, isA<ServerBusyException>());
        final busy = error as ServerBusyException;
        expect(busy.ErrorCode, ServiceError.ErrorServerBusy);
        expect(busy.BackOffMilliseconds, 297749);
      },
    );

    test('ErrorInvalidServerVersion throws ServiceVersionException', () async {
      server.body = _soapFault(
        'ErrorInvalidServerVersion',
        'The specified server version is invalid.',
      );
      expect(await bindError(server.service()), isA<ServiceVersionException>());
    });

    test('other fault codes throw ServiceResponseException', () async {
      server.body = _soapFault(
        'ErrorAccessDenied',
        'Access is denied. Check credentials and try again.',
      );
      final error = await bindError(server.service());
      expect(error, isA<ServiceResponseException>());
      final responseError = error as ServiceResponseException;
      expect(responseError.ErrorCode, ServiceError.ErrorAccessDenied);
      expect(
        responseError.Response.ErrorMessage,
        'Access is denied. Check credentials and try again.',
      );
    });

    test('a non-XML 500 body throws ServiceRequestException', () async {
      server.body = '<html><body>Internal Server Error</body>';
      expect(await bindError(server.service()), isA<ServiceRequestException>());
      server.body = 'plain text failure';
      expect(await bindError(server.service()), isA<ServiceRequestException>());
    });
  });

  test('credentials remove the WS-Security suffix from the URL', () {
    final credentials = BasicCredentials('user', 'password', null);
    const url = 'https://mail.example.com/EWS/Exchange.asmx';
    expect(credentials.AdjustUrl(Uri.parse('$url/wssecurity')).toString(), url);
    expect(credentials.AdjustUrl(Uri.parse(url)).toString(), url);
  });

  group('EwsHttpWebResponse', () {
    late HttpServer server;

    setUp(() async {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        if (request.uri.path == '/start') {
          await request.response.redirect(Uri.parse('/final?x=1'));
        } else {
          request.response.write('done');
          await request.response.close();
        }
      });
    });
    tearDown(() => server.close(force: true));

    test(
      'ResponseUri follows redirects; Close and Dispose release the body',
      () async {
        final base = 'http://${server.address.host}:${server.port}';
        final request = EwsHttpWebRequest()
          ..RequestUri = Uri.parse('$base/start')
          ..Method = 'GET'
          ..AllowAutoRedirect = true;
        final response = await request.GetResponse();
        expect(response.StatusCode, 200);
        expect(response.ResponseUri, Uri.parse('$base/final?x=1'));
        response.Close();
        response.Dispose();

        final direct = EwsHttpWebRequest()
          ..RequestUri = Uri.parse('$base/plain')
          ..Method = 'GET'
          ..AllowAutoRedirect = true;
        final directResponse = await direct.GetResponse();
        expect(directResponse.ResponseUri, Uri.parse('$base/plain'));
        expect(
          await utf8.decoder.bind(directResponse.GetResponseStream()).join(),
          'done',
        );
        directResponse.Close();
      },
    );
  });

  group('EwsServiceXmlWriter.TryConvertObjectToString', () {
    final service = ExchangeService.withVersion(
      ExchangeVersion.Exchange2013_SP1,
    );

    String? convert(Object? value) {
      final writer = EwsServiceXmlWriter(service, null);
      final out = OutParam<String>();
      expect(writer.TryConvertObjectToString(value, out), isTrue);
      return out.param;
    }

    test('converts the C# IConvertible/IFormattable cases', () {
      expect(convert(null), isNull);
      expect(convert(true), 'true');
      expect(convert(42), '42');
      expect(convert(1.0), '1');
      expect(convert(2.5), '2.5');
      expect(convert('text'), 'text');
      expect(convert(Uint8List.fromList([1, 2, 3])), 'AQID');
      expect(
        convert(Uuid('00062008-0000-0000-c000-000000000046')),
        '00062008-0000-0000-c000-000000000046',
      );
      expect(convert(TimeSpan(90 * 1000)), TimeSpan(90 * 1000).toString());
      // Mapped EWS enum and plain enum names.
      expect(convert(WellKnownFolderName.Inbox), 'inbox');
      expect(convert(MapiPropertyType.SystemTime), 'SystemTime');
    });

    test('unsupported values are reported, not thrown from conversion', () {
      final writer = EwsServiceXmlWriter(service, null);
      final out = OutParam<String>();
      expect(writer.TryConvertObjectToString(Object(), out), isFalse);
      expect(out.param, isNull);
      expect(
        () => writer.WriteElementValueWithNamespace(
          XmlNamespace.Types,
          'Value',
          Object(),
        ),
        throwsA(isA<ServiceXmlSerializationException>()),
      );
      expect(
        () => writer.WriteAttributeValue('Attr', Object()),
        throwsA(isA<ServiceXmlSerializationException>()),
      );
    });
  });

  group('MapiTypeConverter', () {
    test('binary arrays allow whitespace but reject malformed Base64', () {
      expect(
        MapiTypeConverter.ConvertToValue(MapiPropertyType.BinaryArray, [
          'A Q==',
          'Ag\n==',
        ]),
        [
          Uint8List.fromList([1]),
          Uint8List.fromList([2]),
        ],
      );
      expect(
        () => MapiTypeConverter.ConvertToValueWithStringValue(
          MapiPropertyType.Binary,
          'A!ID',
        ),
        throwsA(isA<ServiceXmlDeserializationException>()),
      );
    });

    test('scalar types parse and format like the C# converters', () {
      expect(
        MapiTypeConverter.ConvertToValueWithStringValue(
          MapiPropertyType.Integer,
          '12',
        ),
        12,
      );
      // Schematized integer values fall back to the string.
      expect(
        MapiTypeConverter.ConvertToValueWithStringValue(
          MapiPropertyType.Integer,
          'NoData',
        ),
        'NoData',
      );
      expect(
        MapiTypeConverter.ConvertToValueWithStringValue(
          MapiPropertyType.Long,
          '9007199254740993',
        ),
        9007199254740993,
      );
      expect(
        MapiTypeConverter.ConvertToValueWithStringValue(
          MapiPropertyType.Double,
          '2.5',
        ),
        2.5,
      );
      expect(
        MapiTypeConverter.ConvertToValueWithStringValue(
          MapiPropertyType.Boolean,
          'True',
        ),
        true,
      );
      expect(
        MapiTypeConverter.ConvertToString(MapiPropertyType.Boolean, false),
        'false',
      );
      expect(
        MapiTypeConverter.ConvertToString(MapiPropertyType.Double, 3.0),
        '3',
      );
      expect(
        MapiTypeConverter.ConvertToValueWithStringValue(
          MapiPropertyType.Binary,
          'AQID',
        ),
        Uint8List.fromList([1, 2, 3]),
      );
      expect(
        MapiTypeConverter.ConvertToValueWithStringValue(
          MapiPropertyType.Binary,
          '',
        ),
        isNull,
      );
      final guid = MapiTypeConverter.ConvertToValueWithStringValue(
        MapiPropertyType.CLSID,
        '{00062008-0000-0000-C000-000000000046}',
      );
      expect(guid, Uuid('00062008-0000-0000-c000-000000000046'));
      expect(
        MapiTypeConverter.ConvertToString(MapiPropertyType.CLSID, guid),
        '00062008-0000-0000-c000-000000000046',
      );
    });

    test('SystemTime values are UTC', () {
      final withOffset = MapiTypeConverter.ConvertToValueWithStringValue(
        MapiPropertyType.SystemTime,
        '2026-12-01T10:30:00+02:00',
      ) as DateTime;
      expect(withOffset.isUtc, isTrue);
      expect(withOffset, DateTime.utc(2026, 12, 1, 8, 30));
      final noOffset = MapiTypeConverter.ConvertToValueWithStringValue(
        MapiPropertyType.SystemTime,
        '2026-12-01T10:30:00',
      ) as DateTime;
      expect(noOffset, DateTime.utc(2026, 12, 1, 10, 30));
      expect(
        MapiTypeConverter.ConvertToString(
          MapiPropertyType.SystemTime,
          DateTime.utc(2026, 1, 2, 3, 4, 5),
        ),
        '2026-01-02T03:04:05Z',
      );
    });

    test('array types produce typed lists with defaults for empty values', () {
      final ints = MapiTypeConverter.ConvertToValue(
        MapiPropertyType.IntegerArray,
        ['1', '', '3'],
      );
      expect(ints, isA<List<int>>());
      expect(ints, [1, 0, 3]);
      final strings = MapiTypeConverter.ConvertToValue(
        MapiPropertyType.StringArray,
        ['a', 'b'],
      );
      expect(strings, isA<List<String>>());
      expect(strings, ['a', 'b']);
      final binaries = MapiTypeConverter.ConvertToValue(
        MapiPropertyType.BinaryArray,
        ['AQ==', 'Ag=='],
      );
      expect(binaries, [
        Uint8List.fromList([1]),
        Uint8List.fromList([2]),
      ]);
      expect(
        MapiTypeConverter.IsArrayType(MapiPropertyType.DoubleArray),
        isTrue,
      );
      expect(MapiTypeConverter.IsArrayType(MapiPropertyType.Double), isFalse);
    });

    test('ChangeType converts compatible values and validates arrays', () {
      expect(MapiTypeConverter.ChangeType(MapiPropertyType.Double, 3), 3.0);
      expect(MapiTypeConverter.ChangeType(MapiPropertyType.Integer, '7'), 7);
      expect(MapiTypeConverter.ChangeType(MapiPropertyType.Integer, 2.5), 2);
      expect(MapiTypeConverter.ChangeType(MapiPropertyType.String, 5), '5');
      expect(
        MapiTypeConverter.ChangeType(MapiPropertyType.Binary, [1, 2]),
        Uint8List.fromList([1, 2]),
      );
      expect(
        () => MapiTypeConverter.ChangeType(MapiPropertyType.Integer, 'abc'),
        throwsA(isA<ArgumentException>()),
      );
      expect(
        MapiTypeConverter.ChangeType(MapiPropertyType.StringArray, ['a']),
        ['a'],
      );
      expect(
        () => MapiTypeConverter.ChangeType(MapiPropertyType.StringArray, []),
        throwsA(isA<ArgumentException>()),
      );
      expect(
        () =>
            MapiTypeConverter.ChangeType(MapiPropertyType.IntegerArray, ['a']),
        throwsA(isA<ArgumentException>()),
      );
      expect(
        () => MapiTypeConverter.ConvertToValueWithStringValue(
          MapiPropertyType.Double,
          'not a number',
        ),
        throwsA(isA<ServiceXmlDeserializationException>()),
      );
    });
  });

  group('StreamingSubscriptionConnection', () {
    late _RawServer server;
    late int savedHeartbeat;

    setUp(() async {
      server = await _RawServer.start();
      savedHeartbeat = GetStreamingEventsRequest.heartbeatFrequency;
    });
    tearDown(() async {
      GetStreamingEventsRequest.heartbeatFrequency = savedHeartbeat;
      await server.close();
    });

    /// Streams [envelopes] (pretty-printed, split mid-element) on a chunked
    /// response and then stays silent, keeping the connection open.
    void serveHangingResponse(List<String> envelopes) {
      server.handlers.add((request) async {
        request.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType('text', 'xml', charset: 'utf-8')
          ..bufferOutput = false;
        for (final envelope in envelopes) {
          final half = envelope.length ~/ 2;
          request.response.write(envelope.substring(0, half));
          await request.response.flush();
          request.response.write(envelope.substring(half));
          await request.response.flush();
        }
        // Never closes: the client must time out or disconnect.
      });
    }

    test('dispatches events and subscription errors, then times out without heartbeats', () async {
      GetStreamingEventsRequest.heartbeatFrequency = 300;
      serveHangingResponse([
        _streamingEnvelope(_newMailNotification),
        _streamingEnvelope(_subscriptionError),
        _streamingEnvelope(_generalError),
      ]);
      final service = server.service();
      final sub1 = StreamingSubscription(service)..Id = 'sub-1';
      final sub2 = StreamingSubscription(service)..Id = 'sub-2';
      final connection = StreamingSubscriptionConnection.withSubscriptions(
        service,
        [sub1, sub2],
        1,
      );

      final notifications = <NotificationEventArgs>[];
      final errors = <SubscriptionErrorEventArgs>[];
      final disconnected = Completer<SubscriptionErrorEventArgs>();
      connection
        ..OnNotificationEvent.add((sender, args) => notifications.add(args))
        ..OnSubscriptionError.add((sender, args) => errors.add(args))
        ..OnDisconnect.add((sender, args) => disconnected.complete(args));

      await connection.Open();
      expect(connection.IsOpen, isTrue);

      final request = server.lastRequest;
      final getStreamingEvents = elements(request, 'GetStreamingEvents').single;
      expect(getStreamingEvents.name.namespaceUri, ewsMessagesNs);
      expect(
        elements(getStreamingEvents, 'SubscriptionId').map((e) => e.innerText),
        ['sub-1', 'sub-2'],
      );
      expect(
        elements(getStreamingEvents, 'ConnectionTimeout').single.innerText,
        '1',
      );

      final disconnect = await disconnected.future.timeout(
        const Duration(seconds: 10),
      );
      // No data for 2 x heartbeat frequency: disconnected with a timeout.
      expect(disconnect.Exception, isA<TimeoutException>());
      expect(connection.IsOpen, isFalse);

      expect(notifications, hasLength(1));
      expect(notifications.single.Subscription, same(sub1));
      final event = notifications.single.Events!.single as ItemEvent;
      expect(event.EventType, EventType.NewMail);
      expect(event.ItemId!.UniqueId, 'AAMkNewMail');
      expect(event.ParentFolderId!.UniqueId, 'AAMkInbox');

      expect(errors, hasLength(2));
      expect(errors[0].Subscription, same(sub2));
      final subscriptionError = errors[0].Exception as ServiceResponseException;
      expect(
        subscriptionError.ErrorCode,
        ServiceError.ErrorSubscriptionNotFound,
      );
      // The failed subscription is no longer serviced.
      expect(connection.CurrentSubscriptions, [sub1]);
      expect(errors[1].Subscription, isNull);
      expect(
        (errors[1].Exception as ServiceResponseException).ErrorCode,
        ServiceError.ErrorInternalServerError,
      );

      connection.Dispose();
      expect(connection.CurrentSubscriptions, isEmpty);
      expect(() => connection.IsOpen, throwsA(isA<ObjectDisposedException>()));
    });

    test(
      'reads grommunio-style streams (declarations, empty sections)',
      () async {
        // grommunio starts every document with an XML declaration and sends an
        // empty Notifications element plus ErrorSubscriptionIds next to the
        // ConnectionStatus keep-alive.
        const keepAlive = '''
<m:GetStreamingEventsResponseMessage ResponseClass="Success">
  <m:ResponseCode>NoError</m:ResponseCode>
  <m:Notifications/>
  <m:ErrorSubscriptionIds/>
  <m:ConnectionStatus>OK</m:ConnectionStatus>
</m:GetStreamingEventsResponseMessage>''';
        const declaration = '<?xml version="1.0" encoding="UTF-8"?>';
        serveHangingResponse([
          '$declaration${_streamingEnvelope(keepAlive)}',
          '$declaration${_streamingEnvelope(_newMailNotification)}',
        ]);
        final service = server.service();
        final connection = StreamingSubscriptionConnection(service, 1)
          ..AddSubscription(StreamingSubscription(service)..Id = 'sub-1');
        final notified = Completer<NotificationEventArgs>();
        final disconnects = <SubscriptionErrorEventArgs>[];
        connection
          ..OnNotificationEvent.add((sender, args) => notified.complete(args))
          ..OnDisconnect.add((sender, args) => disconnects.add(args));

        await connection.Open();
        final args = await notified.future.timeout(const Duration(seconds: 10));
        expect(
          (args.Events!.single as ItemEvent).ItemId!.UniqueId,
          'AAMkNewMail',
        );
        expect(disconnects, isEmpty);
        await connection.Close();
      },
    );

    test('Close disconnects a live hanging request', () async {
      serveHangingResponse([_streamingEnvelope(_newMailNotification)]);
      final service = server.service();
      final connection = StreamingSubscriptionConnection(service, 1)
        ..AddSubscription(StreamingSubscription(service)..Id = 'sub-1');
      final notified = Completer<void>();
      final disconnects = <SubscriptionErrorEventArgs>[];
      connection
        ..OnNotificationEvent.add((sender, args) => notified.complete())
        ..OnDisconnect.add((sender, args) => disconnects.add(args));

      await connection.Open();
      await notified.future.timeout(const Duration(seconds: 10));
      await connection.Close();
      expect(connection.IsOpen, isFalse);
      // Give the aborted read a chance to surface; it must not disconnect twice.
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(disconnects, hasLength(1));
      expect(disconnects.single.Exception, isNull);
    });
  });
}
