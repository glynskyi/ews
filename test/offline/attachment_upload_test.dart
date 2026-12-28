import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:ews/Exceptions/ArgumentNullException.dart';
import 'package:ews/ews.dart';
import 'package:test/test.dart';
import 'package:xml/xml.dart';

import '_fake_ews_server.dart';

String _draftResponse([List<String> attachmentIds = const []]) {
  final attachments = attachmentIds.isEmpty
      ? ''
      : '<t:Attachments>${attachmentIds.map(_fileAttachment).join()}</t:Attachments>';
  return soapEnvelope('''
<m:CreateItemResponse>
  <m:ResponseMessages>
    <m:CreateItemResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Items>
        <t:Message>
          <t:ItemId Id="draft" ChangeKey="ck1"/>
          $attachments
        </t:Message>
      </m:Items>
    </m:CreateItemResponseMessage>
  </m:ResponseMessages>
</m:CreateItemResponse>''');
}

String _fileAttachment(String id) =>
    '<t:FileAttachment><t:AttachmentId Id="$id"/></t:FileAttachment>';

Future<File> _tempFile() async {
  final dir = await Directory.systemTemp.createTemp('ews-upload-');
  addTearDown(() => dir.delete(recursive: true));
  return File('${dir.path}/daily #1 & café.bin');
}

class _Trace implements ITraceListener {
  final requests = <String>[];

  @override
  void Trace(String traceType, String traceMessage) =>
      requests.add(traceMessage);
}

void main() {
  late FakeEwsServer server;

  setUp(() async {
    server = await FakeEwsServer.start();
    addTearDown(server.close);
  });

  test(
    'Save encodes uneven stream chunks as a single file alongside bytes',
    () async {
      server.nextResponse = _draftResponse(['stream', 'bytes']);
      final message = EmailMessage(server.service());
      var reads = 0;
      Stream<List<int>> chunks() async* {
        reads++;
        yield [0xff];
        yield [];
        yield Uint8List.fromList([0, 1, 2, 3]);
        yield [4, 5];
      }

      final streamed = message.Attachments.AddFileAttachmentWithStream(
        'a & b.bin',
        chunks(),
      );
      final bytes = message.Attachments.AddFileAttachmentWithContent(
        'plain.txt',
        utf8.encode('hello'),
      );
      expect(reads, 0);
      await message.Save();

      expect(reads, 1);
      expect(server.requests, hasLength(1));
      final files = elements(server.lastRequest, 'FileAttachment');
      expect(files, hasLength(2));
      expect(elements(files.first, 'Name').single.innerText, 'a & b.bin');
      expect(
        elements(files.first, 'Content').single.innerText,
        base64Encode([255, 0, 1, 2, 3, 4, 5]),
      );
      expect(elements(files.last, 'Content').single.innerText, 'aGVsbG8=');
      expect(streamed.Id, 'stream');
      expect(streamed.ContentStream, isNull);
      expect(bytes.Id, 'bytes');
      expect(message.HasUnprocessedAttachmentChanges(), isFalse);
    },
  );

  test(
    'SendAndSaveCopy reads local files at send time and omits their paths',
    () async {
      server.responses.addAll([
        _draftResponse(['default', 'renamed']),
        soapEnvelope('''
<m:SendItemResponse>
  <m:ResponseMessages>
    <m:SendItemResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
    </m:SendItemResponseMessage>
  </m:ResponseMessages>
</m:SendItemResponse>'''),
      ]);
      final file = await _tempFile();
      final message = EmailMessage(server.service())
        ..ToRecipients.Add(EmailAddress(smtpAddress: 'user@example.com'));
      final attachment = message.Attachments.AddFileAttachment(file.path);
      message.Attachments.AddFileAttachment(file.path, name: 'copy.bin');
      expect(attachment.FileName, file.path);
      final content = Uint8List.fromList(List.generate(70001, (i) => i % 256));
      await file.writeAsBytes(content);
      await message.SendAndSaveCopy();

      expect(server.requests, hasLength(2));
      final create = XmlDocument.parse(server.requests.first);
      expect(server.requests.first, isNot(contains(file.parent.path)));
      expect(elements(create, 'Name').map((e) => e.innerText), [
        'daily #1 & café.bin',
        'copy.bin',
      ]);
      expect(elements(create, 'Content').map((e) => e.innerText), [
        base64Encode(content),
        base64Encode(content),
      ]);
      expect(attachment.Content, isNull);
      expect(elements(server.lastRequest, 'SendItem'), hasLength(1));
      expect(
        elements(server.lastRequest, 'ItemId').single.getAttribute('Id'),
        'draft',
      );
    },
  );

  test(
    'Exchange 2007 uploads an empty stream separately with tracing enabled',
    () async {
      server.responses.addAll([
        _draftResponse(),
        soapEnvelope('''
<m:CreateAttachmentResponse>
  <m:ResponseMessages>
    <m:CreateAttachmentResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Attachments>
        <t:FileAttachment>
          <t:AttachmentId Id="empty" RootItemId="draft" RootItemChangeKey="ck2"/>
        </t:FileAttachment>
      </m:Attachments>
    </m:CreateAttachmentResponseMessage>
  </m:ResponseMessages>
</m:CreateAttachmentResponse>'''),
      ]);
      final trace = _Trace();
      final service = server.service(ExchangeVersion.Exchange2007_SP1)
        ..TraceFlags = [TraceFlags.EwsRequest]
        ..TraceListener = trace
        ..TraceEnabled = true;
      final message = EmailMessage(service);
      final attachment = message.Attachments.AddFileAttachmentWithStream(
        'empty.bin',
        const Stream<List<int>>.empty(),
      );
      await message.Save();

      expect(server.requests, hasLength(2));
      expect(server.requests.first, isNot(contains('FileAttachment')));
      final create = server.lastRequest;
      expect(
        elements(create, 'ParentItemId').single.getAttribute('Id'),
        'draft',
      );
      expect(elements(create, 'Content').single.innerText, isEmpty);
      expect(trace.requests.last, contains('empty.bin'));
      expect(attachment.Id, 'empty');
      expect(attachment.ContentStream, isNull);
      expect(message.Id!.ChangeKey, 'ck2');
    },
  );

  test(
    'a failed source prevents submission and can be replaced for retry',
    () async {
      server.nextResponse = _draftResponse(['first', 'second']);
      final message = EmailMessage(server.service());
      final error = StateError('read failed');
      Stream<List<int>> failing() async* {
        yield [1];
        throw error;
      }

      message.Attachments.AddFileAttachmentWithStream(
        'first',
        Stream.value([1, 2]),
      );
      final broken = message.Attachments.AddFileAttachmentWithStream(
        'second',
        failing(),
      );
      await expectLater(message.Save(), throwsA(same(error)));
      expect(server.requests, isEmpty);
      expect(message.IsNew, isTrue);

      broken.ContentStream = Stream.value([3, 4]);
      await message.Save();
      expect(elements(server.lastRequest, 'Content').map((e) => e.innerText), [
        'AQI=',
        'AwQ=',
      ]);
    },
  );

  test(
    'a server error leaves a single-subscription stream ready for retry',
    () async {
      server.responses.addAll([
        soapEnvelope('''
<m:CreateItemResponse>
  <m:ResponseMessages>
    <m:CreateItemResponseMessage ResponseClass="Error">
      <m:MessageText>Unable to save draft.</m:MessageText>
      <m:ResponseCode>ErrorInternalServerError</m:ResponseCode>
      <m:DescriptiveLinkKey>0</m:DescriptiveLinkKey>
      <m:Items/>
    </m:CreateItemResponseMessage>
  </m:ResponseMessages>
</m:CreateItemResponse>'''),
        _draftResponse(['file']),
      ]);
      final message = EmailMessage(server.service());
      final attachment = message.Attachments.AddFileAttachmentWithStream(
        'report',
        Stream<List<int>>.value([1, 2, 3]),
      );
      await expectLater(
        message.Save(),
        throwsA(isA<ServiceResponseException>()),
      );
      expect(attachment.IsNew, isTrue);
      await message.Save();

      expect(server.requests, hasLength(2));
      for (final request in server.requests) {
        expect(
          elements(XmlDocument.parse(request), 'Content').single.innerText,
          'AQID',
        );
      }
      expect(attachment.Id, 'file');
      expect(attachment.ContentStream, isNull);
    },
  );

  test(
    'missing files preserve the IO error and are reopened on retry',
    () async {
      server.nextResponse = _draftResponse(['file']);
      final message = EmailMessage(server.service());
      final file = await _tempFile();
      message.Attachments.AddFileAttachment(file.path);
      await expectLater(
        message.Save(),
        throwsA(
          isA<ServiceRequestException>().having(
            (e) => e.innerException,
            'cause',
            isA<FileSystemException>(),
          ),
        ),
      );
      expect(server.requests, isEmpty);
      await file.writeAsBytes([255]);
      await message.Save();
      expect(elements(server.lastRequest, 'Content').single.innerText, '/w==');
    },
  );

  test('invalid paths and names leave the collection unchanged', () {
    final attachments = EmailMessage(server.service()).Attachments;
    expect(
      () => attachments.AddFileAttachment(''),
      throwsA(isA<ArgumentNullException>()),
    );
    expect(
      () => attachments.AddFileAttachment('test.bin', name: ''),
      throwsA(isA<ArgumentNullException>()),
    );
    expect(attachments, isEmpty);
  });
}
