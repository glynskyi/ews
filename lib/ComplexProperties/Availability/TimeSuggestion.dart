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

import 'package:ews/ComplexProperties/Availability/Conflict.dart';
import 'package:ews/ComplexProperties/ComplexProperty.dart';
import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/EwsUtilities.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/ConflictType.dart';
import 'package:ews/Enumerations/SuggestionQuality.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';

/// <summary>
/// Represents an availability time suggestion.
/// </summary>
class TimeSuggestion extends ComplexProperty {
  DateTime? _meetingTime;
  bool _isWorkTime = false;
  SuggestionQuality? _quality;
  final List<Conflict> _conflicts = <Conflict>[];

  /// <summary>
  /// Initializes a new instance of the <see cref="TimeSuggestion"/> class.
  /// </summary>
  TimeSuggestion() : super();

  /// <summary>
  /// Tries to read element from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <returns>True if appropriate element was read.</returns>
  @override
  Future<bool> TryReadElementFromXml(EwsServiceXmlReader reader) async {
    switch (reader.LocalName) {
      case XmlElementNames.MeetingTime:
        _meetingTime =
            await reader.ReadElementValueAsUnbiasedDateTimeScopedToServiceTimeZone();
        return true;
      case XmlElementNames.IsWorkTime:
        _isWorkTime = (await reader.ReadElementValue<bool>()) ?? false;
        return true;
      case XmlElementNames.SuggestionQuality:
        _quality = await reader.ReadElementValue<SuggestionQuality>();
        return true;
      case XmlElementNames.AttendeeConflictDataArray:
        if (!reader.IsEmptyElement) {
          do {
            await reader.Read();

            if (reader.IsStartElement()) {
              Conflict? conflict;

              switch (reader.LocalName) {
                case XmlElementNames.UnknownAttendeeConflictData:
                  conflict = Conflict(ConflictType.UnknownAttendeeConflict);
                  break;
                case XmlElementNames.TooBigGroupAttendeeConflictData:
                  conflict = Conflict(ConflictType.GroupTooBigConflict);
                  break;
                case XmlElementNames.IndividualAttendeeConflictData:
                  conflict = Conflict(ConflictType.IndividualAttendeeConflict);
                  break;
                case XmlElementNames.GroupAttendeeConflictData:
                  conflict = Conflict(ConflictType.GroupConflict);
                  break;
                default:
                  EwsUtilities.Assert(
                    false,
                    "TimeSuggestion.TryReadElementFromXml",
                    "The ${reader.LocalName} element name does not map to any AttendeeConflict descendant.",
                  );
                  break;
              }

              if (conflict != null) {
                await conflict.LoadFromXml(reader, reader.LocalName);

                _conflicts.add(conflict);
              } else {
                await reader.SkipCurrentElement();
              }
            }
          } while (!reader.IsEndElementWithNamespace(
            XmlNamespace.Types,
            XmlElementNames.AttendeeConflictDataArray,
          ));
        }

        return true;
      default:
        return false;
    }
  }

  /// <summary>
  /// Gets the suggested time.
  /// </summary>
  DateTime? get MeetingTime => _meetingTime;

  /// <summary>
  /// Gets a value indicating whether the suggested time is within working hours.
  /// </summary>
  bool get IsWorkTime => _isWorkTime;

  /// <summary>
  /// Gets the quality of the suggestion.
  /// </summary>
  SuggestionQuality? get Quality => _quality;

  /// <summary>
  /// Gets a collection of conflicts at the suggested time.
  /// </summary>
  List<Conflict> get Conflicts => _conflicts;
}
