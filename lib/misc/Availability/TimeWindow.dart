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
import 'package:ews/Core/EwsServiceXmlWriter.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/Exceptions/ArgumentException.dart';
import 'package:ews/Interfaces/ISelfValidate.dart';
import 'package:ews/misc/TimeSpan.dart';
import 'package:intl/intl.dart';

/// <summary>
/// Represents a time period.
/// </summary>
class TimeWindow extends ISelfValidate {
  late DateTime _startTime;
  late DateTime _endTime;

  /// <summary>
  /// Initializes a new instance of the <see cref="TimeWindow"/> class.
  /// </summary>
  TimeWindow.empty();

  /// <summary>
  /// Initializes a new instance of the <see cref="TimeWindow"/> class.
  /// </summary>
  /// <param name="startTime">The start date and time.</param>
  /// <param name="endTime">The end date and time.</param>
  TimeWindow(DateTime startTime, DateTime endTime) {
    _startTime = startTime;
    _endTime = endTime;
  }

  /// <summary>
  /// Gets or sets the start date and time.
  /// </summary>
  DateTime get StartTime => _startTime;

  set StartTime(DateTime value) => _startTime = value;

  /// <summary>
  /// Gets or sets the end date and time.
  /// </summary>
  DateTime get EndTime => _endTime;

  set EndTime(DateTime value) => _endTime = value;

  /// <summary>
  /// Loads from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  Future<void> LoadFromXml(EwsServiceXmlReader reader) async {
    reader.EnsureCurrentNodeIsStartElementWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.Duration,
    );

    _startTime = (await reader.ReadElementValueAsDateTimeWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.StartTime,
    ))!;
    _endTime = (await reader.ReadElementValueAsDateTimeWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.EndTime,
    ))!;

    await reader.ReadEndElementWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.Duration,
    );
  }

  /// <summary>
  /// Writes to XML.
  /// </summary>
  /// <param name="writer">The writer.</param>
  /// <param name="xmlElementName">Name of the XML element.</param>
  /// <param name="startTime">The start time.</param>
  /// <param name="endTime">The end time.</param>
  static void _WriteToXml(
    EwsServiceXmlWriter writer,
    String xmlElementName,
    Object startTime,
    Object endTime,
  ) {
    writer.WriteStartElement(XmlNamespace.Types, xmlElementName);

    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.StartTime,
      startTime,
    );

    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.EndTime,
      endTime,
    );

    writer.WriteEndElement(); // xmlElementName
  }

  /// <summary>
  /// Writes to XML without scoping the dates and without emitting times.
  /// </summary>
  /// <param name="writer">The writer.</param>
  /// <param name="xmlElementName">Name of the XML element.</param>
  void WriteToXmlUnscopedDatesOnly(
    EwsServiceXmlWriter writer,
    String xmlElementName,
  ) {
    final dateOnlyFormat = DateFormat("yyyy-MM-dd'T'00:00:00", "en_US");

    TimeWindow._WriteToXml(
      writer,
      xmlElementName,
      dateOnlyFormat.format(StartTime),
      dateOnlyFormat.format(EndTime),
    );
  }

  /// <summary>
  /// Writes to XML.
  /// </summary>
  /// <param name="writer">The writer.</param>
  /// <param name="xmlElementName">Name of the XML element.</param>
  void WriteToXml(EwsServiceXmlWriter writer, String xmlElementName) {
    TimeWindow._WriteToXml(writer, xmlElementName, StartTime, EndTime);
  }

  /// <summary>
  /// Gets the duration.
  /// </summary>
  TimeSpan get Duration =>
      TimeSpan(_endTime.difference(_startTime).inMilliseconds);

  /// <summary>
  /// Validates this instance.
  /// </summary>
  @override
  void Validate() {
    if (!StartTime.isBefore(EndTime)) {
      throw ArgumentException(
        "The time window's end time must be greater than its start time.",
      );
    }
  }
}
