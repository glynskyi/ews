import 'dart:typed_data';

import 'package:ews/ComplexProperties/GroupMember.dart';
import 'package:ews/ComplexProperties/GroupMemberCollection.dart';
import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/EwsUtilities.dart';
import 'package:ews/Exceptions/ServiceValidationException.dart';
import 'package:ews/Xml/XmlReader.dart';
import 'package:ews/ews.dart';
import 'package:ews/misc/OutParam.dart';
import 'package:ews/misc/Std/EnumToString.dart';
import 'package:ews/misc/Std/MemoryStream.dart';
import 'package:test/test.dart';

void main() {
  test('enum indexes preserve case, unknown values and EWS aliases', () {
    for (final error in ServiceError.values) {
      expect(EwsUtilities.Parse<ServiceError>(error.name), error);
    }
    expect(EwsUtilities.Parse<ServiceError>('noerror'), isNull);
    expect(EwsUtilities.Parse<ServiceError>('UnknownServerErrorCode'), isNull);
    expect(EwsUtilities.Parse<ServiceError>(null), isNull);
    expect(
      EwsUtilities.Parse<MailboxType>('PublicDL'),
      MailboxType.PublicGroup,
    );
    expect(
      EwsUtilities.Parse<MailboxType>('PrivateDL'),
      MailboxType.ContactGroup,
    );
    expect(EwsUtilities.Parse<MailboxType>('PublicGroup'), isNull);
    expect(EwsUtilities.Parse<MailboxType>(null), isNull);
  });

  test('enum lookup on a caller-supplied list requires a unique match', () {
    final values = [Importance.High, Importance.High, Importance.Low];
    expect(EnumToString.fromString(values, 'High'), isNull);
    expect(EnumToString.fromString(values, 'Low'), Importance.Low);
    expect(EnumToString.fromString(values, 'Normal'), isNull);
  });

  test('item lookups stop at the first exact runtime type', () {
    final service = ExchangeService.withVersion(
      ExchangeVersion.Exchange2013_SP1,
    );
    final message = EmailMessage(service);
    final item = Item(service);
    Iterable<Item> items() sync* {
      yield message;
      yield item;
      fail('lookup continued after finding the requested item');
    }

    expect(EwsUtilities.FindFirstItemOfType<Item>(items()), same(item));
    expect(EwsUtilities.FindFirstItemOfType<Contact>([message]), isNull);
  });

  test('folder permission edits select the matching preset or Custom', () {
    final permission = FolderPermission.withSmtpAddress(
      'alex@example.com',
      FolderPermissionLevel.Contributor,
    );
    final permissions = FolderPermissionCollection(null)..Add(permission);
    permission.IsFolderVisible = false;
    expect(permission.PermissionLevel, FolderPermissionLevel.Custom);
    permission.CanCreateItems = false;
    expect(permission.PermissionLevel, FolderPermissionLevel.None);
    permissions.Validate();
  });

  test('contact photo handling skips item attachments and unrelated files', () async {
    final service = ExchangeService.withVersion(
      ExchangeVersion.Exchange2013_SP1,
    );
    final contact = Contact(service);
    const xml =
        '<t:Contact xmlns:t="http://schemas.microsoft.com/exchange/services/2006/types"></t:Contact>';
    final reader = EwsServiceXmlReader(XmlReader(Stream.value(xml)), service);
    await reader.Read();
    await contact.PropertyBag.LoadFromXml(
      reader,
      true,
      PropertySet.fromPropertyDefinitions([ItemSchema.Attachments]),
      false,
    );
    final attachments = contact.Attachments;
    final item = attachments.AddItemAttachment<EmailMessage>()
      ..Name = 'message';
    final notes = attachments.AddFileAttachmentWithContent(
      'notes',
      Uint8List(1),
    );
    final photo = attachments.AddFileAttachmentWithContent(
      'photo',
      Uint8List(1),
    )..IsContactPhoto = true;
    attachments.Validate();
    expect(contact.GetContactPictureAttachment(), same(photo));
    attachments.AddFileAttachmentWithContent(
      'extra',
      Uint8List(1),
    ).IsContactPhoto = true;
    expect(
      attachments.Validate,
      throwsA(
        isA<ServiceValidationException>().having(
          (e) => e.message,
          'message',
          contains('MultipleContactPhotos'),
        ),
      ),
    );
    contact.RemoveContactPicture();
    expect(contact.GetContactPictureAttachment(), isNull);
    expect(attachments, [item, notes]);
  });

  test(
    'attachment validation reports the original index of an unnamed item',
    () {
      final service = ExchangeService.withVersion(
        ExchangeVersion.Exchange2013_SP1,
      );
      final attachments = EmailMessage(service).Attachments;
      attachments.AddFileAttachmentWithContent('notes', Uint8List(1));
      attachments.AddItemAttachment<EmailMessage>();
      expect(
        attachments.Validate,
        throwsA(
          isA<ServiceValidationException>().having(
            (e) => e.message,
            'message',
            'ItemAttachmentMustBeNamed(1)',
          ),
        ),
      );
    },
  );

  test('group members are found by their server-assigned key', () {
    final member = GroupMember()..key = 'second';
    final members = GroupMemberCollection()
      ..InternalAdd(GroupMember()..key = 'first', true)
      ..InternalAdd(member, true);
    expect(members.Find('second'), same(member));
    expect(members.Find('missing'), isNull);
  });

  test('batch helpers use indexed access when available', () {
    var visits = 0;
    final objects = [1, 2, 3].map((value) {
      visits++;
      return value;
    });
    expect(EwsUtilities.GetEnumeratedObjectCount(objects), 3);
    expect(EwsUtilities.GetEnumeratedObjectAt(objects, 2), 3);
    expect(visits, 1);
    expect(
      () => EwsUtilities.GetEnumeratedObjectAt(objects, 3),
      throwsRangeError,
    );
  });

  test('removing a sort property preserves the order of the other fields', () {
    final order = OrderByCollection()
      ..Add(ItemSchema.Subject, SortDirection.Ascending)
      ..Add(ItemSchema.DateTimeReceived, SortDirection.Descending)
      ..Add(ItemSchema.Size, SortDirection.Descending);
    expect(order.Remove(ItemSchema.DateTimeReceived), isTrue);
    expect(order.Remove(ItemSchema.DateTimeReceived), isFalse);
    expect(order.map((pair) => pair.key), [
      ItemSchema.Subject,
      ItemSchema.Size,
    ]);
    final direction = OutParam<SortDirection>();
    expect(order.TryGetValue(ItemSchema.Size, direction), isTrue);
    expect(direction.param, SortDirection.Descending);
    expect(order.TryGetValue(ItemSchema.DateTimeReceived, direction), isFalse);
    expect(direction.param, SortDirection.Ascending);
  });

  test('extended property lookup updates and removes by definition', () {
    final properties = ExtendedPropertyCollection();
    final tag = ExtendedPropertyDefinition.withTag(
      0x1234,
      MapiPropertyType.String,
    );
    final sameTag = ExtendedPropertyDefinition.withTag(
      0x1234,
      MapiPropertyType.String,
    );
    properties.SetExtendedProperty(tag, 'one');
    properties.SetExtendedProperty(sameTag, 'two');
    expect(properties.Count, 1);
    final value = OutParam<String>();
    expect(properties.TryGetValue(tag, value), isTrue);
    expect(value.param, 'two');
    expect(properties.RemoveExtendedProperty(sameTag), isTrue);
    expect(properties.RemoveExtendedProperty(tag), isFalse);
    expect(properties.TryGetValue(tag, value), isFalse);
    expect(value.param, isNull);
  });

  test('extended properties with array values compare by content', () {
    final definition = ExtendedPropertyDefinition.withTag(
      0x1234,
      MapiPropertyType.StringArray,
    );
    ExtendedProperty property(List<String> value) =>
        ExtendedProperty.withDefinition(definition)..Value = value;

    expect(property(['a', 'b']) == property(['a', 'b']), isTrue);
    expect(property(['a', 'b']).hashCode, property(['a', 'b']).hashCode);
    expect(property(['a', 'b']) == property(['a', 'c']), isFalse);
    expect(property(['a']) == property(['a', '']), isFalse);

    final properties = ExtendedPropertyCollection()
      ..SetExtendedProperty(definition, ['a', 'b']);
    expect(properties.RemoveExtendedProperty(definition), isTrue);
    expect(properties.Count, 0);
  });

  test('attachment snapshots are independent and deletions are detected', () {
    final service = ExchangeService.withVersion(
      ExchangeVersion.Exchange2013_SP1,
    );
    final file = FileAttachment.withExchangeService(service)..Id = 'file';
    final item = ItemAttachment.withExchangeService(service)..Id = 'item';
    final attachments = AttachmentCollection()
      ..InternalAdd(file, true)
      ..InternalAdd(item, true);
    expect(attachments.HasUnprocessedChanges(), isFalse);
    final files = attachments.OfType<FileAttachment>();
    expect(files, [file]);
    files.clear();
    expect(attachments.Count, 2);
    attachments.Remove(file);
    expect(attachments.HasUnprocessedChanges(), isTrue);
  });

  test(
    'flattened stream bytes retain chunk order and are independent',
    () async {
      final stream = MemoryStream();
      expect(stream.AllElements, isEmpty);
      await stream.addStream(
        Stream.fromIterable([
          [1, 2],
          <int>[],
          [3],
        ]),
      );
      final bytes = stream.AllElements;
      expect(bytes, [1, 2, 3]);
      bytes.clear();
      expect(stream.AllElements, [1, 2, 3]);
    },
  );
}
