import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:ews/ComplexProperties/EmailAddress.dart';
import 'package:ews/Core/ExchangeService.dart';
import 'package:ews/Core/Requests/ConvertIdRequest.dart';
import 'package:ews/Core/Requests/ExpandGroupRequest.dart';
import 'package:ews/Core/Requests/GetPasswordExpirationDateRequest.dart';
import 'package:ews/Core/Requests/GetRoomListsRequest.dart';
import 'package:ews/Core/Requests/GetRoomsRequest.dart';
import 'package:ews/Core/Requests/GetServerTimeZonesRequest.dart';
import 'package:ews/Core/Requests/GetUserPhotoRequest.dart';
import 'package:ews/Core/Requests/SetUserPhotoRequest.dart';
import 'package:ews/Http/BasicCredentials.dart';
import 'package:ews/Enumerations/ConnectingIdType.dart';
import 'package:ews/Enumerations/DateTimePrecision.dart';
import 'package:ews/Enumerations/ExchangeVersion.dart';
import 'package:ews/Enumerations/GetUserPhotoStatus.dart';
import 'package:ews/Enumerations/IdFormat.dart';
import 'package:ews/Enumerations/MailboxType.dart';
import 'package:ews/Enumerations/PrivilegedLogonType.dart';
import 'package:ews/Enumerations/ServiceErrorHandling.dart';
import 'package:ews/Enumerations/ServiceResult.dart';
import 'package:ews/Enumerations/UserPhotoSize.dart';
import 'package:ews/Exceptions/ServiceLocalException.dart';
import 'package:ews/Exceptions/ServiceValidationException.dart';
import 'package:ews/misc/IdConversion/AlternateId.dart';
import 'package:ews/misc/IdConversion/AlternatePublicFolderId.dart';
import 'package:ews/misc/IdConversion/AlternatePublicFolderItemId.dart';
import 'package:ews/misc/ImpersonatedUserId.dart';
import 'package:ews/misc/ManagementRole.dart';
import 'package:ews/misc/MobilePhone.dart';
import 'package:ews/misc/PrivilegedUserId.dart';
import 'package:test/test.dart';
import 'package:xml/xml.dart';

import '_fake_ews_server.dart';

const _xsiNs = 'http://www.w3.org/2001/XMLSchema-instance';

String _convertIdResponse() => soapEnvelope('''
<m:ConvertIdResponse xmlns:xsi="$_xsiNs">
  <m:ResponseMessages>
    <m:ConvertIdResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:AlternateId xsi:type="t:AlternateIdType" Format="EwsId" Id="AAMkAGZhN2NjOTUzLTA=" Mailbox="user@contoso.com" IsArchive="true"/>
    </m:ConvertIdResponseMessage>
    <m:ConvertIdResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:AlternateId xsi:type="t:AlternatePublicFolderItemIdType" Format="HexEntryId" FolderId="0001AB" ItemId="0002CD"/>
    </m:ConvertIdResponseMessage>
  </m:ResponseMessages>
</m:ConvertIdResponse>''');

XmlElement _header(XmlDocument doc) => elements(doc, 'Header').single;

/// A one-shot HTTP server for tests that need HTTP headers or a non-200
/// status (FakeEwsServer always answers 200 without extra headers).
class _HeaderServer {
  _HeaderServer._(this._server, this.status, this.headers, this.body) {
    _server.listen((request) async {
      requestHeaders = request.headers;
      requestBody = await utf8.decoder.bind(request).join();
      request.response.statusCode = status;
      headers.forEach(request.response.headers.set);
      request.response.headers.contentType = ContentType(
        'text',
        'xml',
        charset: 'utf-8',
      );
      request.response.write(minifyXml(body));
      await request.response.close();
    });
  }

  static Future<_HeaderServer> start({
    int status = 200,
    Map<String, String> headers = const {},
    String body = '',
  }) async => _HeaderServer._(
    await HttpServer.bind(InternetAddress.loopbackIPv4, 0),
    status,
    headers,
    body,
  );

  final HttpServer _server;
  final int status;
  final Map<String, String> headers;
  final String body;
  HttpHeaders? requestHeaders;
  String? requestBody;

  ExchangeService service() =>
      ExchangeService.withVersion(ExchangeVersion.Exchange2016)
        ..Url = Uri.parse(
          'http://${_server.address.host}:${_server.port}/ews/exchange.asmx',
        )
        ..Credentials = BasicCredentials('user', 'password', null);

  Future<void> close() => _server.close(force: true);
}

void main() {
  late FakeEwsServer server;

  setUp(() async {
    server = await FakeEwsServer.start();
  });

  tearDown(() => server.close());

  group('ConvertId', () {
    test('writes source ids and parses each alternate id type', () async {
      server.nextResponse = _convertIdResponse();

      final request = ConvertIdRequest(
        server.service(),
        ServiceErrorHandling.ReturnErrors,
      )..DestinationFormat = IdFormat.EwsId;
      request.Ids.add(
        AlternateId.withFormat(
          IdFormat.EntryId,
          'AAAAAPx/',
          'user@contoso.com',
        ),
      );
      request.Ids.add(
        AlternatePublicFolderItemId.withFormat(
          IdFormat.EwsId,
          'AQMkAGZh',
          'BQMkAGZh',
        ),
      );

      final responses = await request.Execute();

      // Request XML.
      final convertId = elements(server.lastRequest, 'ConvertId').single;
      expect(convertId.namespaceUri, ewsMessagesNs);
      expect(convertId.getAttribute('DestinationFormat'), 'EwsId');
      final sourceIds = convertId.childElements.single;
      expect(sourceIds.localName, 'SourceIds');
      expect(sourceIds.namespaceUri, ewsMessagesNs);
      final ids = sourceIds.childElements.toList();
      expect(ids, hasLength(2));
      expect(ids[0].localName, 'AlternateId');
      expect(ids[0].namespaceUri, ewsTypesNs);
      expect(ids[0].getAttribute('Format'), 'EntryId');
      expect(ids[0].getAttribute('Id'), 'AAAAAPx/');
      expect(ids[0].getAttribute('Mailbox'), 'user@contoso.com');
      expect(ids[0].getAttribute('IsArchive'), isNull);
      expect(ids[1].localName, 'AlternatePublicFolderItemId');
      expect(ids[1].namespaceUri, ewsTypesNs);
      expect(ids[1].getAttribute('Format'), 'EwsId');
      expect(ids[1].getAttribute('FolderId'), 'AQMkAGZh');
      expect(ids[1].getAttribute('ItemId'), 'BQMkAGZh');

      // Parsed result.
      expect(responses.Count, 2);
      expect(responses.OverallResult, ServiceResult.Success);
      final first = responses[0].ConvertedId;
      expect(first, isA<AlternateId>());
      first as AlternateId;
      expect(first.Format, IdFormat.EwsId);
      expect(first.UniqueId, 'AAMkAGZhN2NjOTUzLTA=');
      expect(first.Mailbox, 'user@contoso.com');
      expect(first.IsArchive, isTrue);

      final second = responses[1].ConvertedId;
      expect(second, isA<AlternatePublicFolderItemId>());
      second as AlternatePublicFolderItemId;
      expect(second.Format, IdFormat.HexEntryId);
      expect(second.FolderId, '0001AB');
      expect(second.ItemId, '0002CD');
    });

    test('parses AlternatePublicFolderId', () async {
      server.nextResponse = soapEnvelope('''
<m:ConvertIdResponse xmlns:xsi="$_xsiNs">
  <m:ResponseMessages>
    <m:ConvertIdResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:AlternateId xsi:type="t:AlternatePublicFolderIdType" Format="EwsId" FolderId="AQEuAAAD"/>
    </m:ConvertIdResponseMessage>
  </m:ResponseMessages>
</m:ConvertIdResponse>''');

      final request = ConvertIdRequest(
        server.service(),
        ServiceErrorHandling.ThrowOnError,
      )..DestinationFormat = IdFormat.EwsId;
      request.Ids.add(
        AlternatePublicFolderId.withFormat(IdFormat.HexEntryId, '0001AB'),
      );

      final responses = await request.Execute();

      final sent = elements(server.lastRequest, 'AlternatePublicFolderId');
      expect(sent.single.getAttribute('Format'), 'HexEntryId');
      expect(sent.single.getAttribute('FolderId'), '0001AB');

      final converted = responses[0].ConvertedId;
      expect(converted.runtimeType, AlternatePublicFolderId);
      expect((converted as AlternatePublicFolderId).FolderId, 'AQEuAAAD');
      expect(converted.Format, IdFormat.EwsId);
    });

    test('writes IsArchive when requested', () async {
      server.nextResponse = _convertIdResponse();
      final request = ConvertIdRequest(
        server.service(),
        ServiceErrorHandling.ReturnErrors,
      );
      request.Ids.add(
        AlternateId.withFormatAndArchive(
          IdFormat.EwsId,
          'AAMk',
          'user@contoso.com',
          true,
        ),
      );
      request.Ids.add(AlternateId.withFormat(IdFormat.EwsId, 'AAMl', 'a@b.c'));
      await request.Execute();
      final ids = elements(server.lastRequest, 'AlternateId').toList();
      expect(ids[0].getAttribute('IsArchive'), 'true');
      expect(ids[1].getAttribute('IsArchive'), isNull);
    });
  });

  group('ExpandGroup', () {
    test('writes the mailbox and parses DL members', () async {
      server.nextResponse = soapEnvelope('''
<m:ExpandDLResponse>
  <m:ResponseMessages>
    <m:ExpandDLResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:DLExpansion IndexedPagingOffset="2" TotalItemsInView="2" IncludesLastItemInRange="true">
        <t:Mailbox>
          <t:Name>Alice</t:Name>
          <t:EmailAddress>alice@contoso.com</t:EmailAddress>
          <t:RoutingType>SMTP</t:RoutingType>
          <t:MailboxType>Mailbox</t:MailboxType>
        </t:Mailbox>
        <t:Mailbox>
          <t:Name>Nested Group</t:Name>
          <t:EmailAddress>nested@contoso.com</t:EmailAddress>
          <t:RoutingType>SMTP</t:RoutingType>
          <t:MailboxType>PublicDL</t:MailboxType>
        </t:Mailbox>
      </m:DLExpansion>
    </m:ExpandDLResponseMessage>
  </m:ResponseMessages>
</m:ExpandDLResponse>''');

      final request = ExpandGroupRequest(server.service())
        ..EmailAddress = EmailAddress(smtpAddress: 'team@contoso.com');

      final responses = await request.Execute();

      final expandDl = elements(server.lastRequest, 'ExpandDL').single;
      expect(expandDl.namespaceUri, ewsMessagesNs);
      final mailbox = expandDl.childElements.single;
      expect(mailbox.localName, 'Mailbox');
      expect(mailbox.namespaceUri, ewsMessagesNs);
      final address = elements(mailbox, 'EmailAddress').single;
      expect(address.namespaceUri, ewsTypesNs);
      expect(address.innerText, 'team@contoso.com');

      final members = responses[0].Members;
      expect(members.Count, 2);
      expect(members.IncludesAllMembers, isTrue);
      expect(members.map((m) => m.Address), [
        'alice@contoso.com',
        'nested@contoso.com',
      ]);
      expect(members.Members[0].Name, 'Alice');
      expect(members.Members[1].MailboxType, MailboxType.PublicGroup);
    });

    test('handles an empty DLExpansion', () async {
      server.nextResponse = soapEnvelope('''
<m:ExpandDLResponse>
  <m:ResponseMessages>
    <m:ExpandDLResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:DLExpansion/>
    </m:ExpandDLResponseMessage>
  </m:ResponseMessages>
</m:ExpandDLResponse>''');

      final responses =
          await (ExpandGroupRequest(server.service())
                ..EmailAddress = EmailAddress(smtpAddress: 'empty@contoso.com'))
              .Execute();
      expect(responses[0].Members.Count, 0);
      expect(responses[0].Members.IncludesAllMembers, isFalse);
    });
  });

  group('Rooms', () {
    test(
      'GetRoomLists writes an empty request and parses room lists',
      () async {
        server.nextResponse = soapEnvelope('''
<m:GetRoomListsResponse ResponseClass="Success">
  <m:ResponseCode>NoError</m:ResponseCode>
  <m:RoomLists>
    <t:Address>
      <t:Name>Building 1 Rooms</t:Name>
      <t:EmailAddress>b1rooms@contoso.com</t:EmailAddress>
      <t:RoutingType>SMTP</t:RoutingType>
      <t:MailboxType>PublicDL</t:MailboxType>
    </t:Address>
    <t:Address>
      <t:Name>Building 2 Rooms</t:Name>
      <t:EmailAddress>b2rooms@contoso.com</t:EmailAddress>
      <t:RoutingType>SMTP</t:RoutingType>
      <t:MailboxType>PublicDL</t:MailboxType>
    </t:Address>
  </m:RoomLists>
</m:GetRoomListsResponse>''');

        final response = await GetRoomListsRequest(server.service()).Execute();

        final body = elements(server.lastRequest, 'GetRoomLists').single;
        expect(body.namespaceUri, ewsMessagesNs);
        expect(body.childElements, isEmpty);

        expect(response.Result, ServiceResult.Success);
        expect(response.RoomLists.Count, 2);
        expect(response.RoomLists.map((a) => a.Address), [
          'b1rooms@contoso.com',
          'b2rooms@contoso.com',
        ]);
        expect(response.RoomLists.first.Name, 'Building 1 Rooms');
      },
    );

    test('GetRoomLists handles an empty list', () async {
      server.nextResponse = soapEnvelope('''
<m:GetRoomListsResponse ResponseClass="Success">
  <m:ResponseCode>NoError</m:ResponseCode>
  <m:RoomLists/>
</m:GetRoomListsResponse>''');
      final response = await GetRoomListsRequest(server.service()).Execute();
      expect(response.RoomLists.Count, 0);
    });

    test('GetRooms writes the room list and parses rooms', () async {
      server.nextResponse = soapEnvelope('''
<m:GetRoomsResponse ResponseClass="Success">
  <m:ResponseCode>NoError</m:ResponseCode>
  <m:Rooms>
    <t:Room>
      <t:Id>
        <t:Name>Conf Room 1</t:Name>
        <t:EmailAddress>conf1@contoso.com</t:EmailAddress>
        <t:RoutingType>SMTP</t:RoutingType>
        <t:MailboxType>Mailbox</t:MailboxType>
      </t:Id>
    </t:Room>
    <t:Room>
      <t:Id>
        <t:Name>Conf Room 2</t:Name>
        <t:EmailAddress>conf2@contoso.com</t:EmailAddress>
        <t:RoutingType>SMTP</t:RoutingType>
        <t:MailboxType>Mailbox</t:MailboxType>
      </t:Id>
    </t:Room>
  </m:Rooms>
</m:GetRoomsResponse>''');

      final request = GetRoomsRequest(server.service())
        ..RoomList = EmailAddress(smtpAddress: 'b1rooms@contoso.com');
      final response = await request.Execute();

      final body = elements(server.lastRequest, 'GetRooms').single;
      final roomList = body.childElements.single;
      expect(roomList.localName, 'RoomList');
      expect(roomList.namespaceUri, ewsMessagesNs);
      expect(
        elements(roomList, 'EmailAddress').single.innerText,
        'b1rooms@contoso.com',
      );

      expect(response.Rooms.map((r) => r.Address), [
        'conf1@contoso.com',
        'conf2@contoso.com',
      ]);
      expect(response.Rooms[1].Name, 'Conf Room 2');
    });

    test('GetRoomLists throws on an error response', () async {
      server.nextResponse = soapEnvelope('''
<m:GetRoomListsResponse ResponseClass="Error">
  <m:MessageText>Access is denied.</m:MessageText>
  <m:ResponseCode>ErrorAccessDenied</m:ResponseCode>
  <m:DescriptiveLinkKey>0</m:DescriptiveLinkKey>
</m:GetRoomListsResponse>''');
      expect(
        GetRoomListsRequest(server.service()).Execute(),
        throwsA(anything),
      );
    });
  });

  group('GetUserPhoto', () {
    test('writes email and size and parses picture data', () async {
      final bytes = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3]);
      server.nextResponse = soapEnvelope('''
<m:GetUserPhotoResponse ResponseClass="Success">
  <m:ResponseCode>NoError</m:ResponseCode>
  <m:HasChanged>true</m:HasChanged>
  <m:PictureData>${base64.encode(bytes)}</m:PictureData>
  <m:ContentType>image/jpeg</m:ContentType>
</m:GetUserPhotoResponse>''');

      final request = GetUserPhotoRequest(server.service())
        ..EmailAddress = 'sadie@contoso.com'
        ..UserPhotoSize = UserPhotoSize.HR240x240
        ..EntityTag = 'abc';
      final response = await request.Execute();

      final body = elements(server.lastRequest, 'GetUserPhoto').single;
      expect(body.namespaceUri, ewsMessagesNs);
      final children = body.childElements.toList();
      expect(children.map((e) => e.localName), ['Email', 'SizeRequested']);
      expect(children.every((e) => e.namespaceUri == ewsMessagesNs), isTrue);
      expect(children[0].innerText, 'sadie@contoso.com');
      expect(children[1].innerText, 'HR240x240');

      expect(response.Results.Status, GetUserPhotoStatus.PhotoReturned);
      expect(response.Results.Photo, bytes);
      expect(response.Results.ContentType, 'image/jpeg');
    });

    test('reports unchanged photos', () async {
      server.nextResponse = soapEnvelope('''
<m:GetUserPhotoResponse ResponseClass="Success">
  <m:ResponseCode>NoError</m:ResponseCode>
  <m:HasChanged>false</m:HasChanged>
  <m:PictureData/>
</m:GetUserPhotoResponse>''');
      final response =
          await (GetUserPhotoRequest(server.service())
                ..EmailAddress = 'sadie@contoso.com'
                ..UserPhotoSize = UserPhotoSize.HR48x48)
              .Execute();
      expect(response.Results.Status, GetUserPhotoStatus.PhotoUnchanged);
      expect(response.Results.Photo, isNull);
    });

    test('validates required parameters', () async {
      final request = GetUserPhotoRequest(server.service())
        ..EmailAddress = 'sadie@contoso.com';
      expect(request.Execute(), throwsA(isA<ServiceLocalException>()));
    });
  });

  group('GetPasswordExpirationDate', () {
    test('writes the mailbox and parses the date', () async {
      // Exchange answers with an unprefixed default namespace here.
      server.nextResponse = soapEnvelope('''
<GetPasswordExpirationDateResponse ResponseClass="Success" xmlns="$ewsMessagesNs">
  <ResponseCode>NoError</ResponseCode>
  <PasswordExpirationDate>2026-12-31T10:00:00Z</PasswordExpirationDate>
</GetPasswordExpirationDateResponse>''');

      final request = GetPasswordExpirationDateRequest(server.service())
        ..MailboxSmtpAddress = 'user@contoso.com';
      final response = await request.Execute();

      final body = elements(
        server.lastRequest,
        'GetPasswordExpirationDate',
      ).single;
      final smtp = body.childElements.single;
      expect(smtp.localName, 'MailboxSmtpAddress');
      expect(smtp.namespaceUri, ewsMessagesNs);
      expect(smtp.innerText, 'user@contoso.com');

      expect(
        response.PasswordExpirationDate!.toUtc(),
        DateTime.utc(2026, 12, 31, 10),
      );
    });
  });

  group('GetUserPhoto HTTP', () {
    const photoBody = '''
<m:GetUserPhotoResponse ResponseClass="Success">
  <m:ResponseCode>NoError</m:ResponseCode>
  <m:HasChanged>true</m:HasChanged>
  <m:PictureData>AQID</m:PictureData>
  <m:ContentType>image/png</m:ContentType>
</m:GetUserPhotoResponse>''';

    test('sends a quoted If-None-Match and reads ETag and Expires', () async {
      final http = await _HeaderServer.start(
        headers: {
          'ETag': '"etag-123"',
          'Expires': 'Wed, 02 Dec 2026 10:30:00 GMT',
        },
        body: soapEnvelope(photoBody),
      );
      addTearDown(http.close);

      final response =
          await (GetUserPhotoRequest(http.service())
                ..EmailAddress = 'sadie@contoso.com'
                ..UserPhotoSize = UserPhotoSize.HR96x96
                ..EntityTag = 'etag-122')
              .Execute();

      expect(http.requestHeaders!.value('If-None-Match'), '"etag-122"');
      expect(response.Results.Status, GetUserPhotoStatus.PhotoReturned);
      expect(response.Results.Photo, [1, 2, 3]);
      expect(response.Results.ContentType, 'image/png');
      expect(response.Results.EntityTag, 'etag-123');
      expect(response.Results.Expires, DateTime.utc(2026, 12, 2, 10, 30));
    });

    test('does not double-quote an already quoted entity tag', () async {
      final http = await _HeaderServer.start(body: soapEnvelope(photoBody));
      addTearDown(http.close);

      final response =
          await (GetUserPhotoRequest(http.service())
                ..EmailAddress = 'sadie@contoso.com'
                ..UserPhotoSize = UserPhotoSize.HR96x96
                ..EntityTag = '"abc"')
              .Execute();
      expect(http.requestHeaders!.value('If-None-Match'), '"abc"');
      expect(response.Results.EntityTag, isNull);
      expect(response.Results.Expires, isNull);
    });

    test('maps HTTP 404 to PhotoOrUserNotFound', () async {
      final http = await _HeaderServer.start(status: 404);
      addTearDown(http.close);

      final response =
          await (GetUserPhotoRequest(http.service())
                ..EmailAddress = 'nobody@contoso.com'
                ..UserPhotoSize = UserPhotoSize.HR48x48)
              .Execute();
      expect(response.Results.Status, GetUserPhotoStatus.PhotoOrUserNotFound);
      expect(response.Results.Photo, isNull);
    });

    test('reports a missing photo when HasChanged is true', () async {
      server.nextResponse = soapEnvelope('''
<m:GetUserPhotoResponse ResponseClass="Success">
  <m:ResponseCode>NoError</m:ResponseCode>
  <m:HasChanged>true</m:HasChanged>
  <m:PictureData/>
</m:GetUserPhotoResponse>''');
      final response =
          await (GetUserPhotoRequest(server.service())
                ..EmailAddress = 'sadie@contoso.com'
                ..UserPhotoSize = UserPhotoSize.HR48x48)
              .Execute();
      expect(response.Results.Status, GetUserPhotoStatus.PhotoOrUserNotFound);
    });
  });

  group('SetUserPhoto', () {
    test('writes email and base64 content', () async {
      server.nextResponse = soapEnvelope('''
<m:SetUserPhotoResponse ResponseClass="Success">
  <m:ResponseCode>NoError</m:ResponseCode>
</m:SetUserPhotoResponse>''');
      final photo = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0, 1, 2]);
      final response =
          await (SetUserPhotoRequest(
                  server.service(ExchangeVersion.Exchange2016),
                )
                ..EmailAddress = 'sadie@contoso.com'
                ..Photo = photo)
              .Execute();

      final body = elements(server.lastRequest, 'SetUserPhoto').single;
      expect(body.namespaceUri, ewsMessagesNs);
      final children = body.childElements.toList();
      expect(children.map((e) => e.localName), ['Email', 'Content']);
      expect(children.every((e) => e.namespaceUri == ewsMessagesNs), isTrue);
      expect(children[0].innerText, 'sadie@contoso.com');
      expect(base64.decode(children[1].innerText), photo);
      expect(response.Result, ServiceResult.Success);
    });

    test('requires a photo', () async {
      final request = SetUserPhotoRequest(
        server.service(ExchangeVersion.Exchange2016),
      )..EmailAddress = 'sadie@contoso.com';
      expect(request.Execute(), throwsA(isA<ServiceLocalException>()));
    });
  });

  group('GetServerTimeZones', () {
    test('writes ids and parses time zone definitions', () async {
      server.nextResponse = soapEnvelope('''
<m:GetServerTimeZonesResponse>
  <m:ResponseMessages>
    <m:GetServerTimeZonesResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:TimeZoneDefinitions>
        <t:TimeZoneDefinition Name="(UTC-08:00) Pacific Time (US &amp; Canada)" Id="Pacific Standard Time">
          <t:Periods>
            <t:Period Bias="PT8H" Name="Standard" Id="trule:Microsoft/Registry/Pacific Standard Time/2007-Standard"/>
            <t:Period Bias="PT7H" Name="Daylight" Id="trule:Microsoft/Registry/Pacific Standard Time/2007-Daylight"/>
          </t:Periods>
          <t:TransitionsGroups>
            <t:TransitionsGroup Id="0">
              <t:RecurringDayTransition>
                <t:To Kind="Period">trule:Microsoft/Registry/Pacific Standard Time/2007-Daylight</t:To>
                <t:TimeOffset>PT2H</t:TimeOffset>
                <t:Month>3</t:Month>
                <t:DayOfWeek>Sunday</t:DayOfWeek>
                <t:Occurrence>2</t:Occurrence>
              </t:RecurringDayTransition>
              <t:RecurringDayTransition>
                <t:To Kind="Period">trule:Microsoft/Registry/Pacific Standard Time/2007-Standard</t:To>
                <t:TimeOffset>PT2H</t:TimeOffset>
                <t:Month>11</t:Month>
                <t:DayOfWeek>Sunday</t:DayOfWeek>
                <t:Occurrence>1</t:Occurrence>
              </t:RecurringDayTransition>
            </t:TransitionsGroup>
          </t:TransitionsGroups>
          <t:Transitions>
            <t:Transition>
              <t:To Kind="Group">0</t:To>
            </t:Transition>
          </t:Transitions>
        </t:TimeZoneDefinition>
        <t:TimeZoneDefinition Name="(UTC) Coordinated Universal Time" Id="UTC">
          <t:Periods>
            <t:Period Bias="PT0H" Name="Standard" Id="trule:Microsoft/Registry/UTC/1-Standard"/>
          </t:Periods>
          <t:TransitionsGroups>
            <t:TransitionsGroup Id="0">
              <t:Transition>
                <t:To Kind="Period">trule:Microsoft/Registry/UTC/1-Standard</t:To>
              </t:Transition>
            </t:TransitionsGroup>
          </t:TransitionsGroups>
          <t:Transitions>
            <t:Transition>
              <t:To Kind="Group">0</t:To>
            </t:Transition>
          </t:Transitions>
        </t:TimeZoneDefinition>
      </m:TimeZoneDefinitions>
    </m:GetServerTimeZonesResponseMessage>
  </m:ResponseMessages>
</m:GetServerTimeZonesResponse>''');

      final request = GetServerTimeZonesRequest(server.service())
        ..Ids = ['Pacific Standard Time', 'UTC'];
      final responses = await request.Execute();

      final body = elements(server.lastRequest, 'GetServerTimeZones').single;
      expect(body.namespaceUri, ewsMessagesNs);
      final ids = body.childElements.single;
      expect(ids.localName, 'Ids');
      expect(ids.namespaceUri, ewsMessagesNs);
      expect(ids.childElements.map((e) => e.localName), ['Id', 'Id']);
      expect(
        ids.childElements.every((e) => e.namespaceUri == ewsTypesNs),
        isTrue,
      );
      expect(ids.childElements.map((e) => e.innerText), [
        'Pacific Standard Time',
        'UTC',
      ]);

      final zones = responses[0].TimeZones;
      expect(zones.map((z) => z.Id), ['Pacific Standard Time', 'UTC']);
      expect(zones[0].Name, '(UTC-08:00) Pacific Time (US & Canada)');
      expect(zones[0].Periods, hasLength(2));
      expect(zones[0].TransitionGroups['0']!.Transitions, hasLength(2));
      expect(zones[1].Periods, hasLength(1));
    });

    test('omits Ids when none are given and handles an empty list', () async {
      server.nextResponse = soapEnvelope('''
<m:GetServerTimeZonesResponse>
  <m:ResponseMessages>
    <m:GetServerTimeZonesResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:TimeZoneDefinitions/>
    </m:GetServerTimeZonesResponseMessage>
  </m:ResponseMessages>
</m:GetServerTimeZonesResponse>''');
      final responses = await GetServerTimeZonesRequest(server.service())
          .Execute();
      final body = elements(server.lastRequest, 'GetServerTimeZones').single;
      expect(body.childElements, isEmpty);
      expect(responses[0].TimeZones, isEmpty);
    });
  });

  group('Validation', () {
    test('ConvertId requires at least one id', () async {
      final request = ConvertIdRequest(
        server.service(),
        ServiceErrorHandling.ThrowOnError,
      );
      await expectLater(request.Execute(), throwsA(anything));
      expect(server.requests, isEmpty);
    });

    test('MobilePhone requires a phone number', () {
      expect(
        () => MobilePhone.withNumber('Sadie', '').Validate(),
        throwsA(isA<ServiceValidationException>()),
      );
      MobilePhone.withNumber('Sadie', '+1 555 0100').Validate();
    });

    test('AlternateId requires a mailbox', () {
      expect(() => AlternateId().Validate(), throwsA(anything));
      expect(AlternateId().Format, IdFormat.EwsLegacyId);
    });
  });

  group('SOAP header', () {
    const roomListsResponse = '''
<m:GetRoomListsResponse ResponseClass="Success">
  <m:ResponseCode>NoError</m:ResponseCode>
  <m:RoomLists/>
</m:GetRoomListsResponse>''';

    test('emits ExchangeImpersonation for an impersonated user', () async {
      server.nextResponse = soapEnvelope(roomListsResponse);
      final service = server.service()
        ..ImpersonatedUserId = ImpersonatedUserId.withId(
          ConnectingIdType.SmtpAddress,
          'boss@contoso.com',
        );

      await GetRoomListsRequest(service).Execute();

      final header = _header(server.lastRequest);
      final impersonation = header.childElements
          .where((e) => e.localName == 'ExchangeImpersonation')
          .single;
      expect(impersonation.namespaceUri, ewsTypesNs);
      final sid = impersonation.childElements.single;
      expect(sid.localName, 'ConnectingSID');
      expect(sid.namespaceUri, ewsTypesNs);
      final id = sid.childElements.single;
      expect(id.localName, 'SmtpAddress');
      expect(id.namespaceUri, ewsTypesNs);
      expect(id.innerText, 'boss@contoso.com');
      expect(elements(header, 'OpenAsAdminOrSystemService'), isEmpty);
    });

    test('uses PrimarySmtpAddress against Exchange 2007 SP1', () async {
      server.nextResponse = _convertIdResponse();
      final service = server.service(ExchangeVersion.Exchange2007_SP1)
        ..ImpersonatedUserId = ImpersonatedUserId.withId(
          ConnectingIdType.SmtpAddress,
          'boss@contoso.com',
        );
      final request = ConvertIdRequest(
        service,
        ServiceErrorHandling.ReturnErrors,
      );
      request.Ids.add(AlternateId.withFormat(IdFormat.EwsId, 'A', 'a@b.c'));
      request.Ids.add(AlternateId.withFormat(IdFormat.EwsId, 'B', 'a@b.c'));
      await request.Execute();

      final sid = elements(_header(server.lastRequest), 'ConnectingSID').single;
      expect(sid.childElements.single.localName, 'PrimarySmtpAddress');
    });

    test('emits OpenAsAdminOrSystemService for a privileged user', () async {
      server.nextResponse = soapEnvelope(roomListsResponse);
      final service = server.service()
        ..PrivilegedUserId = (PrivilegedUserId.withId(
          PrivilegedLogonType.SystemService,
          ConnectingIdType.PrincipalName,
          'svc@contoso.com',
        )..BudgetType = PrivilegedUserIdBudgetType.Unthrottled);

      await GetRoomListsRequest(service).Execute();

      final open = elements(
        _header(server.lastRequest),
        'OpenAsAdminOrSystemService',
      ).single;
      expect(open.namespaceUri, ewsTypesNs);
      expect(open.getAttribute('LogonType'), 'SystemService');
      expect(open.getAttribute('BudgetType'), '2');
      final id = elements(open, 'PrincipalName').single;
      expect(id.innerText, 'svc@contoso.com');
    });

    test('emits DateTimePrecision when not Default', () async {
      server.nextResponse = soapEnvelope(roomListsResponse);
      final service = server.service()
        ..DateTimePrecision = DateTimePrecision.Milliseconds;
      await GetRoomListsRequest(service).Execute();
      final precision = elements(
        _header(server.lastRequest),
        'DateTimePrecision',
      ).single;
      expect(precision.namespaceUri, ewsTypesNs);
      expect(precision.innerText, 'Milliseconds');
    });

    test('omits BudgetType before Exchange 2013', () async {
      server.nextResponse = soapEnvelope(roomListsResponse);
      final service = server.service(ExchangeVersion.Exchange2010_SP2)
        ..PrivilegedUserId = (PrivilegedUserId()
          ..Id = 'admin@contoso.com'
          ..IdType = ConnectingIdType.SmtpAddress
          ..BudgetType = PrivilegedUserIdBudgetType.Unthrottled);
      await GetRoomListsRequest(service).Execute();
      final open = elements(
        _header(server.lastRequest),
        'OpenAsAdminOrSystemService',
      ).single;
      expect(open.getAttribute('LogonType'), 'Admin');
      expect(open.getAttribute('BudgetType'), isNull);
      expect(
        elements(open, 'SmtpAddress').single.innerText,
        'admin@contoso.com',
      );
    });

    test('impersonation defaults to PrincipalName', () async {
      server.nextResponse = soapEnvelope(roomListsResponse);
      final service = server.service()
        ..ImpersonatedUserId = (ImpersonatedUserId()..Id = 'user@contoso');
      await GetRoomListsRequest(service).Execute();
      final sid = elements(_header(server.lastRequest), 'ConnectingSID').single;
      expect(sid.childElements.single.localName, 'PrincipalName');
    });

    test('emits ManagementRole', () async {
      server.nextResponse = soapEnvelope(roomListsResponse);
      final service = server.service()
        ..ManagementRoles = ManagementRoles.withRoles(
          ['MailboxSearch'],
          ['ApplicationImpersonation', 'UserApplication'],
        );

      await GetRoomListsRequest(service).Execute();

      final role = elements(
        _header(server.lastRequest),
        'ManagementRole',
      ).single;
      expect(role.namespaceUri, ewsTypesNs);
      expect(
        elements(
          elements(role, 'UserRoles').single,
          'Role',
        ).map((e) => e.innerText),
        ['MailboxSearch'],
      );
      expect(
        elements(
          elements(role, 'ApplicationRoles').single,
          'Role',
        ).map((e) => e.innerText),
        ['ApplicationImpersonation', 'UserApplication'],
      );
    });

    test('rejects both impersonated and privileged users', () async {
      final service = server.service()
        ..ImpersonatedUserId = ImpersonatedUserId.withId(
          ConnectingIdType.SmtpAddress,
          'boss@contoso.com',
        )
        ..PrivilegedUserId = PrivilegedUserId.withId(
          PrivilegedLogonType.Admin,
          ConnectingIdType.SmtpAddress,
          'admin@contoso.com',
        );
      expect(
        GetRoomListsRequest(service).Execute(),
        throwsA(isA<ServiceLocalException>()),
      );
    });

    test('omits impersonation headers by default', () async {
      server.nextResponse = soapEnvelope(roomListsResponse);
      await GetRoomListsRequest(server.service()).Execute();
      final header = _header(server.lastRequest);
      expect(elements(header, 'ExchangeImpersonation'), isEmpty);
      expect(elements(header, 'DateTimePrecision'), isEmpty);
    });
  });
}
