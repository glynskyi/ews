import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:ews/ComplexProperties/ByteArrayArray.dart';
import 'package:ews/ComplexProperties/FolderId.dart';
import 'package:ews/ComplexProperties/UserConfigurationDictionary.dart';
import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/EwsServiceXmlWriter.dart';
import 'package:ews/Core/Requests/CreateUserConfigurationRequest.dart';
import 'package:ews/Core/Requests/DeleteUserConfigurationRequest.dart';
import 'package:ews/Core/Requests/GetUserConfigurationRequest.dart';
import 'package:ews/Core/Requests/UpdateUserConfigurationRequest.dart';
import 'package:ews/Enumerations/ExchangeVersion.dart';
import 'package:ews/Enumerations/ServiceError.dart';
import 'package:ews/Enumerations/ServiceResult.dart';
import 'package:ews/Enumerations/UserConfigurationDictionaryObjectType.dart';
import 'package:ews/Enumerations/UserConfigurationProperties.dart';
import 'package:ews/Enumerations/WellKnownFolderName.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/Exceptions/InvalidOperationException.dart';
import 'package:ews/Exceptions/PropertyException.dart';
import 'package:ews/Exceptions/ServiceLocalException.dart';
import 'package:ews/Exceptions/ServiceResponseException.dart';
import 'package:ews/Exceptions/ServiceVersionException.dart';
import 'package:ews/Xml/XmlNodeType.dart';
import 'package:ews/misc/UserConfiguration.dart';
import 'package:test/test.dart';
import 'package:xml/xml.dart' as xml;

import '_fake_ews_server.dart';

const _xmlDataText = '<Settings><Theme>dark</Theme></Settings>';
final Uint8List _binaryBytes = Uint8List.fromList([0, 1, 2, 250, 255]);

String _entry(String key, String value) =>
    '<t:DictionaryEntry>'
    '<t:DictionaryKey>$key</t:DictionaryKey>'
    '<t:DictionaryValue>$value</t:DictionaryValue>'
    '</t:DictionaryEntry>';

String _typed(String type, List<String> values) =>
    '<t:Type>$type</t:Type>${values.map((v) => v.isEmpty ? '<t:Value/>' : '<t:Value>$v</t:Value>').join()}';

String _getResponse(String userConfigurationBody) => soapEnvelope('''
<m:GetUserConfigurationResponse>
  <m:ResponseMessages>
    <m:GetUserConfigurationResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:UserConfiguration>
        $userConfigurationBody
      </m:UserConfiguration>
    </m:GetUserConfigurationResponseMessage>
  </m:ResponseMessages>
</m:GetUserConfigurationResponse>''');

String _emptyResponse(String operation) => soapEnvelope('''
<m:${operation}Response>
  <m:ResponseMessages>
    <m:${operation}ResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
    </m:${operation}ResponseMessage>
  </m:ResponseMessages>
</m:${operation}Response>''');

final String _fullGetResponse = _getResponse('''
<t:UserConfigurationName Name="OWA.UserOptions">
  <t:FolderId Id="AAMkRoot" ChangeKey="AQAAAA=="/>
</t:UserConfigurationName>
<t:ItemId Id="AAMkConfigItem" ChangeKey="CQAAABYA"/>
<t:Dictionary>
  ${_entry(_typed('String', ['PhoneNumber']), _typed('String', ['425-555-0111']))}
  ${_entry(_typed('String', ['Count']), _typed('Integer32', ['-42']))}
  ${_entry(_typed('String', ['Enabled']), _typed('Boolean', ['true']))}
  ${_entry(_typed('String', ['LastSync']), _typed('DateTime', ['2024-03-05T10:20:30Z']))}
  ${_entry(_typed('String', ['Folders']), _typed('StringArray', ['Inbox', '', 'Sent Items']))}
  ${_entry(_typed('String', ['Blob']), _typed('ByteArray', [base64.encode(_binaryBytes)]))}
  ${_entry(_typed('String', ['Big']), _typed('Integer64', ['9007199254740993']))}
  ${_entry(_typed('String', ['Unsigned']), _typed('UnsignedInteger32', ['4294967295']))}
  ${_entry(_typed('String', ['HugeUnsigned']), _typed('UnsignedInteger64', ['18446744073709551615']))}
  ${_entry(_typed('String', ['Level']), _typed('Byte', ['7']))}
  ${_entry(_typed('String', ['Empty']), _typed('String', ['']))}
  ${_entry(_typed('Integer32', ['5']), _typed('String', ['five']))}
  <t:DictionaryEntry>
    <t:DictionaryKey>${_typed('String', ['Nothing'])}</t:DictionaryKey>
    <t:DictionaryValue xsi:nil="true" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"/>
  </t:DictionaryEntry>
</t:Dictionary>
<t:XmlData>${base64.encode(utf8.encode(_xmlDataText))}</t:XmlData>
<t:BinaryData>${base64.encode(_binaryBytes)}</t:BinaryData>''');

xml.XmlElement _single(xml.XmlNode node, String localName) =>
    elements(node, localName).single;

/// Reads a dictionary element (as written in a request) back as
/// (type, values) pairs per entry: [[keyType, keyValues], [valueType, values]].
List<List<List<Object?>>> _entries(xml.XmlElement dictionary) =>
    elements(dictionary, 'DictionaryEntry').map((entry) {
      List<Object?> part(String name) {
        final element = _single(entry, name);
        if (element.getAttribute('nil', namespaceUri: '*') == 'true') {
          return [null];
        }
        return [
          _single(element, 'Type').innerText,
          elements(element, 'Value').map((v) => v.innerText).toList(),
        ];
      }

      return [part('DictionaryKey'), part('DictionaryValue')];
    }).toList();

class _BytesConsumer implements StreamConsumer<List<int>> {
  final BytesBuilder bytes = BytesBuilder();

  @override
  Future<void> addStream(Stream<List<int>> stream) async {
    await for (final chunk in stream) {
      bytes.add(chunk);
    }
  }

  @override
  Future<void> close() async {}
}

void main() {
  late FakeEwsServer server;

  setUp(() async {
    server = await FakeEwsServer.start();
  });

  tearDown(() => server.close());

  group('GetUserConfiguration', () {
    test('reads wrapped Base64 in dictionary, XML and binary data', () async {
      server.nextResponse = _getResponse('''
<t:Dictionary>
  ${_entry(_typed('String', ['Blob']), _typed('ByteArray', ['AAEC\n+v8=']))}
</t:Dictionary>
<t:XmlData>PGEv\r\n Pg==</t:XmlData>
<t:BinaryData>AAEC\t+v8=</t:BinaryData>''');
      final request = GetUserConfigurationRequest(server.service())
        ..Name = 'Cfg'
        ..ParentFolderId = FolderId.fromUniqueId('AAMkRoot')
        ..Properties = UserConfigurationProperties.All;
      final config = (await request.Execute())[0].UserConfiguration;
      expect(config.Dictionary['Blob'], _binaryBytes);
      expect(utf8.decode(config.XmlData!), '<a/>');
      expect(config.BinaryData, _binaryBytes);
    });

    test(
      'writes request and parses dictionary, XmlData and BinaryData',
      () async {
        server.nextResponse = _fullGetResponse;

        final request = GetUserConfigurationRequest(server.service())
          ..Name = 'OWA.UserOptions'
          ..ParentFolderId = FolderId.fromWellKnownFolder(
            WellKnownFolderName.Root,
          )
          ..Properties = UserConfigurationProperties.All;

        final responses = await request.Execute();

        // Request XML.
        final get = _single(server.lastRequest, 'GetUserConfiguration');
        expect(get.namespaceUri, ewsMessagesNs);
        final name = get.childElements.first;
        expect(name.localName, 'UserConfigurationName');
        expect(name.namespaceUri, ewsMessagesNs);
        expect(name.getAttribute('Name'), 'OWA.UserOptions');
        final folder = name.childElements.single;
        expect(folder.localName, 'DistinguishedFolderId');
        expect(folder.namespaceUri, ewsTypesNs);
        expect(folder.getAttribute('Id'), 'root');
        final props = get.childElements.elementAt(1);
        expect(props.localName, 'UserConfigurationProperties');
        expect(props.namespaceUri, ewsMessagesNs);
        expect(props.innerText, 'All');

        // Parsed response.
        expect(responses.Count, 1);
        final response = responses[0];
        expect(response.Result, ServiceResult.Success);
        expect(response.ErrorCode, ServiceError.NoError);

        final config = response.UserConfiguration;
        expect(config.Name, 'OWA.UserOptions');
        expect(config.ItemId!.UniqueId, 'AAMkConfigItem');
        expect(config.ItemId!.ChangeKey, 'CQAAABYA');
        expect(utf8.decode(config.XmlData!), _xmlDataText);
        expect(config.BinaryData, _binaryBytes);
        expect(config.IsDirty, isFalse);

        final dictionary = config.Dictionary;
        expect(dictionary.Count, 13);
        expect(dictionary.IsDirty, isFalse);
        expect(dictionary['PhoneNumber'], '425-555-0111');
        expect(dictionary['Count'], -42);
        expect(dictionary['Enabled'], isTrue);
        expect(dictionary['LastSync'], DateTime.utc(2024, 3, 5, 10, 20, 30));
        expect(dictionary['Folders'], ['Inbox', '', 'Sent Items']);
        expect(dictionary['Blob'], _binaryBytes);
        expect(
          dictionary['Big'],
          UserConfigurationDictionaryInteger.Integer64(9007199254740993),
        );
        expect(
          dictionary['Unsigned'],
          UserConfigurationDictionaryInteger.UnsignedInteger32(4294967295),
        );
        expect(
          dictionary['HugeUnsigned'],
          UserConfigurationDictionaryInteger.UnsignedInteger64(
            BigInt.parse('18446744073709551615'),
          ),
        );
        expect(dictionary['Level'], UserConfigurationDictionaryInteger.Byte(7));
        expect(dictionary['Empty'], '');
        expect(dictionary[5], 'five');
        expect(dictionary.ContainsKey('Nothing'), isTrue);
        expect(dictionary['Nothing'], isNull);
        expect(dictionary.map((e) => e.key).take(3), [
          'PhoneNumber',
          'Count',
          'Enabled',
        ]);
      },
    );

    test('writes combined properties as an xs:list', () async {
      server.nextResponse = _getResponse('''
<t:UserConfigurationName Name="Cfg">
  <t:FolderId Id="AAMkRoot" ChangeKey="AQAAAA=="/>
</t:UserConfigurationName>
<t:Dictionary/>
<t:XmlData/>''');

      final request = GetUserConfigurationRequest(server.service())
        ..Name = 'Cfg'
        ..ParentFolderId = FolderId.fromUniqueId('AAMkRoot')
        ..Properties = {
          UserConfigurationProperties.XmlData,
          UserConfigurationProperties.Dictionary,
        };

      final config = (await request.Execute())[0].UserConfiguration;

      final get = _single(server.lastRequest, 'GetUserConfiguration');
      expect(_single(get, 'FolderId').getAttribute('Id'), 'AAMkRoot');
      expect(
        _single(get, 'UserConfigurationProperties').innerText,
        'Dictionary XmlData',
      );

      expect(config.Dictionary.Count, 0);
      expect(config.XmlData, isEmpty);
      expect(config.ItemId, isNull);
      // BinaryData was not requested.
      expect(() => config.BinaryData, throwsA(isA<PropertyException>()));
    });

    test(
      'Load re-reads the requested properties into the same object',
      () async {
        // Pretty-printed entries (whitespace between every element) exercise
        // the streaming reader positioning in LoadEntry/GetObjectValue.
        server.responses.addAll([
          _fullGetResponse,
          _getResponse('''
<t:UserConfigurationName Name="OWA.UserOptions">
  <t:FolderId Id="AAMkRoot" ChangeKey="AQAAAA=="/>
</t:UserConfigurationName>
<t:Dictionary>
  <t:DictionaryEntry>
    <t:DictionaryKey>
      <t:Type>String</t:Type>
      <t:Value>Folders</t:Value>
    </t:DictionaryKey>
    <t:DictionaryValue>
      <t:Type>StringArray</t:Type>
      <t:Value>Drafts</t:Value>
      <t:Value>Outbox</t:Value>
    </t:DictionaryValue>
  </t:DictionaryEntry>
  <t:DictionaryEntry>
    <t:DictionaryKey>
      <t:Type>String</t:Type>
      <t:Value>Enabled</t:Value>
    </t:DictionaryKey>
    <t:DictionaryValue>
      <t:Type>Boolean</t:Type>
      <t:Value>false</t:Value>
    </t:DictionaryValue>
  </t:DictionaryEntry>
</t:Dictionary>
'''),
        ]);
        final config = await UserConfiguration.Bind(
          server.service(),
          'OWA.UserOptions',
          FolderId.fromWellKnownFolder(WellKnownFolderName.Root),
          UserConfigurationProperties.All,
        );
        config.Dictionary['Enabled'] = true;
        expect(config.IsDirty, isTrue);

        await config.Load({UserConfigurationProperties.Dictionary});

        final get = _single(server.lastRequest, 'GetUserConfiguration');
        expect(
          _single(get, 'UserConfigurationName').getAttribute('Name'),
          'OWA.UserOptions',
        );
        expect(
          _single(get, 'DistinguishedFolderId').getAttribute('Id'),
          'root',
        );
        expect(
          _single(get, 'UserConfigurationProperties').innerText,
          'Dictionary',
        );

        expect(config.IsDirty, isFalse);
        expect(config.ItemId, isNull);
        expect(config.Dictionary.Count, 2);
        expect(config.Dictionary['Folders'], ['Drafts', 'Outbox']);
        expect(config.Dictionary['Enabled'], isFalse);
        // XmlData/BinaryData were not requested this time.
        expect(() => config.XmlData, throwsA(isA<PropertyException>()));
      },
    );

    test('error response throws ServiceResponseException', () async {
      server.nextResponse = soapEnvelope('''
<m:GetUserConfigurationResponse>
  <m:ResponseMessages>
    <m:GetUserConfigurationResponseMessage ResponseClass="Error">
      <m:MessageText>The specified object was not found in the store.</m:MessageText>
      <m:ResponseCode>ErrorItemNotFound</m:ResponseCode>
      <m:DescriptiveLinkKey>0</m:DescriptiveLinkKey>
    </m:GetUserConfigurationResponseMessage>
  </m:ResponseMessages>
</m:GetUserConfigurationResponse>''');
      final request = GetUserConfigurationRequest(server.service())
        ..Name = 'Missing'
        ..ParentFolderId = FolderId.fromWellKnownFolder(
          WellKnownFolderName.Root,
        )
        ..Properties = {UserConfigurationProperties.Id};
      await expectLater(
        request.Execute(),
        throwsA(
          isA<ServiceResponseException>().having(
            (e) => e.ErrorCode,
            'ErrorCode',
            ServiceError.ErrorItemNotFound,
          ),
        ),
      );
      expect(
        _single(server.lastRequest, 'UserConfigurationProperties').innerText,
        'Id',
      );
    });

    test('requires Exchange 2010', () {
      final service = server.service(ExchangeVersion.Exchange2007_SP1);
      expect(
        () => UserConfiguration(service),
        throwsA(isA<ServiceVersionException>()),
      );
    });
  });

  group('UpdateUserConfiguration', () {
    test('round-trips several dictionary value types', () async {
      server.responses.addAll([
        _fullGetResponse,
        _emptyResponse('UpdateUserConfiguration'),
      ]);

      final config = await UserConfiguration.BindWithWellKnownFolder(
        server.service(),
        'OWA.UserOptions',
        WellKnownFolderName.Root,
        UserConfigurationProperties.All,
      );
      expect(config.IsDirty, isFalse);

      final dictionary = config.Dictionary;
      dictionary['Count'] = 100;
      dictionary['Long'] = 1 << 40;
      dictionary.Add('When', DateTime.utc(2025, 1, 2, 3, 4, 5));
      dictionary.Add('Flags', ['a', 'b']);
      dictionary.Add(
        'U64',
        UserConfigurationDictionaryInteger.UnsignedInteger64(
          BigInt.parse('18446744073709551614'),
        ),
      );
      dictionary.Remove('Blob');
      config.BinaryData = null;
      expect(config.IsDirty, isTrue);

      final update = UpdateUserConfigurationRequest(server.service())
        ..UserConfiguration = config;
      await update.Execute();

      final updateXml = _single(server.lastRequest, 'UpdateUserConfiguration');
      expect(updateXml.namespaceUri, ewsMessagesNs);
      final userConfiguration = updateXml.childElements.single;
      expect(userConfiguration.localName, 'UserConfiguration');
      expect(userConfiguration.namespaceUri, ewsMessagesNs);
      expect(userConfiguration.childElements.map((e) => e.localName), [
        'UserConfigurationName',
        'Dictionary',
        'BinaryData',
      ]);
      final name = userConfiguration.childElements.first;
      expect(name.namespaceUri, ewsTypesNs);
      expect(name.getAttribute('Name'), 'OWA.UserOptions');
      expect(_single(name, 'DistinguishedFolderId').getAttribute('Id'), 'root');
      // BinaryData was cleared on an existing object: written empty.
      final binary = _single(userConfiguration, 'BinaryData');
      expect(binary.namespaceUri, ewsTypesNs);
      expect(binary.innerText, isEmpty);

      final dictionaryXml = _single(userConfiguration, 'Dictionary');
      expect(dictionaryXml.namespaceUri, ewsTypesNs);
      final entries = _entries(dictionaryXml);
      final byKey = {
        for (final e in entries) (((e[0][1]) as List).first as String): e[1],
      };
      expect(entries, hasLength(16));
      expect(byKey['PhoneNumber'], [
        'String',
        ['425-555-0111'],
      ]);
      expect(byKey['Count'], [
        'Integer32',
        ['100'],
      ]);
      expect(byKey['Enabled'], [
        'Boolean',
        ['true'],
      ]);
      expect(byKey['LastSync'], [
        'DateTime',
        ['2024-03-05T10:20:30.000Z'],
      ]);
      expect(byKey['Folders'], [
        'StringArray',
        ['Inbox', '', 'Sent Items'],
      ]);
      expect(byKey['Big'], [
        'Integer64',
        ['9007199254740993'],
      ]);
      expect(byKey['Unsigned'], [
        'UnsignedInteger32',
        ['4294967295'],
      ]);
      expect(byKey['HugeUnsigned'], [
        'UnsignedInteger64',
        ['18446744073709551615'],
      ]);
      expect(byKey['Level'], [
        'Byte',
        ['7'],
      ]);
      expect(byKey['Nothing'], [null]);
      expect(byKey['Long'], [
        'Integer64',
        ['1099511627776'],
      ]);
      expect(byKey['When'], [
        'DateTime',
        ['2025-01-02T03:04:05.000Z'],
      ]);
      expect(byKey['Flags'], [
        'StringArray',
        ['a', 'b'],
      ]);
      expect(byKey['U64'], [
        'UnsignedInteger64',
        ['18446744073709551614'],
      ]);
      expect(byKey.containsKey('Blob'), isFalse);
      // Integer32 key.
      final intKeyed = entries.singleWhere((e) => e[0][0] == 'Integer32');
      expect(intKeyed[0], [
        'Integer32',
        ['5'],
      ]);
      expect(intKeyed[1], [
        'String',
        ['five'],
      ]);

      // Feed the written dictionary back as a GetUserConfiguration response
      // (the xsi prefix is declared on the request envelope, so redeclare it).
      final dictionaryText = dictionaryXml.toXmlString().replaceFirst(
        '<t:Dictionary',
        '<t:Dictionary xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"',
      );
      server.nextResponse = _getResponse('''
<t:UserConfigurationName Name="OWA.UserOptions">
  <t:FolderId Id="AAMkRoot" ChangeKey="AQAAAA=="/>
</t:UserConfigurationName>
$dictionaryText''');
      final reloaded = await UserConfiguration.Bind(
        server.service(),
        'OWA.UserOptions',
        FolderId.fromWellKnownFolder(WellKnownFolderName.Root),
        {UserConfigurationProperties.Dictionary},
      );
      final d = reloaded.Dictionary;
      expect(d.Count, 16);
      expect(d['Count'], 100);
      expect(d['Long'], UserConfigurationDictionaryInteger.Integer64(1 << 40));
      expect(d['When'], DateTime.utc(2025, 1, 2, 3, 4, 5));
      expect(d['Flags'], ['a', 'b']);
      expect(d['Folders'], ['Inbox', '', 'Sent Items']);
      expect(
        d['U64'],
        UserConfigurationDictionaryInteger.UnsignedInteger64(
          BigInt.parse('18446744073709551614'),
        ),
      );
      expect(d['Level'], UserConfigurationDictionaryInteger.Byte(7));
      expect(d['Nothing'], isNull);
      expect(d['Empty'], '');
      expect(d[5], 'five');
    });

    test(
      'Update sends XmlData and skips request when nothing changed',
      () async {
        server.responses.addAll([
          _fullGetResponse,
          _emptyResponse('UpdateUserConfiguration'),
        ]);
        final config = await UserConfiguration.Bind(
          server.service(),
          'OWA.UserOptions',
          FolderId.fromWellKnownFolder(WellKnownFolderName.Root),
          UserConfigurationProperties.All,
        );
        expect(server.requests, hasLength(1));

        // Nothing changed: no request.
        await config.Update();
        expect(server.requests, hasLength(1));

        config.XmlData = Uint8List.fromList(utf8.encode('<a/>'));
        await config.Update();
        expect(server.requests, hasLength(2));
        final userConfiguration = _single(
          _single(server.lastRequest, 'UpdateUserConfiguration'),
          'UserConfiguration',
        );
        expect(userConfiguration.childElements.map((e) => e.localName), [
          'UserConfigurationName',
          'XmlData',
        ]);
        expect(
          _single(userConfiguration, 'XmlData').innerText,
          base64.encode(utf8.encode('<a/>')),
        );
        expect(config.IsDirty, isFalse);
      },
    );
  });

  group('CreateUserConfiguration', () {
    test('Save writes only non-empty updated properties', () async {
      server.nextResponse = _emptyResponse('CreateUserConfiguration');

      final config = UserConfiguration(server.service());
      config.Dictionary.Add('Key', 'Value');
      config.Dictionary.Add(true, Uint8List.fromList([1, 2, 3]));
      config.BinaryData = _binaryBytes;
      config.XmlData = Uint8List(0);

      await config.SaveWithWellKnownFolderName(
        'My.Config',
        WellKnownFolderName.Inbox,
      );

      final create = _single(server.lastRequest, 'CreateUserConfiguration');
      expect(create.namespaceUri, ewsMessagesNs);
      final userConfiguration = create.childElements.single;
      expect(userConfiguration.localName, 'UserConfiguration');
      expect(userConfiguration.childElements.map((e) => e.localName), [
        'UserConfigurationName',
        'Dictionary',
        'BinaryData',
      ]);
      final name = userConfiguration.childElements.first;
      expect(name.getAttribute('Name'), 'My.Config');
      expect(
        _single(name, 'DistinguishedFolderId').getAttribute('Id'),
        'inbox',
      );
      expect(
        _single(userConfiguration, 'BinaryData').innerText,
        base64.encode(_binaryBytes),
      );
      expect(_entries(_single(userConfiguration, 'Dictionary')), [
        [
          [
            'String',
            ['Key'],
          ],
          [
            'String',
            ['Value'],
          ],
        ],
        [
          [
            'Boolean',
            ['true'],
          ],
          [
            'ByteArray',
            [
              base64.encode([1, 2, 3]),
            ],
          ],
        ],
      ]);
      expect(config.IsDirty, isFalse);

      // A saved configuration cannot be saved again.
      expect(
        () => config.Save('My.Config', FolderId.fromUniqueId('x')),
        throwsA(isA<InvalidOperationException>()),
      );
    });

    test('request class writes the user configuration', () async {
      server.nextResponse = _emptyResponse('CreateUserConfiguration');
      final config = UserConfiguration(server.service())
        ..Name = 'Direct'
        ..ParentFolderId = FolderId.fromUniqueId('AAMkParent');
      final request = CreateUserConfigurationRequest(server.service())
        ..UserConfiguration = config;
      final responses = await request.Execute();
      expect(responses[0].Result, ServiceResult.Success);
      final userConfiguration = _single(
        _single(server.lastRequest, 'CreateUserConfiguration'),
        'UserConfiguration',
      );
      expect(userConfiguration.childElements.map((e) => e.localName), [
        'UserConfigurationName',
      ]);
      expect(
        _single(userConfiguration, 'FolderId').getAttribute('Id'),
        'AAMkParent',
      );
    });

    test('Update and Delete on an unsaved configuration throw', () {
      final config = UserConfiguration(server.service());
      expect(config.Update, throwsA(isA<InvalidOperationException>()));
      expect(config.Delete, throwsA(isA<InvalidOperationException>()));
    });
  });

  group('DeleteUserConfiguration', () {
    test('writes UserConfigurationName in the messages namespace', () async {
      server.nextResponse = _emptyResponse('DeleteUserConfiguration');

      final request = DeleteUserConfigurationRequest(server.service())
        ..Name = 'OWA.UserOptions'
        ..ParentFolderId = FolderId.fromWellKnownFolder(
          WellKnownFolderName.Root,
        );
      final responses = await request.Execute();
      expect(responses[0].Result, ServiceResult.Success);

      final delete = _single(server.lastRequest, 'DeleteUserConfiguration');
      expect(delete.namespaceUri, ewsMessagesNs);
      final name = delete.childElements.single;
      expect(name.localName, 'UserConfigurationName');
      expect(name.namespaceUri, ewsMessagesNs);
      expect(name.getAttribute('Name'), 'OWA.UserOptions');
      expect(_single(name, 'DistinguishedFolderId').getAttribute('Id'), 'root');
    });

    test('UserConfiguration.Delete sends the request', () async {
      server.responses.addAll([
        _fullGetResponse,
        _emptyResponse('DeleteUserConfiguration'),
      ]);
      final config = await UserConfiguration.Bind(
        server.service(),
        'OWA.UserOptions',
        FolderId.fromWellKnownFolder(WellKnownFolderName.Root),
        {UserConfigurationProperties.Id},
      );
      await config.Delete();
      expect(server.requests, hasLength(2));
      expect(
        _single(
          server.lastRequest,
          'UserConfigurationName',
        ).getAttribute('Name'),
        'OWA.UserOptions',
      );
    });
  });

  group('UserConfigurationDictionary validation', () {
    test('rejects unsupported values', () {
      final dictionary = UserConfigurationDictionary();
      expect(
        () => dictionary.Add('d', 1.5),
        throwsA(isA<ServiceLocalException>()),
      );
      expect(
        () => dictionary.Add('l', <int>[1]),
        throwsA(isA<ServiceLocalException>()),
      );
      expect(
        () => dictionary.Add('e', <String>[]),
        throwsA(isA<ServiceLocalException>()),
      );
      expect(
        () => dictionary.Add('b', Uint8List(0)),
        throwsA(isA<ServiceLocalException>()),
      );
      expect(
        () => dictionary.Add('n', <String?>['a', null]),
        throwsA(isA<ServiceLocalException>()),
      );
      expect(dictionary.Count, 0);
      expect(dictionary.IsDirty, isFalse);

      dictionary.Add('ok', 'v');
      expect(dictionary.IsDirty, isTrue);
      expect(() => dictionary.Add('ok', 'w'), throwsArgumentError);
      expect(dictionary.Remove('missing'), isFalse);
      dictionary.Clear();
      expect(dictionary.Count, 0);
      expect(
        () => UserConfigurationDictionaryInteger.Byte(256),
        throwsRangeError,
      );
      expect(
        UserConfigurationDictionaryInteger.Integer64(5).Type,
        UserConfigurationDictionaryObjectType.Integer64,
      );
    });
  });

  group('ByteArrayArray', () {
    test('reads and writes Base64Binary items', () async {
      final service = server.service();
      final source =
          '<t:Items xmlns:t="$ewsTypesNs">'
          '<t:Base64Binary>${base64.encode([1, 2])}</t:Base64Binary>'
          '<t:Base64Binary>${base64.encode([3])}</t:Base64Binary>'
          '</t:Items>';
      final reader = await EwsServiceXmlReader.Create(
        Stream.value(utf8.encode(source)),
        service,
      );
      do {
        await reader.Read();
      } while (reader.NodeType != XmlNodeType.Element);

      final array = ByteArrayArray();
      await array.LoadFromXml(reader, 'Items');
      expect(array.Content, [
        [1, 2],
        [3],
      ]);

      final consumer = _BytesConsumer();
      final writer = EwsServiceXmlWriter(service, consumer);
      array.WriteToXmlWithNamespace(writer, XmlNamespace.Types, 'Items');
      await writer.Flush();
      final written = xml.XmlDocument.parse(
        utf8.decode(consumer.bytes.takeBytes()),
      );
      final items = elements(written, 'Base64Binary').toList();
      expect(items.map((e) => e.namespaceUri), [ewsTypesNs, ewsTypesNs]);
      expect(items.map((e) => base64.decode(e.innerText)), [
        [1, 2],
        [3],
      ]);
    });
  });
}
