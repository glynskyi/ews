# EWS

[![pub](https://img.shields.io/pub/v/ews)](https://pub.dev/packages/ews)
[![CI](https://github.com/glynskyi/ews/actions/workflows/ci.yml/badge.svg?branch=master)](https://github.com/glynskyi/ews/actions/workflows/ci.yml)
[![license](https://img.shields.io/badge/license-MIT-blue.svg)](https://github.com/glynskyi/ews/blob/master/LICENSE)

`ews` connects Dart and Flutter apps to Microsoft Exchange Web Services (EWS).
Use it to search a mailbox, send email with attachments, sync a calendar,
manage contacts and tasks, or receive streaming notifications for new mail.

For Exchange Online, see the [EWS retirement dates](#support-statement).
Microsoft recommends [Microsoft Graph](https://graph.microsoft.com) for new Microsoft 365 apps.

## Getting started

Run `dart pub add ews` or `flutter pub add ews`, then import
`package:ews/ews.dart`. Configure an `ExchangeService` with the EWS endpoint
and credentials for your server. Run the examples below inside an async function.

```Dart
final service = ExchangeService.withVersion(ExchangeVersion.Exchange2007_SP1)
    ..Url = Uri.parse("https://mail.example.com/EWS/Exchange.asmx")
    ..Credentials = BasicCredentials("---USER_NAME---", "---USER_PASSWORD---", "---USER_DOMAIN---");
```

This example assumes an Exchange Server that allows Basic authentication.
For Exchange Online mailboxes that still have EWS access, use
`https://outlook.office365.com/EWS/Exchange.asmx` and an OAuth 2.0 access
token with `OAuthCredentials("---ACCESS_TOKEN---")`.

### Searching a mailbox one page at a time

Use `StreamItems` to read results across pages. This example prints up to
50 unread subjects, newest first, in requests of up to 25 items each.

```dart
final inbox = FolderId.fromWellKnownFolder(WellKnownFolderName.Inbox);
final view = ItemView.withPageSize(25)
  ..PropertySet = PropertySet.fromPropertyDefinitions([ItemSchema.Subject])
  ..OrderBy.Add(ItemSchema.DateTimeReceived, SortDirection.Descending);
final unread = service.StreamItems(
  inbox,
  view: view,
  searchFilter: IsEqualTo.withPropertyAndValue(EmailMessageSchema.IsRead, false),
);
await for (final item in unread.take(50)) {
  print(item.Subject);
}
```

For a text search on Exchange 2010 or later, replace `searchFilter` with
`queryString`, for example `queryString: 'subject:invoice'`. To list child
folders, use `service.StreamFolders(inbox)`. To include descendants, pass
`view: FolderView.withPageSize(100)..Traversal = FolderTraversal.Deep`.

Both streams default to 100 results per page. They follow the offset returned
by Exchange and leave your view unchanged. Breaking out of the loop stops
further requests. Mailbox changes between pages can cause results to repeat
or be skipped.

### Resuming mailbox sync

Use `StreamItemChanges` to keep a local copy of a folder up to date. Pass
`null` on the first run and the last saved `SyncState` on later runs. In
this example, your `commit` function applies the changes and saves the new
state in one transaction.

```dart
Future<void> syncInbox(
  String? savedState,
  Future<void> Function(Iterable<ItemChange> changes, String nextState) commit,
) async {
  final inbox = FolderId.fromWellKnownFolder(WellKnownFolderName.Inbox);
  final batches = service.StreamItemChanges(inbox, syncState: savedState);
  await for (final batch in batches) {
    await commit(batch, batch.SyncState!);
  }
}
```

By default, each request asks for IDs for up to 100 items. Check
`change.ChangeType` and `change.ItemId` for creates, updates and deletes.
For read-status changes, use `change.IsRead`. Pass `propertySet` to request
additional summary fields for creates and updates.

Use `service.StreamFolderChanges(syncState: savedState)` for the folder
hierarchy. Keep its state separate from each folder's item state. Save the
state even for an empty batch. Both streams finish when caught up. If
`commit` throws or you break out of the loop, no further pages are requested.

### Sending email with attachments

Attach a local file by path or pass a `Stream<List<int>>` of byte chunks.
By default, recipients see only the file name. Use `name:` to give the
attachment a different display name. The CSV example uses `utf8` from
`dart:convert`.

```dart
final message = EmailMessage(service)
  ..Subject = 'Monthly report'
  ..ToRecipients.Add(EmailAddress(smtpAddress: 'user@example.com'));
message.Attachments.AddFileAttachment('reports/june.pdf', name: 'Report.pdf');
message.Attachments.AddFileAttachmentWithStream(
  'totals.csv',
  Stream.value(utf8.encode('month,total\nJune,42\n')),
);
await message.SendAndSaveCopy();
```

Keep the file available until `Save()` or `SendAndSaveCopy()` completes.
The client reads each source asynchronously and buffers the encoded SOAP
request in memory. If you already have a `Uint8List`, use
`AddFileAttachmentWithContent(name, bytes)`.

### Downloading a file attachment

Request the attachment list when loading a message, then download the file
you want. Choose the destination path in your app. An existing file is
replaced only after the download succeeds.

```dart
final message = await EmailMessage.Bind(
  service,
  ItemId.withUniqueId('---ITEM_ID---'),
  PropertySet.fromPropertyDefinitions([ItemSchema.Attachments]),
);
final file = message.Attachments.whereType<FileAttachment>().firstOrNull;
if (file != null) {
  await file.LoadWithFileName('download.bin');
}
```

Use `await file.LoadWithSink(sink)` to write to a byte sink you own. Close it
when you're done. File and sink downloads leave `Content` null. To keep the
bytes in memory, call `await file.Load()` and read `file.Content`.

For batch downloads, set `service.FileAttachmentSinkProvider` to a function
that returns a sink for each attachment ID or `null` for the default behavior.
Leave `TraceFlags.EwsResponse` disabled when streaming large files because
response tracing buffers the entire message.

### Creating folders

Create a folder with a custom folder class.

```Dart
final folder = new Folder(service)
    ..DisplayName = "Custom Folder"
    ..FolderClass = "IPF.MyCustomFolderClass";
await folder.SaveWithWellKnownFolderName(WellKnownFolderName.Notes);
```

### Saving and reading custom properties

Save a ticket number on a draft, then request the same extended property
when loading the message from Exchange.

```Dart
final ticket = ExtendedPropertyDefinition.withDefaultPropertySetAndName(
  DefaultExtendedPropertySet.PublicStrings,
  'TicketNumber',
  MapiPropertyType.String,
);
final message = EmailMessage(service)
  ..Subject = 'Support request'
  ..ToRecipients.Add(EmailAddress(smtpAddress: 'user@example.com'))
  ..SetExtendedProperty(ticket, 'SUP-42');
await message.Save();

final saved = await EmailMessage.Bind(
  service,
  message.Id,
  PropertySet.fromPropertyDefinitions([ticket]),
);
print(saved[ticket]); // SUP-42
```

Use `TryGetProperty` with an `OutParam<Object>` from
`package:ews/misc/OutParam.dart` if the field might be absent.
To send the draft and keep a copy in Sent Items, call `await message.SendAndSaveCopy()`.

### Creating an appointment

Save a two-hour appointment without sending invitations.

```Dart
final startTime = new DateTime(2019, 9, 9, 9, 10, 0);
final appointment = new Appointment(service)
  ..Subject = "Dentist Appointment"
  ..Body = MessageBody.withText("The appointment is with Dr. Smith.")
  ..Start = startTime
  ..End = startTime.add(Duration(hours: 2));

await appointment.SaveWithSendInvitationsMode(SendInvitationsMode.SendToNone);
```

## Support statement

Microsoft is shutting down EWS in Exchange Online (Microsoft 365, Office 365). It began to disable EWS there in October 2026 and [turns it off for good on April 1, 2027](https://techcommunity.microsoft.com/blog/exchange/exchange-online-ews-your-time-is-almost-up/4492361). EWS in an on-premises Exchange Server is not affected.

Starting July 19th 2018, Exchange Web Services (EWS) will no longer receive feature updates. While the service will continue to receive security updates and certain non-security updates, product design and features will remain unchanged. This change also applies to the EWS SDKs for Java and .NET. More information here: https://developer.microsoft.com/en-us/graph/blogs/upcoming-changes-to-exchange-web-services-ews-api-for-office-365/

## Additional resources

See the following articles to help you get started:
- [Get started with EWS Managed API client applications](https://docs.microsoft.com/en-us/exchange/client-developer/exchange-web-services/get-started-with-ews-managed-api-client-applications)
- [How to: Reference the EWS Managed API assembly](https://docs.microsoft.com/en-us/exchange/client-developer/exchange-web-services/how-to-reference-the-ews-managed-api-assembly)
- [How to: Set the EWS service URL by using the EWS Managed API](https://docs.microsoft.com/en-us/exchange/client-developer/exchange-web-services/how-to-set-the-ews-service-url-by-using-the-ews-managed-api)
- [How to: Communicate with EWS by using the EWS Managed API](https://docs.microsoft.com/en-us/exchange/client-developer/exchange-web-services/how-to-communicate-with-ews-by-using-the-ews-managed-api)
- [How to: Trace requests and responses to troubleshoot EWS Managed API applications](https://docs.microsoft.com/en-us/exchange/client-developer/exchange-web-services/how-to-trace-requests-responses-to-troubleshoot-ews-managed-api-applications)

## Documentation

Documentation for the EWS Managed API is available in the [Web services](https://docs.microsoft.com/en-us/exchange/client-developer/exchange-web-services/explore-the-ews-managed-api-ews-and-web-services-in-exchange) node of the [MSDN Library](https://docs.microsoft.com/en-us/).
In addition to the getting started links provided, you can find how to topics and code samples for the most frequently used EWS Managed API objects in the [Develop](https://docs.microsoft.com/en-us/exchange/client-developer/exchange-web-services/develop-web-service-clients-for-exchange) node. All the latest information about the EWS Managed API, EWS, and related web services can be found under the [Explore the EWS Managed API, EWS, and web services in Exchange](https://docs.microsoft.com/en-us/exchange/client-developer/exchange-web-services/explore-the-ews-managed-api-ews-and-web-services-in-exchange) topic on MSDN.
