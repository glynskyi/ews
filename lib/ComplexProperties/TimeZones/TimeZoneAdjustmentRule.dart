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

import 'package:timezone/timezone.dart' as tz;

/// <summary>
/// Dart counterpart of System.TimeZoneInfo.TransitionTime: the (recurring) local
/// wall-clock time at which a daylight saving time transition happens.
/// </summary>
/// <remarks>
/// [DayOfWeek] uses Dart's weekday numbering ([DateTime.monday] .. [DateTime.sunday]).
/// [Week] ranges from 1 to 5, 5 meaning the last week of the month, like .NET.
/// </remarks>
class TimeZoneTransitionTime {
  /// <summary>
  /// Gets the local time of day (in the period being left) of the transition.
  /// </summary>
  final Duration TimeOfDay;

  /// <summary>
  /// Gets the month (1-12) of the transition.
  /// </summary>
  final int Month;

  /// <summary>
  /// Gets the week of the month (1-5, 5 = last) of a floating rule.
  /// </summary>
  final int Week;

  /// <summary>
  /// Gets the day of the month of a fixed rule.
  /// </summary>
  final int Day;

  /// <summary>
  /// Gets the day of the week (DateTime.monday..DateTime.sunday) of a floating rule.
  /// </summary>
  final int DayOfWeek;

  /// <summary>
  /// Gets a value indicating whether the transition occurs on a fixed date.
  /// </summary>
  final bool IsFixedDateRule;

  /// <summary>
  /// Creates a transition that occurs on a fixed day of a month.
  /// </summary>
  const TimeZoneTransitionTime.CreateFixedDateRule(
    this.TimeOfDay,
    this.Month,
    this.Day,
  ) : Week = 1,
      DayOfWeek = DateTime.sunday,
      IsFixedDateRule = true;

  /// <summary>
  /// Creates a transition that occurs on the Nth (or last) week day of a month.
  /// </summary>
  const TimeZoneTransitionTime.CreateFloatingDateRule(
    this.TimeOfDay,
    this.Month,
    this.Week,
    this.DayOfWeek,
  ) : Day = 1,
      IsFixedDateRule = false;

  /// <summary>
  /// Gets the local wall-clock date and time (as UTC fields) at which this transition
  /// occurs in the specified year.
  /// </summary>
  DateTime GetOccurrence(int year) {
    final daysInMonth = TimeZoneRuleConverter.DaysInMonth(year, Month);
    int day;
    if (IsFixedDateRule) {
      day = Day > daysInMonth ? daysInMonth : Day;
    } else if (Week >= 5) {
      final lastWeekday = DateTime.utc(year, Month, daysInMonth).weekday;
      day = daysInMonth - ((lastWeekday - DayOfWeek + 7) % 7);
    } else {
      final firstWeekday = DateTime.utc(year, Month, 1).weekday;
      day = 1 + ((DayOfWeek - firstWeekday + 7) % 7) + (Week - 1) * 7;
    }
    return DateTime.utc(year, Month, day).add(TimeOfDay);
  }

  @override
  bool operator ==(Object other) =>
      other is TimeZoneTransitionTime &&
      other.IsFixedDateRule == IsFixedDateRule &&
      other.TimeOfDay == TimeOfDay &&
      other.Month == Month &&
      (IsFixedDateRule
          ? other.Day == Day
          : other.Week == Week && other.DayOfWeek == DayOfWeek);

  @override
  int get hashCode => Object.hash(
    IsFixedDateRule,
    TimeOfDay,
    Month,
    IsFixedDateRule ? Day : Week,
    IsFixedDateRule ? 0 : DayOfWeek,
  );

  @override
  String toString() => IsFixedDateRule
      ? "Fixed(month: $Month, day: $Day, time: $TimeOfDay)"
      : "Floating(month: $Month, week: $Week, dayOfWeek: $DayOfWeek, time: $TimeOfDay)";
}

/// <summary>
/// Dart counterpart of System.TimeZoneInfo.AdjustmentRule.
/// </summary>
/// <remarks>
/// Unlike .NET, [DateStart] and [DateEnd] are local wall-clock date/times (stored as
/// UTC fields) and [DateEnd] is exclusive; null stands for DateTime.MinValue /
/// DateTime.MaxValue. [StandardOffset] is the rule's own standard offset to UTC
/// (.NET's BaseUtcOffset + BaseUtcOffsetDelta), so rules can also describe changes
/// of the standard offset.
/// </remarks>
class TimeZoneAdjustmentRule {
  /// <summary>
  /// Gets the local date/time from which the rule applies (null = since ever).
  /// </summary>
  final DateTime? DateStart;

  /// <summary>
  /// Gets the local date/time until which the rule applies, exclusive (null = forever).
  /// </summary>
  final DateTime? DateEnd;

  /// <summary>
  /// Gets the standard offset to UTC while the rule is in effect.
  /// </summary>
  final Duration StandardOffset;

  /// <summary>
  /// Gets the amount of time added to the standard offset during daylight saving time.
  /// </summary>
  final Duration DaylightDelta;

  /// <summary>
  /// Gets the transition to daylight saving time (null when there is none).
  /// </summary>
  final TimeZoneTransitionTime? DaylightTransitionStart;

  /// <summary>
  /// Gets the transition back to standard time (null when there is none).
  /// </summary>
  final TimeZoneTransitionTime? DaylightTransitionEnd;

  /// <summary>
  /// Creates an adjustment rule.
  /// </summary>
  const TimeZoneAdjustmentRule(
    this.DateStart,
    this.DateEnd,
    this.StandardOffset,
    this.DaylightDelta,
    this.DaylightTransitionStart,
    this.DaylightTransitionEnd,
  );

  /// <summary>
  /// Creates an adjustment rule without daylight saving time.
  /// </summary>
  const TimeZoneAdjustmentRule.Standard(
    this.DateStart,
    this.DateEnd,
    this.StandardOffset,
  ) : DaylightDelta = Duration.zero,
      DaylightTransitionStart = null,
      DaylightTransitionEnd = null;

  /// <summary>
  /// Gets a value indicating whether the rule observes daylight saving time.
  /// </summary>
  bool get SupportsDaylight =>
      DaylightDelta != Duration.zero &&
      DaylightTransitionStart != null &&
      DaylightTransitionEnd != null;

  /// <summary>
  /// Gets a value indicating whether the local wall-clock time is in daylight saving time.
  /// </summary>
  bool IsDaylightSavingTime(DateTime wallClock) {
    if (!SupportsDaylight) {
      return false;
    }
    final start = DaylightTransitionStart!.GetOccurrence(wallClock.year);
    final end = DaylightTransitionEnd!.GetOccurrence(wallClock.year);
    if (start.isBefore(end)) {
      return !wallClock.isBefore(start) && wallClock.isBefore(end);
    } else {
      // Southern hemisphere: daylight saving time spans the turn of the year.
      return !wallClock.isBefore(start) || wallClock.isBefore(end);
    }
  }

  /// <summary>
  /// Gets the offset to UTC in effect at the given local wall-clock time.
  /// </summary>
  Duration GetUtcOffset(DateTime wallClock) => IsDaylightSavingTime(wallClock)
      ? StandardOffset + DaylightDelta
      : StandardOffset;

  @override
  String toString() =>
      "AdjustmentRule($DateStart - $DateEnd, std: $StandardOffset, delta: $DaylightDelta, "
      "start: $DaylightTransitionStart, end: $DaylightTransitionEnd)";
}

/// <summary>
/// A set of adjustment rules plus the base offset of a time zone; the Dart
/// counterpart of the data of a System.TimeZoneInfo.
/// </summary>
class TimeZoneRuleSet {
  /// <summary>
  /// The base (current standard) offset to UTC.
  /// </summary>
  final Duration BaseUtcOffset;

  /// <summary>
  /// The adjustment rules, in chronological order.
  /// </summary>
  final List<TimeZoneAdjustmentRule> AdjustmentRules;

  /// <summary>
  /// Creates a rule set.
  /// </summary>
  TimeZoneRuleSet(this.BaseUtcOffset, this.AdjustmentRules);
}

/// <summary>
/// Converts between timezone package [tz.Location]s (the Dart-side TimeZoneInfo)
/// and adjustment rules.
/// </summary>
class TimeZoneRuleConverter {
  TimeZoneRuleConverter._();

  /// <summary>
  /// The first year for which transitions are generated by [ToLocation].
  /// </summary>
  static const int DefaultFirstYear = 1900;

  /// <summary>
  /// The last year for which transitions are generated by [ToLocation].
  /// </summary>
  static const int DefaultLastYear = 2200;

  // The last year with explicit transitions in the timezone package database.
  static const int _LastDatabaseYear = 2037;

  // DateTime.MinValue counterpart, in milliseconds since epoch.
  static const int _minInstant = -8640000000000000;

  /// <summary>
  /// Gets the number of days in a month.
  /// </summary>
  static int DaysInMonth(int year, int month) =>
      DateTime.utc(year, month + 1, 0).day;

  /// <summary>
  /// Builds a [tz.Location] that observes the specified rules. Rules apply from
  /// DateTime.MinValue to DateTime.MaxValue in .NET; a Location needs explicit
  /// transitions, so they are generated from [firstYear] to [lastYear].
  /// </summary>
  static tz.Location ToLocation(
    String name,
    TimeZoneRuleSet ruleSet, {
    String standardName = "Standard",
    String daylightName = "Daylight",
    int firstYear = DefaultFirstYear,
    int lastYear = DefaultLastYear,
  }) {
    final zones = <tz.TimeZone>[];
    int zoneIndex(Duration offset, bool isDst) {
      final zone = tz.TimeZone(
        offset,
        isDst: isDst,
        abbreviation: isDst ? daylightName : standardName,
      );
      int index = zones.indexOf(zone);
      if (index < 0) {
        zones.add(zone);
        index = zones.length - 1;
      }
      return index;
    }

    final rules = ruleSet.AdjustmentRules;
    if (rules.isEmpty) {
      return tz.Location(
        name,
        [_minInstant],
        [zoneIndex(ruleSet.BaseUtcOffset, false)],
        zones,
      );
    }

    // UTC instants at which each rule starts.
    final ruleStarts = <int>[
      for (final rule in rules)
        rule.DateStart == null
            ? _minInstant
            : rule.DateStart!
                  .subtract(rule.GetUtcOffset(rule.DateStart!))
                  .millisecondsSinceEpoch,
    ];

    final events = <MapEntry<int, int>>[];
    for (int i = 0; i < rules.length; i++) {
      final rule = rules[i];
      final startMs = ruleStarts[i];
      final endMs = i + 1 < rules.length ? ruleStarts[i + 1] : 8640000000000000;
      if (startMs >= endMs) {
        continue;
      }

      final initialIsDst =
          rule.DateStart != null && rule.IsDaylightSavingTime(rule.DateStart!);
      events.add(
        MapEntry(
          startMs,
          zoneIndex(
            initialIsDst
                ? rule.StandardOffset + rule.DaylightDelta
                : rule.StandardOffset,
            initialIsDst,
          ),
        ),
      );

      if (!rule.SupportsDaylight) {
        continue;
      }

      int fromYear = rule.DateStart?.year ?? firstYear;
      int toYear = rule.DateEnd?.year ?? lastYear;
      if (fromYear < firstYear) fromYear = firstYear;
      if (toYear > lastYear) toYear = lastYear;

      final daylightOffset = rule.StandardOffset + rule.DaylightDelta;
      for (int year = fromYear; year <= toYear; year++) {
        final toDaylight = rule.DaylightTransitionStart!
            .GetOccurrence(year)
            .subtract(rule.StandardOffset)
            .millisecondsSinceEpoch;
        final toStandard = rule.DaylightTransitionEnd!
            .GetOccurrence(year)
            .subtract(daylightOffset)
            .millisecondsSinceEpoch;
        if (toDaylight > startMs && toDaylight < endMs) {
          events.add(MapEntry(toDaylight, zoneIndex(daylightOffset, true)));
        }
        if (toStandard > startMs && toStandard < endMs) {
          events.add(
            MapEntry(toStandard, zoneIndex(rule.StandardOffset, false)),
          );
        }
      }
    }

    events.sort((a, b) => a.key.compareTo(b.key));

    final transitionAt = <int>[];
    final transitionZone = <int>[];
    for (final event in events) {
      if (transitionZone.isNotEmpty && transitionZone.last == event.value) {
        continue;
      }
      transitionAt.add(event.key);
      transitionZone.add(event.value);
    }

    return tz.Location(name, transitionAt, transitionZone, zones);
  }

  /// <summary>
  /// Derives adjustment rules from the transitions of a [tz.Location], the way
  /// TimeZoneInfo.GetAdjustmentRules() describes a Windows time zone. Years with
  /// exactly one switch to and one switch back from daylight saving time become
  /// recurring rules (merged across consecutive years when they recur identically);
  /// any other offset change is kept exactly, as a rule starting at that moment.
  /// </summary>
  /// <param name="location">The location.</param>
  /// <param name="startYear">The first year to describe; earlier years use the first rule.</param>
  static TimeZoneRuleSet FromLocation(
    tz.Location location, {
    int startYear = 1970,
  }) {
    // Collect the actual offset changes, bucketed by the local year in which they occur.
    final changesByYear = <int, List<_OffsetChange>>{};
    int lastChangeYear = startYear;
    for (int i = 0; i < location.transitionAt.length; i++) {
      final at = location.transitionAt[i];
      if (at <= _minInstant) {
        continue;
      }
      final previous = location.lookupTimeZone(at - 1).timeZone.offset;
      final next = location.zones[location.transitionZone[i]].offset;
      if (previous == next) {
        continue;
      }
      final change = _OffsetChange(at, previous, next);
      final year = change.WallBefore.year;
      if (year < startYear) {
        continue;
      }
      changesByYear.putIfAbsent(year, () => <_OffsetChange>[]).add(change);
      if (year > lastChangeYear) {
        lastChangeYear = year;
      }
    }

    final runs = <_Run>[];
    _Run? current;

    void startStandardRun(DateTime start, Duration offset) {
      current = _Run.standard(start, offset);
      runs.add(current!);
    }

    Duration offsetAt(DateTime utc) =>
        location.lookupTimeZone(utc.millisecondsSinceEpoch).timeZone.offset;

    // The timezone package database lists transitions up to 2037 only, after which
    // the last rules keep applying. When the changes stop earlier, the time zone
    // abolished them: describe one more year so the last rule ends.
    final int lastYear = lastChangeYear >= _LastDatabaseYear
        ? lastChangeYear
        : lastChangeYear + 1;

    for (int year = startYear; year <= lastYear; year++) {
      final yearStart = DateTime.utc(year);
      final changes = changesByYear[year] ?? const <_OffsetChange>[];

      if (changes.isEmpty) {
        final offset = offsetAt(DateTime.utc(year, 7, 1));
        if (current == null ||
            current!.SupportsDaylight ||
            current!.StandardOffset != offset) {
          startStandardRun(yearStart, offset);
        }
        continue;
      }

      final regular =
          changes.length == 2 &&
          changes[0].Before == changes[1].After &&
          changes[0].After == changes[1].Before;
      if (regular) {
        final daylightOffset = changes[0].Before > changes[0].After
            ? changes[0].Before
            : changes[0].After;
        final standardOffset = changes[0].Before > changes[0].After
            ? changes[0].After
            : changes[0].Before;
        final toDaylight = changes.firstWhere((c) => c.After == daylightOffset);
        final toStandard = changes.firstWhere((c) => c.After == standardOffset);
        final startCandidates = _Candidates(toDaylight.WallBefore);
        final endCandidates = _Candidates(toStandard.WallBefore);
        final delta = daylightOffset - standardOffset;

        if (current != null &&
            current!.SupportsDaylight &&
            current!.StandardOffset == standardOffset &&
            current!.DaylightDelta == delta) {
          final narrowedStart = current!.StartCandidates
              .where(startCandidates.contains)
              .toList();
          final narrowedEnd = current!.EndCandidates
              .where(endCandidates.contains)
              .toList();
          if (narrowedStart.isNotEmpty && narrowedEnd.isNotEmpty) {
            current!.StartCandidates = narrowedStart;
            current!.EndCandidates = narrowedEnd;
            continue;
          }
        }

        current = _Run(
          yearStart,
          standardOffset,
          delta,
          startCandidates,
          endCandidates,
        );
        runs.add(current!);
        continue;
      }

      // Irregular year: keep every offset change exactly.
      final initialOffset = changes.first.Before;
      if (current == null ||
          current!.SupportsDaylight ||
          current!.StandardOffset != initialOffset) {
        startStandardRun(yearStart, initialOffset);
      }
      for (final change in changes) {
        startStandardRun(change.WallAfter, change.After);
      }
    }

    if (runs.isEmpty) {
      return TimeZoneRuleSet(offsetAt(DateTime.now().toUtc()), []);
    }

    if (runs.length == 1 && !runs.single.SupportsDaylight) {
      return TimeZoneRuleSet(runs.single.StandardOffset, []);
    }

    final rules = <TimeZoneAdjustmentRule>[];
    for (int i = 0; i < runs.length; i++) {
      final run = runs[i];
      final start = i == 0 ? null : run.Start;
      final end = i + 1 < runs.length ? runs[i + 1].Start : null;
      rules.add(
        run.SupportsDaylight
            ? TimeZoneAdjustmentRule(
                start,
                end,
                run.StandardOffset,
                run.DaylightDelta,
                run.StartCandidates.first,
                run.EndCandidates.first,
              )
            : TimeZoneAdjustmentRule.Standard(start, end, run.StandardOffset),
      );
    }

    return TimeZoneRuleSet(runs.last.StandardOffset, rules);
  }

  /// <summary>
  /// Gets the transition rules that describe a transition at the given local time,
  /// most specific first: last week day of the month, Nth week day, fixed date.
  /// </summary>
  static List<TimeZoneTransitionTime> _Candidates(DateTime wallClock) {
    final timeOfDay = Duration(
      hours: wallClock.hour,
      minutes: wallClock.minute,
      seconds: wallClock.second,
    );
    final daysInMonth = DaysInMonth(wallClock.year, wallClock.month);
    final candidates = <TimeZoneTransitionTime>[];
    if (wallClock.day + 7 > daysInMonth) {
      candidates.add(
        TimeZoneTransitionTime.CreateFloatingDateRule(
          timeOfDay,
          wallClock.month,
          5,
          wallClock.weekday,
        ),
      );
    }
    final week = (wallClock.day - 1) ~/ 7 + 1;
    if (week <= 4) {
      candidates.add(
        TimeZoneTransitionTime.CreateFloatingDateRule(
          timeOfDay,
          wallClock.month,
          week,
          wallClock.weekday,
        ),
      );
    }
    candidates.add(
      TimeZoneTransitionTime.CreateFixedDateRule(
        timeOfDay,
        wallClock.month,
        wallClock.day,
      ),
    );
    return candidates;
  }
}

class _OffsetChange {
  final int At;
  final Duration Before;
  final Duration After;

  _OffsetChange(this.At, this.Before, this.After);

  /// The local wall-clock time just before the change (what .NET's TransitionTime describes).
  DateTime get WallBefore =>
      DateTime.fromMillisecondsSinceEpoch(At, isUtc: true).add(Before);

  /// The local wall-clock time right after the change.
  DateTime get WallAfter =>
      DateTime.fromMillisecondsSinceEpoch(At, isUtc: true).add(After);
}

class _Run {
  final DateTime Start;
  final Duration StandardOffset;
  final Duration DaylightDelta;
  List<TimeZoneTransitionTime> StartCandidates;
  List<TimeZoneTransitionTime> EndCandidates;

  _Run(
    this.Start,
    this.StandardOffset,
    this.DaylightDelta,
    this.StartCandidates,
    this.EndCandidates,
  );

  _Run.standard(this.Start, this.StandardOffset)
    : DaylightDelta = Duration.zero,
      StartCandidates = const [],
      EndCandidates = const [];

  bool get SupportsDaylight => DaylightDelta != Duration.zero;
}
