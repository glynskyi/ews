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
import 'package:ews/Core/EwsServiceXmlWriter.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/DayOfTheWeek.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/misc/Availability/LegacyAvailabilityTimeZoneTime.dart';
import 'package:ews/misc/TimeSpan.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:uuid/uuid.dart';

/// <summary>
/// Represents a time zone as used by GetUserAvailabilityRequest.
/// </summary>
/// <remarks>
/// .NET's TimeZoneInfo has no Dart counterpart. The time zone this instance
/// is built from is either a fixed-offset [tz.TimeZone], a [tz.Location] from
/// the timezone package, or the platform's local time zone; the current
/// daylight saving rule is derived from the offsets those report. The reverse
/// conversion ([ToTimeZoneInfo]) yields a [tz.Location].
/// </remarks>
class LegacyAvailabilityTimeZone extends ComplexProperty {
  TimeSpan _bias = TimeSpan(0);
  LegacyAvailabilityTimeZoneTime? _standardTime;
  LegacyAvailabilityTimeZoneTime? _daylightTime;

  /// <summary>
  /// Initializes a new instance of the <see cref="LegacyAvailabilityTimeZone"/> class.
  /// </summary>
  LegacyAvailabilityTimeZone() : super();

  /// <summary>
  /// Initializes a new instance of the <see cref="LegacyAvailabilityTimeZone"/> class
  /// from a fixed-offset time zone (a time zone with no adjustment rules).
  /// </summary>
  /// <param name="timeZone">The time zone used to initialize this instance.</param>
  LegacyAvailabilityTimeZone.withTimeZone(tz.TimeZone timeZone) : super() {
    _InitializeFromOffsets(timeZone.offset, const []);
  }

  /// <summary>
  /// Initializes a new instance of the <see cref="LegacyAvailabilityTimeZone"/> class
  /// from a timezone package location, using the rule in effect in the year of [now].
  /// </summary>
  /// <param name="location">The time zone used to initialize this instance.</param>
  LegacyAvailabilityTimeZone.withLocation(tz.Location location, [DateTime? now])
    : super() {
    _InitializeFromOffsetFunction(
      (DateTime utc) => location.timeZone(utc.millisecondsSinceEpoch).offset,
      (now ?? DateTime.now()).toUtc().year,
    );
  }

  /// <summary>
  /// Initializes a new instance of the <see cref="LegacyAvailabilityTimeZone"/> class
  /// from the platform's local time zone, using the rule in effect in the year of [now].
  /// </summary>
  LegacyAvailabilityTimeZone.local([DateTime? now]) : super() {
    _InitializeFromOffsetFunction(
      (DateTime utc) => utc.toLocal().timeZoneOffset,
      (now ?? DateTime.now()).toUtc().year,
    );
  }

  /// <summary>
  /// Finds the offset changes of a time zone during the specified year and
  /// initializes this instance from them.
  /// </summary>
  void _InitializeFromOffsetFunction(
    Duration Function(DateTime utc) offsetAt,
    int year,
  ) {
    final changes = <MapEntry<DateTime, Duration>>[];
    final end = DateTime.utc(year + 1);
    DateTime previous = DateTime.utc(year);
    Duration previousOffset = offsetAt(previous);
    final baseOffset = previousOffset;

    // Scan the year hour by hour, then narrow each change down to the minute.
    while (previous.isBefore(end)) {
      final next = previous.add(const Duration(hours: 1));
      final nextOffset = offsetAt(next);
      if (nextOffset != previousOffset) {
        DateTime low = previous;
        DateTime high = next;
        while (high.difference(low) > const Duration(minutes: 1)) {
          final middle = low.add(
            Duration(minutes: high.difference(low).inMinutes ~/ 2),
          );
          if (offsetAt(middle) == previousOffset) {
            low = middle;
          } else {
            high = middle;
          }
        }
        changes.add(MapEntry(high, nextOffset));
      }
      previous = next;
      previousOffset = nextOffset;
    }

    _InitializeFromOffsets(baseOffset, changes);
  }

  /// <summary>
  /// Initializes this instance from a base offset and the offset changes of one year.
  /// </summary>
  void _InitializeFromOffsets(
    Duration baseOffset,
    List<MapEntry<DateTime, Duration>> changes,
  ) {
    Duration standardOffset = baseOffset;
    Duration daylightOffset = baseOffset;
    for (final change in changes) {
      if (change.value < standardOffset) {
        standardOffset = change.value;
      }
      if (change.value > daylightOffset) {
        daylightOffset = change.value;
      }
    }

    // Availability uses the opposite sign for the bias, e.g. if TimeZoneInfo.BaseUtcOffset = 480 than
    // SerializedTimeZone.Bias must be -480.
    _bias = TimeSpan(-standardOffset.inMilliseconds);

    MapEntry<DateTime, Duration>? toDaylight;
    MapEntry<DateTime, Duration>? toStandard;
    if (daylightOffset != standardOffset) {
      for (final change in changes) {
        if (change.value == daylightOffset) {
          toDaylight ??= change;
        } else if (change.value == standardOffset) {
          toStandard ??= change;
        }
      }
    }

    if (toDaylight == null || toStandard == null) {
      // If there are no adjustment rules (which is the case for UTC), we have to come up with two
      // dummy time changes which both have a delta of zero and happen at two hard coded dates. This
      // simulates a time zone in which there are no time changes.
      _daylightTime = LegacyAvailabilityTimeZoneTime()
        ..Delta = TimeSpan(0)
        ..DayOrder = 1
        ..DayOfTheWeek = DayOfTheWeek.Sunday
        ..Month = 10
        ..TimeOfDay = TimeSpan.fromUnitAndValue(TimeSpan.HOURS, 2)
        ..Year = 0;

      _standardTime = LegacyAvailabilityTimeZoneTime()
        ..Delta = TimeSpan(0)
        ..DayOrder = 1
        ..DayOfTheWeek = DayOfTheWeek.Sunday
        ..Month = 3
        ..TimeOfDay = TimeSpan.fromUnitAndValue(TimeSpan.HOURS, 2)
        ..Year = 0;
    } else {
      // The transition times are expressed in the local time in effect
      // before each transition.
      _standardTime = LegacyAvailabilityTimeZoneTime.withTransition(
        toStandard.key.add(daylightOffset),
        TimeSpan(0),
      );

      // Again, TimeZoneInfo and SerializableTime use opposite signs for bias.
      _daylightTime = LegacyAvailabilityTimeZoneTime.withTransition(
        toDaylight.key.add(standardOffset),
        TimeSpan(-(daylightOffset - standardOffset).inMilliseconds),
      );
    }
  }

  /// <summary>
  /// Converts this instance to a time zone (a timezone package [tz.Location]).
  /// </summary>
  /// <returns>The time zone.</returns>
  tz.Location ToTimeZoneInfo() {
    final standardOffset = Duration(milliseconds: -_bias.time);
    final standardZone = tz.TimeZone(
      standardOffset,
      isDst: false,
      abbreviation: "Standard time",
    );

    if (_daylightTime != null &&
        _standardTime != null &&
        _daylightTime!.HasTransitionTime &&
        _standardTime!.HasTransitionTime) {
      final daylightOffset =
          standardOffset - Duration(milliseconds: _daylightTime!.Delta.time);
      final daylightZone = tz.TimeZone(
        daylightOffset,
        isDst: true,
        abbreviation: "Daylight time",
      );

      // TimeZoneInfo adjustment rules apply from DateTime.MinValue to DateTime.MaxValue;
      // a Location needs explicit transitions, so they are generated for a wide range of years.
      final transitions = <MapEntry<int, int>>[];
      for (int year = 1900; year <= 2200; year++) {
        transitions.add(
          MapEntry(
            _daylightTime!
                .ToTransitionDateTime(year)
                .subtract(standardOffset)
                .millisecondsSinceEpoch,
            1,
          ),
        );
        transitions.add(
          MapEntry(
            _standardTime!
                .ToTransitionDateTime(year)
                .subtract(daylightOffset)
                .millisecondsSinceEpoch,
            0,
          ),
        );
      }
      transitions.sort((a, b) => a.key.compareTo(b.key));

      return tz.Location(
        const Uuid().v4(),
        transitions.map((t) => t.key).toList(),
        transitions.map((t) => t.value).toList(),
        [standardZone, daylightZone],
      );
    } else {
      // Create no DST time zone
      return tz.Location(const Uuid().v4(), [], [], [standardZone]);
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
      case XmlElementNames.Bias:
        _bias = TimeSpan.fromUnitAndValue(
          TimeSpan.MINUTES,
          (await reader.ReadElementValue<int>())!,
        );
        return true;
      case XmlElementNames.StandardTime:
        _standardTime = LegacyAvailabilityTimeZoneTime();
        await _standardTime!.LoadFromXml(reader, reader.LocalName);
        return true;
      case XmlElementNames.DaylightTime:
        _daylightTime = LegacyAvailabilityTimeZoneTime();
        await _daylightTime!.LoadFromXml(reader, reader.LocalName);
        return true;
      default:
        return false;
    }
  }

  /// <summary>
  /// Writes the elements to XML.
  /// </summary>
  /// <param name="writer">The writer.</param>
  @override
  void WriteElementsToXml(EwsServiceXmlWriter writer) {
    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.Bias,
      _bias.getTotalMinutes().toInt(),
    );

    _standardTime!.WriteToXml(writer, XmlElementNames.StandardTime);
    _daylightTime!.WriteToXml(writer, XmlElementNames.DaylightTime);
  }

  /// <summary>
  /// Gets the bias (the opposite of the base UTC offset).
  /// </summary>
  TimeSpan get Bias => _bias;

  /// <summary>
  /// Gets the time change to standard time.
  /// </summary>
  LegacyAvailabilityTimeZoneTime? get StandardTime => _standardTime;

  /// <summary>
  /// Gets the time change to daylight time.
  /// </summary>
  LegacyAvailabilityTimeZoneTime? get DaylightTime => _daylightTime;
}
