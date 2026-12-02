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

import 'dart:collection';

import 'package:ews/ComplexProperties/ComplexProperty.dart';
import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/EwsServiceXmlWriter.dart';
import 'package:ews/Core/EwsUtilities.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/DayOfTheWeek.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/Exceptions/ServiceXmlDeserializationException.dart';

/// <summary>
/// Represents a collection of DayOfTheWeek values.
/// </summary>
class DayOfTheWeekCollection extends ComplexProperty
    with IterableMixin<DayOfTheWeek> {
  final List<DayOfTheWeek> _items = <DayOfTheWeek>[];

  /// <summary>
  /// Initializes a new instance of the <see cref="DayOfTheWeekCollection"/> class.
  /// </summary>
  DayOfTheWeekCollection();

  /// <summary>
  /// Convert to string.
  /// </summary>
  /// <param name="separator">The separator.</param>
  /// <returns>String representation of collection.</returns>
  String ToStringWithSeparator(String separator) {
    if (Count == 0) {
      return "";
    } else {
      return _items.map((day) => day.name).join(separator);
    }
  }

  /// <summary>
  /// Loads from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <param name="xmlElementName">Name of the XML element.</param>
  @override
  Future<void> LoadFromXml(
    EwsServiceXmlReader reader,
    String? xmlElementName,
  ) async {
    reader.EnsureCurrentNodeIsStartElementWithNamespace(
      XmlNamespace.Types,
      xmlElementName,
    );
    _ParseEnumValueList(await reader.ReadElementValue<String>(), ' ');
  }

  /// <summary>
  /// Parses a separated list of DayOfTheWeek values into the collection.
  /// </summary>
  /// <param name="value">The value.</param>
  /// <param name="separator">The separator.</param>
  void _ParseEnumValueList(String? value, String separator) {
    if (value == null || value.isEmpty) {
      return;
    }

    for (String enumValue in value.split(separator)) {
      if (enumValue.isEmpty) {
        continue;
      }
      DayOfTheWeek? day = EwsUtilities.Parse<DayOfTheWeek>(enumValue);
      if (day == null) {
        throw ServiceXmlDeserializationException(
          "Invalid DayOfTheWeek value: $enumValue",
        );
      }
      _items.add(day);
    }
  }

  /// <summary>
  /// Writes to XML.
  /// </summary>
  /// <param name="writer">The writer.</param>
  /// <param name="xmlElementName">Name of the XML element.</param>
  @override
  void WriteToXml(EwsServiceXmlWriter writer, String? xmlElementName) {
    String daysOfWeekAsString = ToStringWithSeparator(" ");

    if (daysOfWeekAsString.isNotEmpty) {
      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.DaysOfWeek,
        daysOfWeekAsString,
      );
    }
  }

  /// <summary>
  /// Builds string representation of the collection.
  /// </summary>
  /// <returns>A comma-delimited string representing the collection.</returns>
  @override
  String toString() {
    return ToStringWithSeparator(",");
  }

  /// <summary>
  /// Adds a day to the collection if it is not already present.
  /// </summary>
  /// <param name="dayOfTheWeek">The day to add.</param>
  void Add(DayOfTheWeek dayOfTheWeek) {
    if (!_items.contains(dayOfTheWeek)) {
      _items.add(dayOfTheWeek);
      Changed();
    }
  }

  /// <summary>
  /// Adds multiple days to the collection if they are not already present.
  /// </summary>
  /// <param name="daysOfTheWeek">The days to add.</param>
  void AddRange(Iterable<DayOfTheWeek> daysOfTheWeek) {
    for (DayOfTheWeek dayOfTheWeek in daysOfTheWeek) {
      Add(dayOfTheWeek);
    }
  }

  /// <summary>
  /// Clears the collection.
  /// </summary>
  void Clear() {
    if (Count > 0) {
      _items.clear();
      Changed();
    }
  }

  /// <summary>
  /// Remove a specific day from the collection.
  /// </summary>
  /// <param name="dayOfTheWeek">The day to remove.</param>
  /// <returns>True if the day was removed from the collection, false otherwise.</returns>
  bool Remove(DayOfTheWeek dayOfTheWeek) {
    bool result = _items.remove(dayOfTheWeek);

    if (result) {
      Changed();
    }

    return result;
  }

  /// <summary>
  /// Removes the day at a specific index.
  /// </summary>
  /// <param name="index">The index of the day to remove.</param>
  void RemoveAt(int index) {
    if (index < 0 || index >= Count) {
      throw RangeError.range(index, 0, Count - 1, "index", "IndexIsOutOfRange");
    }

    _items.removeAt(index);
    Changed();
  }

  /// <summary>
  /// Gets the DayOfTheWeek at a specific index in the collection.
  /// </summary>
  /// <param name="index">Index</param>
  /// <returns>DayOfTheWeek at index</returns>
  DayOfTheWeek operator [](int index) => _items[index];

  /// <summary>
  /// Gets the number of days in the collection.
  /// </summary>
  int get Count => _items.length;

  /// <summary>
  /// Gets an enumerator that iterates through the elements of the collection.
  /// </summary>
  /// <returns>An IEnumerator for the collection.</returns>
  @override
  Iterator<DayOfTheWeek> get iterator => _items.iterator;
}
