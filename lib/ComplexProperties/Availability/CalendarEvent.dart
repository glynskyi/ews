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

import 'package:ews/ComplexProperties/Availability/CalendarEventDetails.dart';
import 'package:ews/ComplexProperties/ComplexProperty.dart';
import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/LegacyFreeBusyStatus.dart';

/// <summary>
/// Represents an event in a calendar.
/// </summary>
class CalendarEvent extends ComplexProperty {
  DateTime? _startTime;
  DateTime? _endTime;
  LegacyFreeBusyStatus? _freeBusyStatus;
  CalendarEventDetails? _details;

  /// <summary>
  /// Initializes a new instance of the <see cref="CalendarEvent"/> class.
  /// </summary>
  CalendarEvent() : super();

  /// <summary>
  /// Gets the start date and time of the event.
  /// </summary>
  DateTime? get StartTime => _startTime;

  /// <summary>
  /// Gets the end date and time of the event.
  /// </summary>
  DateTime? get EndTime => _endTime;

  /// <summary>
  /// Gets the free/busy status associated with the event.
  /// </summary>
  LegacyFreeBusyStatus? get FreeBusyStatus => _freeBusyStatus;

  /// <summary>
  /// Gets the details of the calendar event. Details is null if the user
  /// requsting them does no have the appropriate rights.
  /// </summary>
  CalendarEventDetails? get Details => _details;

  /// <summary>
  /// Attempts to read the element at the reader's current position.
  /// </summary>
  /// <param name="reader">The reader used to read the element.</param>
  /// <returns>True if the element was read, false otherwise.</returns>
  @override
  Future<bool> TryReadElementFromXml(EwsServiceXmlReader reader) async {
    switch (reader.LocalName) {
      case XmlElementNames.StartTime:
        _startTime =
            await reader.ReadElementValueAsUnbiasedDateTimeScopedToServiceTimeZone();
        return true;
      case XmlElementNames.EndTime:
        _endTime =
            await reader.ReadElementValueAsUnbiasedDateTimeScopedToServiceTimeZone();
        return true;
      case XmlElementNames.BusyType:
        _freeBusyStatus = await reader.ReadElementValue<LegacyFreeBusyStatus>();
        return true;
      case XmlElementNames.CalendarEventDetails:
        _details = CalendarEventDetails();
        await _details!.LoadFromXml(reader, reader.LocalName);
        return true;
      default:
        return false;
    }
  }
}
