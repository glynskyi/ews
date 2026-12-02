import 'package:ews/ComplexProperties/FolderId.dart';
import 'package:ews/Core/Requests/GetEventsRequest.dart';
import 'package:ews/Core/Requests/SubscribeToPullNotificationsRequest.dart';
import 'package:ews/Core/Requests/SubscribeToPushNotificationsRequest.dart';
import 'package:ews/Enumerations/EventType.dart';
import 'package:ews/Enumerations/ExchangeVersion.dart';
import 'package:ews/Enumerations/WellKnownFolderName.dart';
import 'package:ews/Exceptions/ArgumentException.dart';
import 'package:ews/Exceptions/ArgumentNullException.dart';
import 'package:ews/Exceptions/ServiceResponseException.dart';
import 'package:ews/Notifications/FolderEvent.dart';
import 'package:ews/Notifications/ItemEvent.dart';
import 'package:ews/Notifications/PullSubscription.dart';
import 'package:test/test.dart';
import 'package:xml/xml.dart';

import '_fake_ews_server.dart';

String subscribeResponse({bool withWatermark = true}) => soapEnvelope('''
<m:SubscribeResponse>
  <m:ResponseMessages>
    <m:SubscribeResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:SubscriptionId>sub-123</m:SubscriptionId>
      ${withWatermark ? '<m:Watermark>wm-0</m:Watermark>' : ''}
    </m:SubscribeResponseMessage>
  </m:ResponseMessages>
</m:SubscribeResponse>''');

final getEventsResponse = soapEnvelope('''
<m:GetEventsResponse>
  <m:ResponseMessages>
    <m:GetEventsResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Notification>
        <t:SubscriptionId>sub-123</t:SubscriptionId>
        <t:PreviousWatermark>wm-0</t:PreviousWatermark>
        <t:MoreEvents>true</t:MoreEvents>
        <t:StatusEvent>
          <t:Watermark>wm-1</t:Watermark>
        </t:StatusEvent>
        <t:NewMailEvent>
          <t:Watermark>wm-2</t:Watermark>
          <t:TimeStamp>2026-11-30T10:15:00Z</t:TimeStamp>
          <t:ItemId Id="item-1" ChangeKey="ck-1"/>
          <t:ParentFolderId Id="inbox-id" ChangeKey="ck-inbox"/>
        </t:NewMailEvent>
        <t:ModifiedEvent>
          <t:Watermark>wm-3</t:Watermark>
          <t:TimeStamp>2026-11-30T10:16:00Z</t:TimeStamp>
          <t:FolderId Id="inbox-id" ChangeKey="ck-inbox2"/>
          <t:ParentFolderId Id="root-id" ChangeKey="ck-root"/>
          <t:UnreadCount>7</t:UnreadCount>
        </t:ModifiedEvent>
        <t:MovedEvent>
          <t:Watermark>wm-4</t:Watermark>
          <t:TimeStamp>2026-11-30T10:17:00Z</t:TimeStamp>
          <t:ItemId Id="item-2" ChangeKey="ck-2"/>
          <t:ParentFolderId Id="archive-id" ChangeKey="ck-a"/>
          <t:OldItemId Id="item-2-old" ChangeKey="ck-2o"/>
          <t:OldParentFolderId Id="inbox-id" ChangeKey="ck-inbox"/>
        </t:MovedEvent>
      </m:Notification>
    </m:GetEventsResponseMessage>
  </m:ResponseMessages>
</m:GetEventsResponse>''');

void main() {
  late FakeEwsServer server;

  setUp(() async => server = await FakeEwsServer.start());
  tearDown(() => server.close());

  test(
    'SubscribeToPullNotifications writes request and parses subscription',
    () async {
      server.nextResponse = subscribeResponse();
      final service = server.service();
      final request = SubscribeToPullNotificationsRequest(service)
        ..Timeout = 15
        ..EventTypes.addAll([EventType.NewMail, EventType.Modified]);
      request.FolderIds!.AddFolderId(
        FolderId.fromWellKnownFolder(WellKnownFolderName.Inbox),
      );

      final responses = await request.Execute();
      final subscription = responses[0].Subscription!;
      expect(subscription, isA<PullSubscription>());
      expect(subscription.Id, 'sub-123');
      expect(subscription.Watermark, 'wm-0');
      expect(subscription.MoreEventsAvailable, isNull);

      final doc = server.lastRequest;
      final subscribe = elements(doc, 'Subscribe').single;
      expect(subscribe.namespaceUri, ewsMessagesNs);
      final pull = elements(subscribe, 'PullSubscriptionRequest').single;
      expect(pull.namespaceUri, ewsMessagesNs);
      expect(pull.getAttribute('SubscribeToAllFolders'), isNull);
      final folder = elements(pull, 'DistinguishedFolderId').single;
      expect(folder.getAttribute('Id'), 'inbox');
      expect(elements(pull, 'EventType').map((e) => e.innerText), [
        'NewMailEvent',
        'ModifiedEvent',
      ]);
      final timeout = elements(pull, 'Timeout').single;
      expect(timeout.namespaceUri, ewsTypesNs);
      expect(timeout.innerText, '15');
      expect(elements(pull, 'Watermark'), isEmpty);
      // Timeout comes after EventTypes.
      final names = pull.childElements.map((e) => e.localName).toList();
      expect(names, ['FolderIds', 'EventTypes', 'Timeout']);
    },
  );

  test('SubscribeToPullNotifications on all folders with watermark', () async {
    server.nextResponse = subscribeResponse();
    final request = SubscribeToPullNotificationsRequest(server.service())
      ..Watermark = 'wm-prev'
      ..EventTypes.add(EventType.Created);

    await request.Execute();

    final pull = elements(server.lastRequest, 'PullSubscriptionRequest').single;
    expect(pull.getAttribute('SubscribeToAllFolders'), 'true');
    expect(elements(pull, 'Watermark').single.innerText, 'wm-prev');
    expect(elements(pull, 'Timeout').single.innerText, '30');
  });

  test('SubscribeToPullNotifications rejects invalid timeout', () async {
    final request = SubscribeToPullNotificationsRequest(server.service())
      ..Timeout = 0
      ..EventTypes.add(EventType.Created);
    await expectLater(request.Execute(), throwsA(isA<ArgumentException>()));
    expect(server.requests, isEmpty);
  });

  test('GetEvents writes request and parses item/folder events', () async {
    server.nextResponse = getEventsResponse;
    final request = GetEventsRequest(server.service())
      ..SubscriptionId = 'sub-123'
      ..Watermark = 'wm-0';

    final results = (await request.Execute())[0].Results;

    final getEvents = elements(server.lastRequest, 'GetEvents').single;
    expect(getEvents.namespaceUri, ewsMessagesNs);
    final subId = elements(getEvents, 'SubscriptionId').single;
    expect(subId.namespaceUri, ewsMessagesNs);
    expect(subId.innerText, 'sub-123');
    final wm = elements(getEvents, 'Watermark').single;
    expect(wm.namespaceUri, ewsMessagesNs);
    expect(wm.innerText, 'wm-0');

    expect(results.SubscriptionId, 'sub-123');
    expect(results.PreviousWatermark, 'wm-0');
    expect(results.NewWatermark, 'wm-4');
    expect(results.MoreEventsAvailable, isTrue);
    // Status event is not returned.
    expect(results.AllEvents, hasLength(3));

    final itemEvents = results.ItemEvents.toList();
    expect(itemEvents, hasLength(2));
    final newMail = itemEvents[0];
    expect(newMail.EventType, EventType.NewMail);
    expect(newMail.TimeStamp, DateTime.utc(2026, 11, 30, 10, 15));
    expect(newMail.ItemId!.UniqueId, 'item-1');
    expect(newMail.ItemId!.ChangeKey, 'ck-1');
    expect(newMail.ParentFolderId!.UniqueId, 'inbox-id');

    final moved = itemEvents[1];
    expect(moved.EventType, EventType.Moved);
    expect(moved.ItemId!.UniqueId, 'item-2');
    expect(moved.OldItemId!.UniqueId, 'item-2-old');
    expect(moved.ParentFolderId!.UniqueId, 'archive-id');
    expect(moved.OldParentFolderId!.UniqueId, 'inbox-id');

    final folderEvent = results.FolderEvents.single;
    expect(folderEvent, isA<FolderEvent>());
    expect(folderEvent.EventType, EventType.Modified);
    expect(folderEvent.FolderId!.UniqueId, 'inbox-id');
    expect(folderEvent.ParentFolderId!.UniqueId, 'root-id');
    expect(folderEvent.UnreadCount, 7);
    expect(itemEvents.first, isA<ItemEvent>());
  });

  test('GetEvents parses copied folder, modified without UnreadCount and '
      'trailing status event', () async {
    server.nextResponse = soapEnvelope('''
<m:GetEventsResponse>
  <m:ResponseMessages>
    <m:GetEventsResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
      <m:Notification>
        <t:SubscriptionId>sub-9</t:SubscriptionId>
        <t:PreviousWatermark>wm-a</t:PreviousWatermark>
        <t:MoreEvents>false</t:MoreEvents>
        <t:CopiedEvent>
          <t:Watermark>wm-b</t:Watermark>
          <t:TimeStamp>2026-11-30T11:00:00Z</t:TimeStamp>
          <t:FolderId Id="copy-id" ChangeKey="ck-c"/>
          <t:ParentFolderId Id="dest-id" ChangeKey="ck-d"/>
          <t:OldFolderId Id="orig-id" ChangeKey="ck-o"/>
          <t:OldParentFolderId Id="src-id" ChangeKey="ck-s"/>
        </t:CopiedEvent>
        <t:ModifiedEvent>
          <t:Watermark>wm-c</t:Watermark>
          <t:TimeStamp>2026-11-30T11:01:00Z</t:TimeStamp>
          <t:FolderId Id="inbox-id" ChangeKey="ck-i"/>
          <t:ParentFolderId Id="root-id" ChangeKey="ck-r"/>
        </t:ModifiedEvent>
        <t:ModifiedEvent>
          <t:Watermark>wm-d</t:Watermark>
          <t:TimeStamp>2026-11-30T11:02:00Z</t:TimeStamp>
          <t:ItemId Id="item-9" ChangeKey="ck-9"/>
          <t:ParentFolderId Id="inbox-id" ChangeKey="ck-i"/>
        </t:ModifiedEvent>
        <t:DeletedEvent>
          <t:Watermark>wm-e</t:Watermark>
          <t:TimeStamp>2026-11-30T11:03:00Z</t:TimeStamp>
          <t:ItemId Id="item-10"/>
          <t:ParentFolderId Id="inbox-id"/>
        </t:DeletedEvent>
        <t:StatusEvent>
          <t:Watermark>wm-f</t:Watermark>
        </t:StatusEvent>
      </m:Notification>
    </m:GetEventsResponseMessage>
  </m:ResponseMessages>
</m:GetEventsResponse>''');
    final request = GetEventsRequest(server.service())
      ..SubscriptionId = 'sub-9'
      ..Watermark = 'wm-a';

    final results = (await request.Execute())[0].Results;

    expect(results.SubscriptionId, 'sub-9');
    expect(results.MoreEventsAvailable, isFalse);
    // The watermark of the trailing status event is still the new watermark.
    expect(results.NewWatermark, 'wm-f');
    expect(results.AllEvents.map((e) => e.EventType), [
      EventType.Copied,
      EventType.Modified,
      EventType.Modified,
      EventType.Deleted,
    ]);

    final folderEvents = results.FolderEvents.toList();
    expect(folderEvents, hasLength(2));
    final copied = folderEvents[0];
    expect(copied.FolderId!.UniqueId, 'copy-id');
    expect(copied.ParentFolderId!.UniqueId, 'dest-id');
    expect(copied.OldFolderId!.UniqueId, 'orig-id');
    expect(copied.OldParentFolderId!.UniqueId, 'src-id');
    expect(copied.UnreadCount, isNull);
    final modified = folderEvents[1];
    expect(modified.FolderId!.UniqueId, 'inbox-id');
    expect(modified.UnreadCount, isNull);
    expect(modified.OldFolderId, isNull);

    final itemEvents = results.ItemEvents.toList();
    expect(itemEvents.map((e) => e.ItemId!.UniqueId), ['item-9', 'item-10']);
    expect(itemEvents[1].OldItemId, isNull);
    expect(itemEvents[1].TimeStamp, DateTime.utc(2026, 11, 30, 11, 3));
  });

  test('GetEvents throws on error response', () async {
    server.nextResponse = soapEnvelope('''
<m:GetEventsResponse>
  <m:ResponseMessages>
    <m:GetEventsResponseMessage ResponseClass="Error">
      <m:MessageText>The specified subscription was not found.</m:MessageText>
      <m:ResponseCode>ErrorSubscriptionNotFound</m:ResponseCode>
      <m:DescriptiveLinkKey>0</m:DescriptiveLinkKey>
    </m:GetEventsResponseMessage>
  </m:ResponseMessages>
</m:GetEventsResponse>''');
    final request = GetEventsRequest(server.service())
      ..SubscriptionId = 'gone'
      ..Watermark = 'wm-0';
    await expectLater(
      request.Execute(),
      throwsA(isA<ServiceResponseException>()),
    );
  });

  test('GetEvents validates subscription id and watermark', () async {
    final request = GetEventsRequest(server.service())..Watermark = 'wm-0';
    await expectLater(request.Execute(), throwsA(anything));
    expect(server.requests, isEmpty);
  });

  test('PullSubscription.GetEvents updates watermark', () async {
    server.responses.addAll([subscribeResponse(), getEventsResponse]);
    final request = SubscribeToPullNotificationsRequest(server.service())
      ..EventTypes.add(EventType.NewMail);
    final subscription = (await request.Execute())[0].Subscription!;

    final results = await subscription.GetEvents();
    expect(results.AllEvents, hasLength(3));
    expect(subscription.Watermark, 'wm-4');
    expect(subscription.MoreEventsAvailable, isTrue);

    final getEvents = elements(server.lastRequest, 'GetEvents').single;
    expect(elements(getEvents, 'SubscriptionId').single.innerText, 'sub-123');
    expect(elements(getEvents, 'Watermark').single.innerText, 'wm-0');
  });

  test('PullSubscription.Unsubscribe sends Unsubscribe', () async {
    server.responses.addAll([
      subscribeResponse(),
      soapEnvelope('''
<m:UnsubscribeResponse>
  <m:ResponseMessages>
    <m:UnsubscribeResponseMessage ResponseClass="Success">
      <m:ResponseCode>NoError</m:ResponseCode>
    </m:UnsubscribeResponseMessage>
  </m:ResponseMessages>
</m:UnsubscribeResponse>'''),
    ]);
    final request = SubscribeToPullNotificationsRequest(server.service())
      ..EventTypes.add(EventType.NewMail);
    final subscription = (await request.Execute())[0].Subscription!;
    await subscription.Unsubscribe();
    final unsubscribe = elements(server.lastRequest, 'Unsubscribe').single;
    expect(elements(unsubscribe, 'SubscriptionId').single.innerText, 'sub-123');
  });

  test('SubscribeToPushNotifications writes request XML', () async {
    server.nextResponse = subscribeResponse();
    final request = SubscribeToPushNotificationsRequest(server.service())
      ..Frequency = 5
      ..Url = Uri.parse('https://listener.example.com/ews/push')
      ..CallerData = 'ctx-42'
      ..EventTypes.addAll([EventType.Created, EventType.Deleted]);
    request.FolderIds!.AddFolderId(FolderId.fromUniqueId('folder-1'));

    final subscription = (await request.Execute())[0].Subscription!;
    expect(subscription.Id, 'sub-123');
    expect(subscription.Watermark, 'wm-0');

    final push = elements(server.lastRequest, 'PushSubscriptionRequest').single;
    expect(push.namespaceUri, ewsMessagesNs);
    expect(elements(push, 'FolderId').single.getAttribute('Id'), 'folder-1');
    expect(elements(push, 'EventType').map((e) => e.innerText), [
      'CreatedEvent',
      'DeletedEvent',
    ]);
    final names = push.childElements.map((e) => e.localName).toList();
    expect(names, [
      'FolderIds',
      'EventTypes',
      'StatusFrequency',
      'URL',
      'CallerData',
    ]);
    for (final child in push.childElements) {
      expect(child.namespaceUri, ewsTypesNs);
    }
    expect(elements(push, 'StatusFrequency').single.innerText, '5');
    expect(
      elements(push, 'URL').single.innerText,
      'https://listener.example.com/ews/push',
    );
    expect(elements(push, 'CallerData').single.innerText, 'ctx-42');
  });

  test(
    'SubscribeToPushNotifications omits CallerData before Exchange2013',
    () async {
      server.nextResponse = subscribeResponse();
      final request =
          SubscribeToPushNotificationsRequest(
              server.service(ExchangeVersion.Exchange2010_SP2),
            )
            ..Url = Uri.parse('https://listener.example.com/ews/push')
            ..CallerData = 'ctx-42'
            ..EventTypes.add(EventType.NewMail);

      await request.Execute();
      final push = elements(
        server.lastRequest,
        'PushSubscriptionRequest',
      ).single;
      expect(push.getAttribute('SubscribeToAllFolders'), 'true');
      expect(elements(push, 'StatusFrequency').single.innerText, '30');
      expect(elements(push, 'CallerData'), isEmpty);
    },
  );

  test('SubscribeToPushNotifications validates Url and frequency', () async {
    final noUrl = SubscribeToPushNotificationsRequest(server.service())
      ..EventTypes.add(EventType.NewMail);
    await expectLater(noUrl.Execute(), throwsA(isA<ArgumentNullException>()));

    final badFrequency = SubscribeToPushNotificationsRequest(server.service())
      ..Url = Uri.parse('https://listener.example.com/')
      ..Frequency = 1441
      ..EventTypes.add(EventType.NewMail);
    await expectLater(
      badFrequency.Execute(),
      throwsA(isA<ArgumentException>()),
    );
    expect(server.requests, isEmpty);
  });
}
