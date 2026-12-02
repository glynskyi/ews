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

import 'package:ews/ComplexProperties/Availability/CalendarEvent.dart';
import 'package:ews/ComplexProperties/Availability/WorkingHours.dart'
    as complex;
import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/EwsUtilities.dart';
import 'package:ews/Core/Responses/ServiceResponse.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/FreeBusyViewType.dart';
import 'package:ews/Enumerations/LegacyFreeBusyStatus.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/Exceptions/ArgumentException.dart';

/// <summary>
/// Represents the availability of an individual attendee.
/// </summary>
class AttendeeAvailability extends ServiceResponse {
  final List<CalendarEvent> _calendarEvents = <CalendarEvent>[];
  final List<LegacyFreeBusyStatus> _mergedFreeBusyStatus =
      <LegacyFreeBusyStatus>[];
  FreeBusyViewType? _viewType;
  complex.WorkingHours? _workingHours;

  /// <summary>
  /// Initializes a new instance of the <see cref="AttendeeAvailability"/> class.
  /// </summary>
  AttendeeAvailability() : super();

  /// <summary>
  /// Loads the free busy view from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <param name="viewType">Type of free/busy view.</param>
  Future<void> LoadFreeBusyViewFromXml(
    EwsServiceXmlReader reader,
    FreeBusyViewType viewType,
  ) async {
    await reader.ReadStartElementWithNamespace(
      XmlNamespace.Messages,
      XmlElementNames.FreeBusyView,
    );

    String? viewTypeString = await reader.ReadElementValueWithNamespace<String>(
      XmlNamespace.Types,
      XmlElementNames.FreeBusyViewType,
    );

    _viewType = EwsUtilities.Parse<FreeBusyViewType>(viewTypeString);
    if (_viewType == null) {
      throw ArgumentException(
        "Requested value '$viewTypeString' was not found in FreeBusyViewType.",
      );
    }

    do {
      await reader.Read();

      if (reader.IsStartElement()) {
        switch (reader.LocalName) {
          case XmlElementNames.MergedFreeBusy:
            String mergedFreeBusy =
                (await reader.ReadElementValue<String>()) ?? "";

            for (int i = 0; i < mergedFreeBusy.length; i++) {
              _mergedFreeBusyStatus.add(
                LegacyFreeBusyStatus.values[int.parse(mergedFreeBusy[i])],
              );
            }

            break;
          case XmlElementNames.CalendarEventArray:
            do {
              await reader.Read();

              // Sometimes Exchange Online returns blank CalendarEventArray tag like bellow.
              // <CalendarEventArray xmlns="http://schemas.microsoft.com/exchange/services/2006/types" />
              // So we have to check the end of CalendarEventArray tag.
              if (reader.LocalName == XmlElementNames.FreeBusyView) {
                // There is no the end tag of CalendarEventArray, but the reader is reading the end tag of FreeBusyView.
                break;
              } else if (reader.LocalName == XmlElementNames.WorkingHours) {
                // There is no the end tag of CalendarEventArray, but the reader is reading the start tag of WorkingHours.
                await _LoadWorkingHoursFromXml(reader);
                break;
              }

              if (reader.IsStartElementWithNamespace(
                XmlNamespace.Types,
                XmlElementNames.CalendarEvent,
              )) {
                CalendarEvent calendarEvent = CalendarEvent();

                await calendarEvent.LoadFromXml(
                  reader,
                  XmlElementNames.CalendarEvent,
                );

                _calendarEvents.add(calendarEvent);
              }
            } while (!reader.IsEndElementWithNamespace(
              XmlNamespace.Types,
              XmlElementNames.CalendarEventArray,
            ));

            break;
          case XmlElementNames.WorkingHours:
            await _LoadWorkingHoursFromXml(reader);

            break;
        }
      }
    } while (!reader.IsEndElementWithNamespace(
      XmlNamespace.Messages,
      XmlElementNames.FreeBusyView,
    ));
  }

  Future<void> _LoadWorkingHoursFromXml(EwsServiceXmlReader reader) async {
    _workingHours = complex.WorkingHours();
    await _workingHours!.LoadFromXml(reader, reader.LocalName);
  }

  /// <summary>
  /// Gets a collection of calendar events for the attendee.
  /// </summary>
  List<CalendarEvent> get CalendarEvents => _calendarEvents;

  /// <summary>
  /// Gets the free/busy view type that wes retrieved for the attendee.
  /// </summary>
  FreeBusyViewType? get ViewType => _viewType;

  /// <summary>
  /// Gets a collection of merged free/busy status for the attendee.
  /// </summary>
  List<LegacyFreeBusyStatus> get MergedFreeBusyStatus => _mergedFreeBusyStatus;

  /// <summary>
  /// Gets the working hours of the attendee.
  /// </summary>
  complex.WorkingHours? get WorkingHours => _workingHours;
}
