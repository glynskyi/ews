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

import 'package:ews/ComplexProperties/Availability/TimeSuggestion.dart';
import 'package:ews/ComplexProperties/ComplexProperty.dart';
import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/SuggestionQuality.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';

/// <summary>
/// Represents a suggestion for a specific date.
/// </summary>
class Suggestion extends ComplexProperty {
  DateTime? _date;
  SuggestionQuality? _quality;
  final List<TimeSuggestion> _timeSuggestions = <TimeSuggestion>[];

  /// <summary>
  /// Initializes a new instance of the <see cref="Suggestion"/> class.
  /// </summary>
  Suggestion() : super();

  /// <summary>
  /// Tries to read element from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <returns>True if appropriate element was read.</returns>
  @override
  Future<bool> TryReadElementFromXml(EwsServiceXmlReader reader) async {
    switch (reader.LocalName) {
      case XmlElementNames.Date:
        // The date that is returned by Availability is unscoped.
        DateTime tempDate = DateTime.parse(
          (await reader.ReadElementValue<String>())!.trim(),
        );

        // DateTime.Parse converts a biased value (with "Z" or an offset) to
        // local time and the kind is then dropped (unspecified); a local Dart
        // DateTime carries the same wall-clock components.
        _date = tempDate.isUtc ? tempDate.toLocal() : tempDate;

        return true;
      case XmlElementNames.DayQuality:
        _quality = await reader.ReadElementValue<SuggestionQuality>();
        return true;
      case XmlElementNames.SuggestionArray:
        if (!reader.IsEmptyElement) {
          do {
            await reader.Read();

            if (reader.IsStartElementWithNamespace(
              XmlNamespace.Types,
              XmlElementNames.Suggestion,
            )) {
              TimeSuggestion timeSuggestion = TimeSuggestion();

              await timeSuggestion.LoadFromXml(reader, reader.LocalName);

              _timeSuggestions.add(timeSuggestion);
            }
          } while (!reader.IsEndElementWithNamespace(
            XmlNamespace.Types,
            XmlElementNames.SuggestionArray,
          ));
        }

        return true;
      default:
        return false;
    }
  }

  /// <summary>
  /// Gets the date and time of the suggestion.
  /// </summary>
  DateTime? get Date => _date;

  /// <summary>
  /// Gets the quality of the suggestion.
  /// </summary>
  SuggestionQuality? get Quality => _quality;

  /// <summary>
  /// Gets a collection of suggested times within the suggested day.
  /// </summary>
  List<TimeSuggestion> get TimeSuggestions => _timeSuggestions;
}
