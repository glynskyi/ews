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
import 'package:ews/ComplexProperties/TimeZones/AbsoluteDateTransition.dart';
import 'package:ews/ComplexProperties/TimeZones/TimeZoneAdjustmentRule.dart';
import 'package:ews/ComplexProperties/TimeZones/TimeZonePeriod.dart';
import 'package:ews/ComplexProperties/TimeZones/TimeZoneTransition.dart';
import 'package:ews/ComplexProperties/TimeZones/TimeZoneTransitionGroup.dart';
import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/EwsServiceXmlWriter.dart';
import 'package:ews/Core/ExchangeService.dart';
import 'package:ews/Core/XmlAttributeNames.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/ExchangeVersion.dart';
import 'package:ews/Enumerations/TraceFlags.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/Exceptions/ServiceLocalException.dart';
import 'package:ews/misc/StringUtils.dart';
import 'package:ews/misc/TimeSpan.dart';
import 'package:timezone/timezone.dart' as tz;

/// <summary>
/// Represents a time zone as defined by the EWS schema.
/// </summary>
class TimeZoneDefinition extends ComplexProperty {
  /// <summary>
  /// Prefix for generated ids.
  /// </summary>
  static const String _NoIdPrefix = "NoId_";

  String? _name;

  String? _id;

  final Map<String?, TimeZonePeriod> _periods = <String?, TimeZonePeriod>{};

  final Map<String?, TimeZoneTransitionGroup> _transitionGroups =
      <String?, TimeZoneTransitionGroup>{};

  final List<TimeZoneTransition> _transitions = <TimeZoneTransition>[];

  /// <summary>
  /// Compares the transitions.
  /// </summary>
  /// <param name="x">The first transition.</param>
  /// <param name="y">The second transition.</param>
  /// <returns>A negative number if x is less than y, 0 if x and y are equal, a positive number if x is greater than y.</returns>
  int _CompareTransitions(TimeZoneTransition x, TimeZoneTransition y) {
    if (x == y) {
      return 0;
    } else if (x.runtimeType == TimeZoneTransition) {
      return -1;
    } else if (y.runtimeType == TimeZoneTransition) {
      return 1;
    } else {
      AbsoluteDateTransition firstTransition = x as AbsoluteDateTransition;
      AbsoluteDateTransition secondTransition = y as AbsoluteDateTransition;

      return firstTransition.DateTime!.compareTo(secondTransition.DateTime!);
    }
  }

  /// <summary>
  /// Initializes a new instance of the <see cref="TimeZoneDefinition"/> class.
  /// </summary>
  TimeZoneDefinition() : super();

  /// <summary>
  /// Initializes a new instance of the <see cref="TimeZoneDefinition"/> class.
  /// </summary>
  /// <param name="timeZoneInfo">The time zone info used to initialize this definition.</param>
  /// <remarks>
  /// A timezone package [tz.TimeZone] is a fixed offset with no Id and no adjustment
  /// rules; its abbreviation is used as Id and Name. Use [TimeZoneDefinition.withLocation]
  /// for a time zone that observes daylight saving time.
  /// </remarks>
  TimeZoneDefinition.withTimeZone(tz.TimeZone timeZoneInfo) {
    _InitializeFromRules(
      timeZoneInfo.abbreviation,
      timeZoneInfo.abbreviation,
      TimeZoneRuleSet(timeZoneInfo.offset, const []),
    );
  }

  /// <summary>
  /// Initializes a new instance of the <see cref="TimeZoneDefinition"/> class from a
  /// timezone package [tz.Location], the Dart counterpart of TimeZoneInfo.
  /// </summary>
  /// <param name="location">The time zone used to initialize this definition.</param>
  /// <param name="id">The Id to use; defaults to the location's name. Exchange identifies time zones by their Windows Id (e.g. "Pacific Standard Time").</param>
  /// <param name="name">The display name to use; defaults to the Id.</param>
  /// <param name="startYear">The first year whose rules are described; earlier years use the first rule.</param>
  TimeZoneDefinition.withLocation(
    tz.Location location, {
    String? id,
    String? name,
    int startYear = 1970,
  }) {
    _InitializeFromRules(
      id ?? location.name,
      name ?? id ?? location.name,
      TimeZoneRuleConverter.FromLocation(location, startYear: startYear),
    );
  }

  /// <summary>
  /// Initializes a new instance of the <see cref="TimeZoneDefinition"/> class from a
  /// set of adjustment rules (the data of a TimeZoneInfo).
  /// </summary>
  /// <param name="id">The Id of the time zone.</param>
  /// <param name="name">The display name of the time zone.</param>
  /// <param name="ruleSet">The base offset and adjustment rules.</param>
  TimeZoneDefinition.withRules(
    String? id,
    String? name,
    TimeZoneRuleSet ruleSet,
  ) {
    _InitializeFromRules(id, name, ruleSet);
  }

  void _InitializeFromRules(String? id, String? name, TimeZoneRuleSet ruleSet) {
    Id = id;
    Name = name;

    // TimeZoneInfo only supports one standard period, which bias is the time zone's base
    // offset to UTC.
    TimeZonePeriod standardPeriod = TimeZonePeriod();
    standardPeriod.Id = TimeZonePeriod.StandardPeriodId;
    standardPeriod.Name = TimeZonePeriod.StandardPeriodName;
    standardPeriod.Bias = TimeSpan(-ruleSet.BaseUtcOffset.inMilliseconds);

    List<TimeZoneAdjustmentRule> adjustmentRules = ruleSet.AdjustmentRules;

    TimeZoneTransition transitionToStandardPeriod =
        TimeZoneTransition.withTimeZonePeriod(this, standardPeriod);

    if (adjustmentRules.isEmpty) {
      _periods[standardPeriod.Id] = standardPeriod;

      // If the time zone info doesn't support Daylight Saving Time, we just need to
      // create one transition to one group with one transition to the standard period.
      TimeZoneTransitionGroup transitionGroup = TimeZoneTransitionGroup.withId(
        this,
        "0",
      );
      transitionGroup.Transitions.add(transitionToStandardPeriod);

      _transitionGroups[transitionGroup.Id] = transitionGroup;

      TimeZoneTransition initialTransition =
          TimeZoneTransition.withTimeZoneTransitionGroup(this, transitionGroup);

      _transitions.add(initialTransition);
    } else {
      for (int i = 0; i < adjustmentRules.length; i++) {
        TimeZoneTransitionGroup transitionGroup =
            TimeZoneTransitionGroup.withId(
              this,
              _transitionGroups.length.toString(),
            );
        transitionGroup.InitializeFromAdjustmentRule(
          adjustmentRules[i],
          standardPeriod,
        );

        _transitionGroups[transitionGroup.Id] = transitionGroup;

        TimeZoneTransition transition;

        if (i == 0) {
          // If the first adjustment rule's start date in not undefined (DateTime.MinValue)
          // we need to add a dummy group with a single, simple transition to the Standard
          // period and a group containing the transitions mapping to the adjustment rule.
          if (adjustmentRules[i].DateStart != null) {
            TimeZoneTransition transitionToDummyGroup =
                TimeZoneTransition.withTimeZoneTransitionGroup(
                  this,
                  CreateTransitionGroupToPeriod(standardPeriod),
                );

            _transitions.add(transitionToDummyGroup);

            AbsoluteDateTransition absoluteDateTransition =
                AbsoluteDateTransition.withTimeZoneTransitionGroup(
                  this,
                  transitionGroup,
                );
            absoluteDateTransition.DateTime = _ToUnspecified(
              adjustmentRules[i].DateStart!,
            );

            transition = absoluteDateTransition;
            _periods[standardPeriod.Id] = standardPeriod;
          } else {
            transition = TimeZoneTransition.withTimeZoneTransitionGroup(
              this,
              transitionGroup,
            );
          }
        } else {
          AbsoluteDateTransition absoluteDateTransition =
              AbsoluteDateTransition.withTimeZoneTransitionGroup(
                this,
                transitionGroup,
              );
          absoluteDateTransition.DateTime = _ToUnspecified(
            adjustmentRules[i].DateStart!,
          );

          transition = absoluteDateTransition;
        }

        _transitions.add(transition);
      }

      // If the last adjustment rule's end date is not undefined (DateTime.MaxValue),
      // we need to create another absolute date transition that occurs when the last
      // rule ends (DateEnd is exclusive in Dart, so there is no AddDays(1)). We target
      // this additional transition to a group that contains a single simple transition
      // to the Standard period.
      DateTime? lastAdjustmentRuleEndDate =
          adjustmentRules[adjustmentRules.length - 1].DateEnd;

      if (lastAdjustmentRuleEndDate != null) {
        AbsoluteDateTransition transitionToDummyGroup =
            AbsoluteDateTransition.withTimeZoneTransitionGroup(
              this,
              CreateTransitionGroupToPeriod(standardPeriod),
            );
        transitionToDummyGroup.DateTime = _ToUnspecified(
          lastAdjustmentRuleEndDate,
        );

        _transitions.add(transitionToDummyGroup);
        _periods.putIfAbsent(standardPeriod.Id, () => standardPeriod);
      }
    }
  }

  /// <summary>
  /// Converts a wall-clock DateTime held in UTC fields to a local ("unspecified") DateTime.
  /// </summary>
  static DateTime _ToUnspecified(DateTime wallClock) => DateTime(
    wallClock.year,
    wallClock.month,
    wallClock.day,
    wallClock.hour,
    wallClock.minute,
    wallClock.second,
  );

  /// <summary>
  /// Converts a local ("unspecified") DateTime to a wall-clock DateTime held in UTC fields.
  /// </summary>
  static DateTime _ToWallClock(DateTime value) => DateTime.utc(
    value.year,
    value.month,
    value.day,
    value.hour,
    value.minute,
    value.second,
  );

  /// <summary>
  /// Adds a transition group with a single transition to the specified period.
  /// </summary>
  /// <param name="timeZonePeriod">The time zone period.</param>
  /// <returns>A TimeZoneTransitionGroup.</returns>
  /* private */
  TimeZoneTransitionGroup CreateTransitionGroupToPeriod(
    TimeZonePeriod timeZonePeriod,
  ) {
    TimeZoneTransition transitionToPeriod =
        TimeZoneTransition.withTimeZonePeriod(this, timeZonePeriod);

    TimeZoneTransitionGroup transitionGroup = TimeZoneTransitionGroup.withId(
      this,
      _transitionGroups.length.toString(),
    );
    transitionGroup.Transitions.add(transitionToPeriod);

    _transitionGroups[transitionGroup.Id] = transitionGroup;

    return transitionGroup;
  }

  /// <summary>
  /// Reads the attributes from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  @override
  void ReadAttributesFromXml(EwsServiceXmlReader reader) {
    _name = reader.ReadAttributeValue(XmlAttributeNames.Name);
    _id = reader.ReadAttributeValue(XmlAttributeNames.Id);

    // EWS can return a TimeZone definition with no Id. Generate a new Id in this case.
    if (StringUtils.IsNullOrEmpty(_id)) {
      String? nameValue = StringUtils.IsNullOrEmpty(Name) ? "" : Name;
      Id = _NoIdPrefix + Abs(nameValue.hashCode).toString();
    }
  }

  int Abs(int value) => value < 0 ? -value : value;

  /// <summary>
  /// Writes the attributes to XML.
  /// </summary>
  /// <param name="writer">The writer.</param>
  @override
  void WriteAttributesToXml(EwsServiceXmlWriter writer) {
    // The Name attribute is only supported in Exchange 2010 and above.
    if (writer.Service.RequestedServerVersion !=
        ExchangeVersion.Exchange2007_SP1) {
      writer.WriteAttributeValue(XmlAttributeNames.Name, _name);
    }

    writer.WriteAttributeValue(XmlAttributeNames.Id, _id);
  }

  /// <summary>
  /// Tries to read element from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <returns>True if element was read.</returns>
  @override
  Future<bool> TryReadElementFromXml(EwsServiceXmlReader reader) async {
    switch (reader.LocalName) {
      case XmlElementNames.Periods:
        do {
          await reader.Read();

          if (reader.IsStartElementWithNamespace(
            XmlNamespace.Types,
            XmlElementNames.Period,
          )) {
            TimeZonePeriod period = TimeZonePeriod();
            await period.LoadFromXmlElementName(reader);

            // OM:1648848 Bad timezone data from clients can include duplicate rules
            // for one year, with duplicate ID. In that case, let the first one win.
            if (!_periods.containsKey(period.Id)) {
              _periods[period.Id] = period;
            } else {
              reader.Service.TraceMessage(
                TraceFlags.EwsTimeZones,
                """string.Format(
                                        "An entry with the same key (Id) '{0}' already exists in Periods. Cannot add another one. Existing entry: [Name='{1}', Bias='{2}']. Entry to skip: [Name='{3}', Bias='{4}'].",
                                        period.Id,
                                        this.Periods[period.Id].Name,
                                        this.Periods[period.Id].Bias,
                                        period.Name,
                                        period.Bias)""",
              );
            }
          }
        } while (!reader.IsEndElementWithNamespace(
          XmlNamespace.Types,
          XmlElementNames.Periods,
        ));

        return true;
      case XmlElementNames.TransitionsGroups:
        do {
          await reader.Read();

          if (reader.IsStartElementWithNamespace(
            XmlNamespace.Types,
            XmlElementNames.TransitionsGroup,
          )) {
            TimeZoneTransitionGroup transitionGroup = TimeZoneTransitionGroup(
              this,
            );

            await transitionGroup.LoadFromXmlElementName(reader);

            _transitionGroups[transitionGroup.Id] = transitionGroup;
          }
        } while (!reader.IsEndElementWithNamespace(
          XmlNamespace.Types,
          XmlElementNames.TransitionsGroups,
        ));

        return true;
      case XmlElementNames.Transitions:
        do {
          await reader.Read();

          if (reader.IsStartElement()) {
            TimeZoneTransition transition = TimeZoneTransition.Create(
              this,
              reader.LocalName,
            );

            await transition.LoadFromXmlElementName(reader);

            _transitions.add(transition);
          }
        } while (!reader.IsEndElementWithNamespace(
          XmlNamespace.Types,
          XmlElementNames.Transitions,
        ));

        return true;
      default:
        return false;
    }
  }

  /// <summary>
  /// Loads from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  Future<void> LoadFromXmlElementName(EwsServiceXmlReader reader) async {
    await LoadFromXml(reader, XmlElementNames.TimeZoneDefinition);

    _transitions.sort(_CompareTransitions);
  }

  /// <summary>
  /// Writes elements to XML.
  /// </summary>
  /// <param name="writer">The writer.</param>
  @override
  void WriteElementsToXml(EwsServiceXmlWriter writer) {
    // We only emit the full time zone definition against Exchange 2010 servers and above.
    if (writer.Service.RequestedServerVersion !=
        ExchangeVersion.Exchange2007_SP1) {
      if (_periods.isNotEmpty) {
        writer.WriteStartElement(XmlNamespace.Types, XmlElementNames.Periods);

        for (MapEntry<String?, TimeZonePeriod> keyValuePair
            in _periods.entries) {
          keyValuePair.value.WriteToXmlElementName(writer);
        }

        writer.WriteEndElement(); // Periods
      }

      if (_transitionGroups.isNotEmpty) {
        writer.WriteStartElement(
          XmlNamespace.Types,
          XmlElementNames.TransitionsGroups,
        );

        for (MapEntry<String?, TimeZoneTransitionGroup> keyValuePair
            in _transitionGroups.entries) {
          keyValuePair.value.WriteToXmlElementName(writer);
        }

        writer.WriteEndElement(); // TransitionGroups
      }

      if (_transitions.isNotEmpty) {
        writer.WriteStartElement(
          XmlNamespace.Types,
          XmlElementNames.Transitions,
        );

        for (TimeZoneTransition transition in _transitions) {
          transition.WriteToXmlElementName(writer);
        }

        writer.WriteEndElement(); // Transitions
      }
    }
  }

  /// <summary>
  /// Writes to XML.
  /// </summary>
  /// <param name="writer">The writer.</param>
  void WriteToXmlElementName(EwsServiceXmlWriter writer) {
    WriteToXml(writer, XmlElementNames.TimeZoneDefinition);
  }

  /// <summary>
  /// Validates this time zone definition.
  /// </summary>
  @override
  void Validate() {
    // The definition must have at least one period, one transition group and one transition,
    // and there must be as many transitions as there are transition groups.
    if (_periods.isEmpty ||
        _transitions.isEmpty ||
        _transitionGroups.isEmpty ||
        _transitionGroups.length != _transitions.length) {
      throw ServiceLocalException(
        "Strings.InvalidOrUnsupportedTimeZoneDefinition",
      );
    }

    // The first transition must be of type TimeZoneTransition.
    if (_transitions[0].runtimeType != TimeZoneTransition) {
      throw ServiceLocalException(
        "Strings.InvalidOrUnsupportedTimeZoneDefinition",
      );
    }

    // All transitions must be to transition groups and be either TimeZoneTransition or
    // AbsoluteDateTransition instances.
    for (TimeZoneTransition transition in _transitions) {
      Type transitionType = transition.runtimeType;

      if (transitionType != TimeZoneTransition &&
          transitionType != AbsoluteDateTransition) {
        throw ServiceLocalException(
          "Strings.InvalidOrUnsupportedTimeZoneDefinition",
        );
      }

      if (transition.TargetGroup == null) {
        throw ServiceLocalException(
          "Strings.InvalidOrUnsupportedTimeZoneDefinition",
        );
      }
    }

    // All transition groups must be valid.
    for (TimeZoneTransitionGroup transitionGroup in _transitionGroups.values) {
      transitionGroup.Validate();
    }
  }

  /// <summary>
  /// Converts this time zone definition into a TimeZoneInfo structure.
  /// </summary>
  /// <param name="service">The service.</param>
  /// <returns>A timezone package Location (named after this definition's Id) representing the same time zone as this definition.</returns>
  tz.Location ToTimeZoneInfo(ExchangeService? service) {
    Validate();

    // Retrieve the base offset to UTC, standard and daylight display names from
    // the last transition group, which is the one that currently applies given that
    // transitions are ordered chronologically.
    CustomTimeZoneCreateParams creationParams =
        _transitions[_transitions.length - 1].TargetGroup!
            .GetCustomTimeZoneCreationParams();

    List<TimeZoneAdjustmentRule> adjustmentRules = <TimeZoneAdjustmentRule>[];

    // null stands for DateTime.MinValue / DateTime.MaxValue.
    DateTime? startDate;
    DateTime? endDate;

    for (int i = 0; i < _transitions.length; i++) {
      if (i < _transitions.length - 1) {
        endDate = _ToWallClock(
          (_transitions[i + 1] as AbsoluteDateTransition).DateTime!,
        );
      } else {
        endDate = null;
      }

      // OM:1648848 Due to bad timezone data from clients the
      // startDate may not always come before the effectiveEndDate
      if (startDate == null || endDate == null || startDate.isBefore(endDate)) {
        TimeZoneAdjustmentRule adjustmentRule = _transitions[i].TargetGroup!
            .CreateAdjustmentRule(startDate, endDate);

        adjustmentRules.add(adjustmentRule);

        startDate = endDate;
      } else {
        service?.TraceMessage(
          TraceFlags.EwsTimeZones,
          "The startDate '$startDate' is not before the effectiveEndDate '$endDate'. Will skip creating adjustment rule.",
        );
      }
    }

    final Duration baseOffset = Duration(
      milliseconds: creationParams.BaseOffsetToUtc!.time,
    );

    // If there are no adjustment rules with daylight saving time and the offset never
    // changes, the time zone does not support Daylight saving time.
    final bool hasRules = adjustmentRules.any(
      (rule) => rule.SupportsDaylight || rule.StandardOffset != baseOffset,
    );

    return TimeZoneRuleConverter.ToLocation(
      (StringUtils.IsNullOrEmpty(Id) ? Name : Id) ?? "",
      TimeZoneRuleSet(
        baseOffset,
        hasRules ? adjustmentRules : <TimeZoneAdjustmentRule>[],
      ),
      standardName:
          creationParams.StandardDisplayName ??
          TimeZonePeriod.StandardPeriodName,
      daylightName:
          creationParams.DaylightDisplayName ??
          TimeZonePeriod.DaylightPeriodName,
    );
  }

  /// <summary>
  /// Gets or sets the name of this time zone definition.
  /// </summary>
  String? get Name => _name;

  set Name(String? value) => _name = value;

  /// <summary>
  /// Gets or sets the Id of this time zone definition.
  /// </summary>
  String? get Id => _id;

  set Id(String? value) => _id = value;

  /// <summary>
  /// Gets the periods associated with this time zone definition, indexed by Id.
  /// </summary>
  Map<String?, TimeZonePeriod> get Periods => _periods;

  /// <summary>
  /// Gets the transition groups associated with this time zone definition, indexed by Id.
  /// </summary>
  Map<String?, TimeZoneTransitionGroup> get TransitionGroups =>
      _transitionGroups;

  /// <summary>
  /// Gets the transitions of this time zone definition, in chronological order.
  /// (Not exposed by the C# API; useful to inspect a definition.)
  /// </summary>
  List<TimeZoneTransition> get Transitions => _transitions;
}
