import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:ews/Exceptions/ArgumentNullException.dart';
import 'package:ews/Exceptions/ServiceXmlDeserializationException.dart';
import 'package:ews/Interfaces/IFileAttachmentContentHandler.dart';
import 'package:ews/ews.dart';
import 'package:ews/misc/Std/MemoryStream.dart';
import 'package:test/test.dart';

import '_fake_ews_server.dart';

String _file(String content, {String id = 'file'}) =>
    '''
<m:GetAttachmentResponseMessage ResponseClass="Success">
  <m:ResponseCode>NoError</m:ResponseCode>
  <m:Attachments>
    <t:FileAttachment>
      <t:AttachmentId Id="$id"/>
      <t:Name>report.bin</t:Name>
      $content
      <t:IsContactPhoto>false</t:IsContactPhoto>
    </t:FileAttachment>
  </m:Attachments>
</m:GetAttachmentResponseMessage>''';

String _response(String messages) => soapEnvelope('''
<m:GetAttachmentResponse>
  <m:ResponseMessages>$messages</m:ResponseMessages>
</m:GetAttachmentResponse>''');

Future<File> _destination() async {
  final dir = await Directory.systemTemp.createTemp('ews-download-');
  addTearDown(() => dir.delete(recursive: true));
  return File('${dir.path}/local #1 & café.bin');
}

class _ByteSink implements Sink<Uint8List> {
  final bytes = <int>[];
  final firstWrite = Completer<void>();
  bool closed = false;

  @override
  void add(Uint8List data) {
    if (closed) throw StateError('closed sink');
    bytes.addAll(data);
    if (data.isNotEmpty && !firstWrite.isCompleted) firstWrite.complete();
  }

  @override
  void close() => closed = true;
}

class _LegacyHandler extends StreamView<Int8List>
    implements IFileAttachmentContentHandler, Sink<List<int>> {
  _LegacyHandler() : super(const Stream.empty());

  final bytes = <int>[];

  @override
  Stream<Int8List> GetOutputStream(String? attachmentId) => this;

  @override
  void add(List<int> data) => bytes.addAll(data);

  @override
  void close() => fail('The handler owns the stream');
}

void main() {
  late FakeEwsServer server;
  late ExchangeService service;
  late FileAttachment attachment;

  setUp(() async {
    server = await FakeEwsServer.start();
    addTearDown(server.close);
    service = server.service();
    attachment = FileAttachment.withExchangeService(service)..Id = 'file';
  });

  test(
    'LoadWithStream writes to a writable stream and updates metadata',
    () async {
      server.nextResponse = _response(
        _file('<t:Content>AAE\r\n C/w==</t:Content>'),
      );
      final destination = MemoryStream();
      await attachment.LoadWithStream(destination);
      expect(destination.AllElements, [0, 1, 2, 255]);
      expect(attachment.Content, isNull);
      expect(attachment.Name, 'report.bin');
      expect(
        elements(server.lastRequest, 'AttachmentId').single.getAttribute('Id'),
        'file',
      );
    },
  );

  test('a bound message downloads a file to a caller-selected path', () async {
    final file = await _destination();
    await file.writeAsString('old');
    final data = Uint8List.fromList(List.generate(70003, (i) => i % 256));
    server.responses.addAll([
      soapEnvelope('''
<m:GetItemResponse>
  <m:ResponseMessages>
    <m:GetItemResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Items>
        <t:Message>
          <t:ItemId Id="message" ChangeKey="ck"/>
          <t:Attachments>
            <t:FileAttachment>
              <t:AttachmentId Id="file"/>
              <t:Name>report.bin</t:Name>
            </t:FileAttachment>
          </t:Attachments>
        </t:Message>
      </m:Items>
    </m:GetItemResponseMessage>
  </m:ResponseMessages>
</m:GetItemResponse>'''),
      _response(_file('<t:Content>${base64Encode(data)}</t:Content>')),
    ]);
    final message = await EmailMessage.Bind(
      service,
      ItemId.withUniqueId('message'),
      PropertySet.fromPropertyDefinitions([ItemSchema.Attachments]),
    );
    final found = message.Attachments.whereType<FileAttachment>().single;
    await found.LoadWithFileName(file.path);

    expect(await file.readAsBytes(), data);
    expect(found.Content, isNull);
    expect(found.FileName, file.path);
    expect(found.Name, 'report.bin');
    expect(found.Owner, same(message));
    expect(server.requests, hasLength(2));
    expect(server.requests.last, isNot(contains(file.path)));
    expect((await file.parent.list().toList()).single.path, file.path);
  });

  test(
    'bytes arrive before the last HTTP chunk and split entities decode',
    () async {
      final endpoint = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => endpoint.close(force: true));
      service.Url = Uri.parse('http://127.0.0.1:${endpoint.port}/ews');
      final sink = _ByteSink();
      final parts = _response(_file('<t:Content>AAECA&#1|0;wQ=</t:Content>'))
          .split('|');
      Future<void> respond() async {
        final request = await endpoint.first;
        await request.drain<void>();
        final response = request.response
          ..bufferOutput = false
          ..write(parts.first);
        try {
          await response.flush();
          await sink.firstWrite.future.timeout(const Duration(seconds: 5));
          expect(sink.bytes, [0, 1, 2]);
        } finally {
          response.write(parts.last);
          await response.close();
        }
      }

      await Future.wait([respond(), attachment.LoadWithSink(sink)]);
      expect(sink.bytes, [0, 1, 2, 3, 4]);
      expect(sink.closed, isFalse);
      expect(attachment.Content, isNull);
    },
  );

  test('flushes a caller-owned IOSink and leaves it open', () async {
    server.nextResponse = _response(_file('<t:Content>AAH/</t:Content>'));
    final file = await _destination();
    final sink = file.openWrite();
    try {
      await attachment.LoadWithSink(sink);
      expect(await file.readAsBytes(), [0, 1, 255]);
      server.nextResponse = _response(_file('<t:Content>!</t:Content>'));
      await expectLater(attachment.LoadWithSink(sink), throwsFormatException);
      sink.add([42]);
    } finally {
      await sink.close();
    }
    expect(await file.readAsBytes(), [0, 1, 255, 42]);
  });

  test('empty elements replace the file with a zero-byte download', () async {
    final file = await _destination();
    for (final content in ['<t:Content/>', '<t:Content></t:Content>']) {
      await file.writeAsString('old');
      server.nextResponse = _response(_file(content));
      await attachment.LoadWithFileName(file.path);
      expect(await file.length(), 0);
    }
  });

  test('a failed rename cleans up and preserves the previous path', () async {
    final file = await _destination();
    server.nextResponse = _response(_file('<t:Content>AA==</t:Content>'));
    await attachment.LoadWithFileName(file.path);
    final directory = await file.parent.createTemp('existing-');
    await expectLater(
      attachment.LoadWithFileName(directory.path),
      throwsA(isA<FileSystemException>()),
    );
    expect(await directory.exists(), isTrue);
    expect(await file.parent.list().length, 2);
    expect(attachment.FileName, file.path);
    await attachment.Load();
    expect(attachment.Content, [0]);
    expect(attachment.FileName, isNull);
  });

  test(
    'a failed download keeps the previous file and in-memory content',
    () async {
      final file = await _destination();
      await file.writeAsString('original');
      server.nextResponse = _response(_file('<t:Content>BAU=</t:Content>'));
      await attachment.Load();
      final good = _response(_file('<t:Content>AQID</t:Content>'));
      final badResponses = <String, Matcher>{
        _response('''
<m:GetAttachmentResponseMessage ResponseClass="Error">
  <m:MessageText>Attachment is missing</m:MessageText>
  <m:ResponseCode>ErrorInvalidAttachmentId</m:ResponseCode>
  <m:DescriptiveLinkKey>0</m:DescriptiveLinkKey>
</m:GetAttachmentResponseMessage>'''): isA<ServiceResponseException>(),
        _response(_file('')): isA<ServiceXmlDeserializationException>(),
        _response(_file('<t:Content/> <t:Content/>')):
            isA<ServiceXmlDeserializationException>(),
        _response(_file('<t:Content>AQID!</t:Content>')):
            isA<FormatException>(),
        _response(_file('<t:Content>AQ</t:Content>')): isA<FormatException>(),
        good.substring(0, good.indexOf('</s:Body>')):
            isA<ServiceXmlDeserializationException>(),
      };
      for (final response in badResponses.entries) {
        server.nextResponse = response.key;
        await expectLater(
          attachment.LoadWithFileName(file.path),
          throwsA(response.value),
        );
        expect(await file.readAsString(), 'original');
        expect((await file.parent.list().toList()).single.path, file.path);
        expect(attachment.Content, [4, 5]);
        expect(attachment.FileName, isNull);
      }
      server.nextResponse = good;
      await attachment.LoadWithFileName(file.path);
      expect(await file.readAsBytes(), [1, 2, 3]);
      expect(attachment.Content, isNull);
    },
  );

  test(
    'routes batch downloads by ID and falls back to in-memory loading',
    () async {
      final sink = _ByteSink();
      final ids = <String?>[];
      service.FileAttachmentSinkProvider = (id) {
        ids.add(id);
        return id == 'first' ? sink : null;
      };
      server.nextResponse = _response(
        _file('<t:Content>AP8=</t:Content>', id: 'first') +
            _file('<t:Content>BAU=</t:Content>', id: 'second'),
      );
      final results = await service.GetAttachmentsWithIds(
        ['first', 'second'],
        null,
        null,
      );
      expect(ids, ['first', 'second']);
      expect(sink.bytes, [0, 255]);
      expect(sink.closed, isFalse);
      expect((results[0].Attachment as FileAttachment).Content, isNull);
      expect((results[1].Attachment as FileAttachment).Content, [4, 5]);
    },
  );

  test('supports a writable legacy handler when no sink is selected', () async {
    final handler = _LegacyHandler();
    service
      ..FileAttachmentContentHandler = handler
      ..FileAttachmentSinkProvider = (_) => null;
    server.nextResponse = _response(_file('<t:Content>/wA=</t:Content>'));
    await attachment.Load();
    expect(handler.bytes, [255, 0]);
    expect(attachment.Content, isNull);
  });

  test('simultaneous downloads have separate destinations and bypass the service sink', () async {
    service.FileAttachmentSinkProvider = (_) => fail('unexpected fallback');
    server.responses.addAll([
      _response(_file('<t:Content>AQ==</t:Content>')),
      _response(_file('<t:Content>Ag==</t:Content>')),
    ]);
    final first = _ByteSink();
    final second = _ByteSink();
    await Future.wait([
      attachment.LoadWithSink(first),
      attachment.LoadWithSink(second),
    ]);
    expect([first.bytes.single, second.bytes.single], unorderedEquals([1, 2]));
  });

  test('a failed sink does not capture subsequent in-memory loads', () async {
    server.nextResponse = _response(_file('<t:Content>AAH/</t:Content>'));
    await expectLater(
      attachment.LoadWithSink(_ByteSink()..close()),
      throwsStateError,
    );
    await attachment.Load();
    expect(attachment.Content, [0, 1, 255]);
  });

  test('invalid downloads fail before contacting Exchange', () async {
    await expectLater(
      attachment.LoadWithStream(const Stream<Uint8List>.empty()),
      throwsArgumentError,
    );
    await expectLater(
      attachment.LoadWithFileName(''),
      throwsA(isA<ArgumentNullException>()),
    );
    attachment.Id = null;
    await expectLater(
      attachment.LoadWithSink(_ByteSink()),
      throwsA(isA<ArgumentNullException>()),
    );
    expect(server.requests, isEmpty);
  });
}
