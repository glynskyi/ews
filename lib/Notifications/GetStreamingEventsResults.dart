/*
 * Exchange Web Services Managed API
 *
 * Copyright (c) Microsoft Corporation
 * All rights reserved.
 *
 * MIT License
 *
 * Permission is hereby granted, free of charge, to any person obtaining a copy of this
 * software and associated documentation files (the "Software"), to deal in the Software
 * without restriction, including without limitation the rights to use, copy, modify, merge,
 * publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons
 * to whom the Software is furnished to do so, subject to the following conditions:
 *
 * The above copyright notice and this permission notice shall be included in all copies or
 * substantial portions of the Software.
 *
 * THE SOFTWARE IS PROVIDED *AS IS*, WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED,
 * INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR
 * PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE
 * FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR
 * OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER
 * DEALINGS IN THE SOFTWARE.
 */

import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/EventType.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/Notifications/FolderEvent.dart';
import 'package:ews/Notifications/GetEventsResults.dart';
import 'package:ews/Notifications/ItemEvent.dart';
import 'package:ews/Notifications/NotificationEvent.dart';

/// <summary>
/// Structure to track a subscription and its associated notification events.
/// </summary>
class NotificationGroup {
  /// <summary>
  /// Subscription Id
  /// </summary>
  String? SubscriptionId;

  /// <summary>
  /// Events in the response associated with the subscription id.
  /// </summary>
  late List<NotificationEvent> Events;
}

/// <summary>
/// Represents a collection of notification events.
/// </summary>
class GetStreamingEventsResults {
  /// <summary>
  /// Collection of notification events.
  /// </summary>
  /* private */
  List<NotificationGroup> events = <NotificationGroup>[];

  /// <summary>
  /// Initializes a new instance of the <see cref="GetStreamingEventsResults"/> class.
  /// </summary>
  GetStreamingEventsResults();

  /// <summary>
  /// Loads from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  Future<void> LoadFromXml(EwsServiceXmlReader reader) async {
    await reader.ReadStartElementWithNamespace(
      XmlNamespace.Messages,
      XmlElementNames.Notification,
    );

    do {
      NotificationGroup notifications = NotificationGroup();
      notifications.SubscriptionId = await reader.ReadElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.SubscriptionId,
      );
      notifications.Events = <NotificationEvent>[];

      events.add(notifications);

      do {
        await reader.Read();

        if (reader.IsStartElement()) {
          String eventElementName = reader.LocalName;

          if (GetEventsResults.XmlElementNameToEventTypeMap!.containsKey(
            eventElementName,
          )) {
            EventType? eventType = GetEventsResults
                .XmlElementNameToEventTypeMap![eventElementName];
            if (eventType == EventType.Status) {
              // We don't need to return status events
              await reader.ReadEndElementIfNecessary(
                XmlNamespace.Types,
                eventElementName,
              );
            } else {
              await LoadNotificationEventFromXml(
                reader,
                eventElementName,
                eventType,
                notifications,
              );
            }
          } else {
            await reader.SkipCurrentElement();
          }
        }
      } while (!reader.IsEndElementWithNamespace(
        XmlNamespace.Messages,
        XmlElementNames.Notification,
      ));

      await reader.Read();
    } while (!reader.IsEndElementWithNamespace(
      XmlNamespace.Messages,
      XmlElementNames.Notifications,
    ));
  }

  /// <summary>
  /// Loads a notification event from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <param name="eventElementName">Name of the event XML element.</param>
  /// <param name="eventType">Type of the event.</param>
  /// <param name="notifications">Collection of notifications</param>
  /* private */
  Future<void> LoadNotificationEventFromXml(
    EwsServiceXmlReader reader,
    String eventElementName,
    EventType? eventType,
    NotificationGroup notifications,
  ) async {
    DateTime? timestamp = await reader.ReadElementValueWithNamespace<DateTime>(
      XmlNamespace.Types,
      XmlElementNames.TimeStamp,
    );

    NotificationEvent notificationEvent;

    await reader.Read();

    if (reader.LocalName == XmlElementNames.FolderId) {
      notificationEvent = FolderEvent(eventType, timestamp);
    } else {
      notificationEvent = ItemEvent(eventType, timestamp);
    }

    await notificationEvent.LoadFromXml(reader, eventElementName);
    notifications.Events.add(notificationEvent);
  }

  /// <summary>
  /// Gets the notification collection.
  /// </summary>
  /// <value>The notification collection.</value>
  List<NotificationGroup> get Notifications => events;
}
