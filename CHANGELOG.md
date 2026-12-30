## 3.5.0

* Add `ExchangeService.StreamItemChanges` and `StreamFolderChanges` for
  incremental mailbox sync. Each stream returns batches with their own
  `SyncState` and finishes when caught up. Cancel and resume from the last
  batch you saved, including an empty batch.
* Stop with a `FormatException` if Exchange returns a blank sync state or
  repeats a state while reporting more changes.
* Handle sync responses that omit the change list, contain extension
  elements or use numeric XML booleans. Reject missing change IDs and
  invalid flags before returning a batch.

## 3.4.0

* Add `ExchangeService.StreamItems` and `StreamFolders` to search a mailbox
  one page at a time. Both follow Exchange's next offset, leave the supplied
  view unchanged and stop requesting pages when the listener cancels.
* Report a `FormatException` if Exchange indicates more results but omits
  the next offset or returns one that would repeat an earlier page.
* Send the documented default `Shallow` traversal for folder searches and
  remove a debug print from comparison filters.
* Preserve the Exchange error code and details when an error response omits
  `MessageText` or `DescriptiveLinkKey`.

## 3.3.0

* Download a file attachment with `LoadWithFileName(path)`. The client replaces
  an existing file only after it has read the complete response and closed
  the download successfully.
* Add `LoadWithSink(sink)` and fix `LoadWithStream` so writable destinations
  receive decoded bytes. The caller retains ownership of the sink. Passing
  a read-only stream raises `ArgumentError`.
* Route batch downloads by attachment ID with
  `ExchangeService.FileAttachmentSinkProvider`.
* Decode attachment content as it arrives, including Base64 split across
  response chunks. Response tracing still buffers the complete SOAP response.

## 3.2.0

* Attach a local file with `message.Attachments.AddFileAttachment(path)`.
  Pass `name:` to change the file name recipients see.
* Fix `AddFileAttachmentWithStream` and `FileAttachment.FileName` throwing
  `UnsupportedError` when saving or sending a message. Files and byte streams
  are read asynchronously when building the SOAP request.
* Reuse successfully encoded streams when retrying an upload. If a stream
  itself fails, set `ContentStream` to a new stream before retrying.

## 3.1.4

* Fix reading extended properties on items and folders through `object[definition]`,
  `TryGetProperty` and `TryGetPropertyGeneric`.
* Send the plain GUID for a custom property set and match it regardless of
  letter case in the response.
* Keep invalid values out of the pending changes. Removing a saved extended
  property and setting it again now sends a single update.
* Compare array elements individually so that commas in strings do not
  cause different extended properties to compare equal.
* Read line-wrapped Base64 in MIME content, binary properties and user
  configurations.
* Report the package version in the default HTTP user agent and trace output.
* Keep C# reference sources and the local test server setup out of the pub.dev
  archive. Both remain available on GitHub.
* Pin Flutter 3.50.4 for development. The minimum Dart SDK remains 3.14.0.

## 3.1.3

* Fix extended properties with an array value, such as
  `MapiPropertyType.StringArray`. `SetExtendedProperty` always threw a
  `RangeError` for them, and so did comparing two of them.
* Use KTX 2.2 to check for empty values, take apart durations, type names, URLs
  and entity tags, skip blank XML text and build time zone transitions.
* Replace an `XmlName` constructor that `package:xml` 7.2.0 deprecates. The
  requests sent to Exchange are unchanged.
* Fix the examples. The README used a class that does not exist, and both signed
  in to Exchange Online with a password, which it no longer accepts.
* Document that Microsoft turns off EWS in Exchange Online on April 1, 2027.
  On-premises Exchange Server is not affected.
* Rewrite the package description and add topics.

## 3.1.2

* Fix Outlook Autodiscover responses that include both internal and external
  protocols or omit optional settings.
* Handle contacts with a mix of file and item attachments when validating
  attachments, finding photos and removing photos.
* Keep pending request statistics separate for each Exchange service.
* Simplify collection processing for folder permissions, attachment changes
  and Autodiscover settings.

## 3.1.1

* Use KTX 2.0 to index enum names on first use, look up properties and
  headers, flatten stream chunks and process time zone transitions.
* Read XML events in sequence and avoid repeated scans of batch requests.
* Resolve namespaced XML attributes using the nearest declaration of their
  prefix, including when multiple prefixes share a namespace.
* Fix `OrderByCollection.Remove` throwing while removing an existing field.

## 3.1.0

**New features** (ported from the EWS Managed API)

* About 70 more `ExchangeService` operations: recurrence patterns,
  availability and out-of-office settings, move/copy, delegates, inbox rules,
  conversations, pull/push/streaming notifications, ID conversion, user
  configurations, and more item operations.
* Accept, decline and cancel meeting requests.
* `Appointment.StartTimeZone` / `EndTimeZone` as `tz.Location`
  (`package:timezone`), including time zone adjustment rules.

**Fixes**

* Streaming notifications work with servers that start every document in the
  stream with an XML declaration or send empty keep-alive sections
  (for example grommunio).
* The XML reader tolerates whitespace between elements.

**Maintenance**

* Removed the remaining .NET-only C# sources (HTTP, DNS, credentials,
  security, attributes). eDiscovery, apps, unified groups, people insights,
  unified messaging and entity extraction are still to be ported.
* Offline tests against a local fake EWS endpoint (`test/offline`), run in CI.
* Integration tests read `EWS_URL` and `EWS_ACCEPT_ANY_CERT`, and
  `tool/grommunio` starts a local EWS server to run them against.

## 3.0.0

**Breaking changes**

* Requires Dart SDK `^3.14.0` (Flutter 3.50+).
* Updated dependencies: `xml` 7.x, `uuid` 4.x, `timezone` 0.11.x, `intl` 0.20.x,
  `async`, `collection` and `synchronized` to their latest versions.
* Stricter static types (previously implicit `dynamic`):
  `ServiceResponseCollection.operator []` returns the response type,
  `SimplePropertyBag.operator []` returns `Object?`, and
  `ComplexProperty.Changed()` / `ItemAttachment.set()` return `void`.
* `FolderIdCollection.AddWithWellKnownFolder` now throws `ArgumentException`
  when the folder is already in the collection (matches the EWS Managed API).

**Fixes**

* `MailboxType.PublicGroup` is now serialized as `PublicDL` (a duplicate map
  key dropped the mapping).
* `OrderByCollection.TryGetValue` now finds properties (it compared the sort
  direction with the property definition and always returned `false`).
* Fixed the type comparison used to sort time zone transitions in
  `TimeZoneDefinition`.
* Exceptions from Autodiscover redirections are now handled by the caller's
  `try` block (the redirected call was returned without `await`).
* Replaced deprecated `xml` APIs and imports of `xml` implementation files.

**Maintenance**

* Replaced `pedantic` with `package:lints` (recommended set) and applied
  `dart fix` and the Dart 3 formatter across the code base.
* Added offline tests that exercise the SOAP pipeline against a local fake
  EWS endpoint.
* Replaced Travis CI with GitHub Actions (format, analyze, offline tests,
  publish dry-run).

## 2.3.0

* Updated `xml` to 6.3.0
* Updated `collection` to 1.15.2
* Updated `intl` to 0.18.1

## 2.2.0

* Updated `xml` to 6.1.0
* Updated `timezone` to 0.9.0

## 2.1.4

* Fixed http request lifecycle

## 2.1.3

* Fixed the attachment creation for Exchange 2013 

## 2.1.2

* Added `MemberStatus` field to `EmailMessage` entity

## 2.1.1

* Fixed the html escaping in the text streams

## 2.1.0

* Added stream notifications
* Fixed the DateTime decoding
* Fixed the parsing of multiline body

## 2.0.0

* Migrated to stream XML processing

## 1.2.7

* Fixed the autodiscovery response parsing with gzip/deflate encoding

## 1.2.6

* Disabled the auto uncompress in the built-in HTTP client

## 1.2.5

* Added gzip encoding support
* Added deflate encoding support

## 1.2.4

* Updated dependencies
* Fixed `PropertyDefinitionBase.toString` implementation

## 1.2.3

* Added the `IHttpClientFactory` to provide ability to configure the HttpClient before request

## 1.2.2

* Fixed the `abbreviation` field for the latest time zone package

## 1.2.1

* Fixed the pre authentication flow

## 1.2.0

* Migrated to the stable Dart 2.12

## 1.2.0-nullsafety.6

* Fixed the http client lifecycle

## 1.2.0-nullsafety.5

* Extracted the http client to the http web request

## 1.2.0-nullsafety.4

* Fixed the timeout exception

## 1.2.0-nullsafety.3

* Fixed the basic authorization

## 1.2.0-nullsafety.2

* Added OAuth2 credentials

## 1.2.0-nullsafety.1

* Made the complex property fields non-nullable
* Made the Service property non-nullable
* Made the Item property non-nullable

## 1.2.0-nullsafety.0

* **BREAKING**: opt into the null safety
* Upgraded the Dart SDK constraints to `>=2.12.0-0 <3.0.0`

## 1.1.8

* Upgraded the Dart SDK to 2.10
* Removed the "dotenv" package from dependencies

## 1.1.7

* Added the MAPI converter for Long type

## 1.1.6

* Fixed serialization of `PhysicalAddressEntry`

## 1.1.5

* Fixed the `Attachment.ContentId` property
* Improved HTTP client lifecycle

## 1.1.4

* Added a stacktrace for most exceptions

## 1.1.3

* Fixed the `toString` methods for all exceptions

## 1.1.2

* Fixed the properties loading for `Appointment`

## 1.1.1

* Added the inner stack trace to the ServiceRemoteException

## 1.1.0

* Updated the `xml` package to 4.2.0

## 1.0.25

* Fixed the parsing of extended property tag

## 1.0.24

* Fixed the dictionary properties updating
* Removed unsafe date conversion warnings

## 1.0.23

* Fixed the pulling of empty file attachments

## 1.0.22

* Added extended properties with `bool` and `int` types

## 1.0.21

* Added `MemberStatus` to `Contact`

## 1.0.20

* Added the conversation of enums to schema 
* Added the validation of exchange version

## 1.0.19

* Improved the server exceptions processing 

## 1.0.18

* Fixed the standard user parsing

## 1.0.17

* Fixed the permission parsing

## 1.0.16

* Make `FolderPermission` modifiable

## 1.0.15

* Added `DirectoryPhoto` to `Contact`
* Added `StoreEntryId`, `InstanceKey` to `Item`
* Added `ConversationIndex` to `EmailMessage`
* Added `InstanceKey` to `Conversation`

## 1.0.14

* Fixed the `ReadElementValue`

## 1.0.13

* Added `EffectiveRights` to `Item`

## 1.0.12

* Fixed the ISO time duration parser

## 1.0.11

* Removed the custom basic auth warning

## 1.0.10

* Fixed the `flutter_test` framework conflicts 

## 1.0.9

* Fixed the properties loading for `Appointment` 

## 1.0.8

* Added 'ContactGroup'
* Fixed the `Importance` serialization

## 1.0.7

* Added `ReminderDueBy`, `IsReminderSet` to `Item`

## 1.0.6

* Fixed the `Item.Update` method

## 1.0.5

* Added the `EmptyFolder` method

## 1.0.4

* Fixed the `FileAttachment.Load` method

## 1.0.3

* Optimized imports with the `dartfmt` tool

## 1.0.2

* Reformatted code with the `dartfmt` tool

## 1.0.1

* Added an example of the library using

## 1.0.0

* Stabilized the public APIs

## 0.0.19

* Added `FileAsMapping` to `Contact`

## 0.0.18

* Removed the broken timezone from requests

## 0.0.17

* Fixed the XML attributes processing

## 0.0.16

* Fixed the requests validation

## 0.0.15

* Fixed the server version argument in requests

## 0.0.14

* Fixed extended properties with tags   

## 0.0.13

* Added the autodiscovery

## 0.0.12

* Removed `DIO` from dependencies
* Added `ImAddress` to `Contact`

## 0.0.11

* Added `PhoneNumber` to `Contact`
* Added `PhysicalAddress` to `Contact`

## 0.0.10

* Added `EmailAddress` to `Contact`

## 0.0.9

* Fixed the equals operators
* Added the `ResolveName` function
* Added the `FindItems` function

## 0.0.8

* Fixed the appointment CRUD operations

## 0.0.7

* Added the appointment schema

## 0.0.6

* Fixed the extended property updating
* Removed suppress messages for the schema definitions
* Added the contact group, conversation and person schemas

## 0.0.5

* Added the Item.Update function

## 0.0.4

* Added the trace feature

## 0.0.3

* Added a folder permission
