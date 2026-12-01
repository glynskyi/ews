import 'package:ews/Core/EwsUtilities.dart';
import 'package:ews/Exceptions/ArgumentException.dart';
import 'package:ews/ews.dart';
import 'package:ews/misc/OutParam.dart';
import 'package:test/test.dart';

/// Regression tests for bugs found while enabling the lints for 3.0.0.
void main() {
  test('MailboxType group values map to their EWS schema names', () {
    expect(
      EwsUtilities.GetEnumSchemaName(MailboxType, MailboxType.PublicGroup),
      'PublicDL',
    );
    expect(
      EwsUtilities.GetEnumSchemaName(MailboxType, MailboxType.ContactGroup),
      'PrivateDL',
    );
    expect(
      EwsUtilities.GetEnumSchemaName(MailboxType, MailboxType.Mailbox),
      isNull,
    );
  });

  test('OrderByCollection.TryGetValue finds a property by definition', () {
    final orderBy = OrderByCollection()
      ..Add(ItemSchema.Subject, SortDirection.Descending);

    final direction = OutParam<SortDirection>();
    expect(orderBy.TryGetValue(ItemSchema.Subject, direction), isTrue);
    expect(direction.param, SortDirection.Descending);
    expect(
      orderBy.TryGetValue(ItemSchema.DateTimeReceived, direction),
      isFalse,
    );
  });

  test('FolderIdCollection rejects a duplicate well-known folder', () {
    final folders = FolderIdCollection()
      ..AddWithWellKnownFolder(WellKnownFolderName.Inbox);

    expect(
      () => folders.AddWithWellKnownFolder(WellKnownFolderName.Inbox),
      throwsA(isA<ArgumentException>()),
    );
    expect(
      folders.AddWithWellKnownFolder(WellKnownFolderName.Drafts),
      isA<FolderId>(),
    );
  });
}
