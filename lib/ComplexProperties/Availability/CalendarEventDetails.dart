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

import 'package:ews/ComplexProperties/ComplexProperty.dart';
import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/XmlElementNames.dart';

/// <summary>
/// Represents the details of a calendar event as returned by the GetUserAvailability operation.
/// </summary>
class CalendarEventDetails extends ComplexProperty {
  String? _storeId;
  String? _subject;
  String? _location;
  bool _isMeeting = false;
  bool _isRecurring = false;
  bool _isException = false;
  bool _isReminderSet = false;
  bool _isPrivate = false;

  /// <summary>
  /// Initializes a new instance of the <see cref="CalendarEventDetails"/> class.
  /// </summary>
  CalendarEventDetails() : super();

  /// <summary>
  /// Attempts to read the element at the reader's current position.
  /// </summary>
  /// <param name="reader">The reader used to read the element.</param>
  /// <returns>True if the element was read, false otherwise.</returns>
  @override
  Future<bool> TryReadElementFromXml(EwsServiceXmlReader reader) async {
    switch (reader.LocalName) {
      case XmlElementNames.ID:
        _storeId = await reader.ReadElementValue<String>();
        return true;
      case XmlElementNames.Subject:
        _subject = await reader.ReadElementValue<String>();
        return true;
      case XmlElementNames.Location:
        _location = await reader.ReadElementValue<String>();
        return true;
      case XmlElementNames.IsMeeting:
        _isMeeting = (await reader.ReadElementValue<bool>()) ?? false;
        return true;
      case XmlElementNames.IsRecurring:
        _isRecurring = (await reader.ReadElementValue<bool>()) ?? false;
        return true;
      case XmlElementNames.IsException:
        _isException = (await reader.ReadElementValue<bool>()) ?? false;
        return true;
      case XmlElementNames.IsReminderSet:
        _isReminderSet = (await reader.ReadElementValue<bool>()) ?? false;
        return true;
      case XmlElementNames.IsPrivate:
        _isPrivate = (await reader.ReadElementValue<bool>()) ?? false;
        return true;
      default:
        return false;
    }
  }

  /// <summary>
  /// Gets the store Id of the calendar event.
  /// </summary>
  String? get StoreId => _storeId;

  /// <summary>
  /// Gets the subject of the calendar event.
  /// </summary>
  String? get Subject => _subject;

  /// <summary>
  /// Gets the location of the calendar event.
  /// </summary>
  String? get Location => _location;

  /// <summary>
  /// Gets a value indicating whether the calendar event is a meeting.
  /// </summary>
  bool get IsMeeting => _isMeeting;

  /// <summary>
  /// Gets a value indicating whether the calendar event is recurring.
  /// </summary>
  bool get IsRecurring => _isRecurring;

  /// <summary>
  /// Gets a value indicating whether the calendar event is an exception in a recurring series.
  /// </summary>
  bool get IsException => _isException;

  /// <summary>
  /// Gets a value indicating whether the calendar event has a reminder set.
  /// </summary>
  bool get IsReminderSet => _isReminderSet;

  /// <summary>
  /// Gets a value indicating whether the calendar event is private.
  /// </summary>
  bool get IsPrivate => _isPrivate;
}
