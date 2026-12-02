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
import 'package:ews/ComplexProperties/TimeChangeRecurrence.dart';
import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/EwsServiceXmlWriter.dart';
import 'package:ews/Core/EwsUtilities.dart';
import 'package:ews/Core/XmlAttributeNames.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/misc/Time.dart' as misc;
import 'package:ews/misc/TimeSpan.dart';

/// <summary>
/// Represents a change of time for a time zone.
/// </summary>
class TimeChange extends ComplexProperty {
  String? _timeZoneName;
  TimeSpan? _offset;
  misc.Time? _time;
  DateTime? _absoluteDate;
  TimeChangeRecurrence? _recurrence;

  /// <summary>
  /// Initializes a new instance of the <see cref="TimeChange"/> class.
  /// </summary>
  TimeChange() : super();

  /// <summary>
  /// Initializes a new instance of the <see cref="TimeChange"/> class.
  /// </summary>
  /// <param name="offset">The offset since the beginning of the year when the change occurs.</param>
  TimeChange.withOffset(TimeSpan offset) : super() {
    _offset = offset;
  }

  /// <summary>
  /// Initializes a new instance of the <see cref="TimeChange"/> class.
  /// </summary>
  /// <param name="offset">The offset since the beginning of the year when the change occurs.</param>
  /// <param name="time">The time at which the change occurs.</param>
  TimeChange.withOffsetAndTime(TimeSpan offset, misc.Time time) : super() {
    _offset = offset;
    _time = time;
  }

  /// <summary>
  /// Gets or sets the name of the associated time zone.
  /// </summary>
  String? get TimeZoneName => _timeZoneName;

  set TimeZoneName(String? value) {
    if (CanSetFieldValue(_timeZoneName, value)) {
      _timeZoneName = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets the offset since the beginning of the year when the change occurs.
  /// </summary>
  TimeSpan? get Offset => _offset;

  set Offset(TimeSpan? value) {
    if (CanSetFieldValue(_offset, value)) {
      _offset = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets the time at which the change occurs.
  /// </summary>
  misc.Time? get Time => _time;

  set Time(misc.Time? value) {
    if (CanSetFieldValue(_time, value)) {
      _time = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets the absolute date at which the change occurs. AbsoluteDate and Recurrence are mutually exclusive; setting one resets the other.
  /// </summary>
  DateTime? get AbsoluteDate => _absoluteDate;

  set AbsoluteDate(DateTime? value) {
    if (CanSetFieldValue(_absoluteDate, value)) {
      _absoluteDate = value;
      Changed();
      if (_absoluteDate != null) {
        _recurrence = null;
      }
    }
  }

  /// <summary>
  /// Gets or sets the recurrence pattern defining when the change occurs. Recurrence and AbsoluteDate are mutually exclusive; setting one resets the other.
  /// </summary>
  TimeChangeRecurrence? get Recurrence => _recurrence;

  set Recurrence(TimeChangeRecurrence? value) {
    if (CanSetFieldValue(_recurrence, value)) {
      _recurrence = value;
      Changed();
      if (_recurrence != null) {
        _absoluteDate = null;
      }
    }
  }

  /// <summary>
  /// Tries to read element from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <returns>True if element was read.</returns>
  @override
  Future<bool> TryReadElementFromXml(EwsServiceXmlReader reader) async {
    switch (reader.LocalName) {
      case XmlElementNames.Offset:
        _offset = EwsUtilities.XSDurationToTimeSpan(
          (await reader.ReadElementValue<String>())!,
        );
        return true;
      case XmlElementNames.RelativeYearlyRecurrence:
        Recurrence = TimeChangeRecurrence();
        await Recurrence!.LoadFromXml(reader, reader.LocalName);
        return true;
      case XmlElementNames.AbsoluteDate:
        DateTime dateTime = DateTime.parse(
          (await reader.ReadElementValue<String>())!,
        );

        // TODO: BUG
        _absoluteDate = dateTime;
        //                    this.absoluteDate = new DateTime(dateTime.ToUniversalTime().Ticks, DateTimeKind.Unspecified);
        return true;
      case XmlElementNames.Time:
        // xs:time, e.g. "02:00:00" (DateTime.Parse in C# accepts a time only).
        final timeParts = (await reader.ReadElementValue<String>())!
            .trim()
            .split(RegExp(r'[:.+Z-]'));
        _time = misc.Time.fromParts(
          int.parse(timeParts[0]),
          int.parse(timeParts[1]),
          timeParts.length > 2 ? int.parse(timeParts[2]) : 0,
        );
        return true;
      default:
        return false;
    }
  }

  /// <summary>
  /// Reads the attributes from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  @override
  void ReadAttributesFromXml(EwsServiceXmlReader reader) {
    _timeZoneName = reader.ReadAttributeValue(XmlAttributeNames.TimeZoneName);
  }

  /// <summary>
  /// Writes the attributes to XML.
  /// </summary>
  /// <param name="writer">The writer.</param>
  @override
  void WriteAttributesToXml(EwsServiceXmlWriter writer) {
    writer.WriteAttributeValue(XmlAttributeNames.TimeZoneName, TimeZoneName);
  }

  /// <summary>
  /// Writes elements to XML.
  /// </summary>
  /// <param name="writer">The writer.</param>
  @override
  void WriteElementsToXml(EwsServiceXmlWriter writer) {
    if (Offset != null) {
      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.Offset,
        EwsUtilities.TimeSpanToXSDuration(Offset!),
      );
    }

    if (Recurrence != null) {
      Recurrence!.WriteToXml(writer, XmlElementNames.RelativeYearlyRecurrence);
    }

    if (AbsoluteDate != null) {
      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.AbsoluteDate,
        EwsUtilities.DateTimeToXSDate(AbsoluteDate!),
      );
      // todo : review absolute date conversation
      //                    EwsUtilities.DateTimeToXSDate(new DateTime(this.AbsoluteDate.Value.Ticks, DateTimeKind.Unspecified)));
    }

    if (Time != null) {
      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.Time,
        Time!.ToXSTime(),
      );
    }
  }
}
