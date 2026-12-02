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
import 'package:ews/ComplexProperties/TimeZones/TimeZoneAdjustmentRule.dart';
import 'package:ews/ComplexProperties/TimeZones/TimeZoneDefinition.dart';
import 'package:ews/ComplexProperties/TimeZones/TimeZonePeriod.dart';
import 'package:ews/ComplexProperties/TimeZones/TimeZoneTransition.dart';
import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/EwsServiceXmlWriter.dart';
import 'package:ews/Core/EwsUtilities.dart';
import 'package:ews/Core/XmlAttributeNames.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Exceptions/ServiceLocalException.dart';
import 'package:ews/misc/StringUtils.dart';
import 'package:ews/misc/TimeSpan.dart';

/// <summary>
/// Represents custom time zone creation parameters.
/// </summary>
class CustomTimeZoneCreateParams {
  TimeSpan? _baseOffsetToUtc;
  String? _standardDisplayName;
  String? _daylightDisplayName;

  /// <summary>
  /// Initializes a new instance of the <see cref="CustomTimeZoneCreateParams"/> class.
  /// </summary>
  CustomTimeZoneCreateParams();

  /// <summary>
  /// Gets or sets the base offset to UTC.
  /// </summary>
  TimeSpan? get BaseOffsetToUtc => _baseOffsetToUtc;

  set BaseOffsetToUtc(TimeSpan? value) => _baseOffsetToUtc = value;

  /// <summary>
  /// Gets or sets the display name of the standard period.
  /// </summary>
  String? get StandardDisplayName => _standardDisplayName;

  set StandardDisplayName(String? value) => _standardDisplayName = value;

  /// <summary>
  /// Gets or sets the display name of the daylight period.
  /// </summary>
  String? get DaylightDisplayName => _daylightDisplayName;

  set DaylightDisplayName(String? value) => _daylightDisplayName = value;

  /// <summary>
  /// Gets a value indicating whether the custom time zone should have a daylight period.
  /// </summary>
  /// <value>
  ///     <c>true</c> if the custom time zone should have a daylight period; otherwise, <c>false</c>.
  /// </value>
  bool get HasDaylightPeriod =>
      !StringUtils.IsNullOrEmpty(_daylightDisplayName);
}

/// <summary>
/// Represents a group of time zone period transitions.
/// </summary>
class TimeZoneTransitionGroup extends ComplexProperty {
  /* private */
  TimeZoneDefinition? timeZoneDefinition;

  /* private */
  String? id;

  /* private */
  List<TimeZoneTransition> transitions = <TimeZoneTransition>[];

  /* private */
  TimeZoneTransition? transitionToStandard;

  /* private */
  TimeZoneTransition? transitionToDaylight;

  /// <summary>
  /// Loads from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  Future<void> LoadFromXmlElementName(EwsServiceXmlReader reader) async {
    await LoadFromXml(reader, XmlElementNames.TransitionsGroup);
  }

  /// <summary>
  /// Writes to XML.
  /// </summary>
  /// <param name="writer">The writer.</param>
  void WriteToXmlElementName(EwsServiceXmlWriter writer) {
    WriteToXml(writer, XmlElementNames.TransitionsGroup);
  }

  /// <summary>
  /// Reads the attributes from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  @override
  void ReadAttributesFromXml(EwsServiceXmlReader reader) {
    id = reader.ReadAttributeValue(XmlAttributeNames.Id);
  }

  /// <summary>
  /// Writes the attributes to XML.
  /// </summary>
  /// <param name="writer">The writer.</param>
  @override
  void WriteAttributesToXml(EwsServiceXmlWriter writer) {
    writer.WriteAttributeValue(XmlAttributeNames.Id, id);
  }

  /// <summary>
  /// Tries to read element from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <returns>True if element was read.</returns>
  @override
  Future<bool> TryReadElementFromXml(EwsServiceXmlReader reader) async {
    reader.EnsureCurrentNodeIsStartElement();

    TimeZoneTransition transition = TimeZoneTransition.Create(
      timeZoneDefinition,
      reader.LocalName,
    );

    await transition.LoadFromXmlElementName(reader);

    EwsUtilities.Assert(
      transition.TargetPeriod != null,
      "TimeZoneTransitionGroup.TryReadElementFromXml",
      "The transition's target period is null.",
    );

    transitions.add(transition);

    return true;
  }

  /// <summary>
  /// Writes elements to XML.
  /// </summary>
  /// <param name="writer">The writer.</param>
  @override
  void WriteElementsToXml(EwsServiceXmlWriter writer) {
    for (TimeZoneTransition transition in transitions) {
      transition.WriteToXmlElementName(writer);
    }
  }

  /// <summary>
  /// Initializes this transition group based on the specified asjustment rule.
  /// </summary>
  /// <param name="adjustmentRule">The adjustment rule to initialize from.</param>
  /// <param name="standardPeriod">A reference to the pre-created standard period.</param>
  /// <remarks>
  /// The standard period of the group uses the rule's own standard offset, which
  /// equals the standard period's bias unless the time zone changed its base offset.
  /// </remarks>
  void InitializeFromAdjustmentRule(
    TimeZoneAdjustmentRule adjustmentRule,
    TimeZonePeriod standardPeriod,
  ) {
    // DateTime.MinValue.Year in C#.
    final int year = adjustmentRule.DateStart?.year ?? 1;
    final TimeSpan standardBias = TimeSpan(
      -adjustmentRule.StandardOffset.inMilliseconds,
    );

    if (!adjustmentRule.SupportsDaylight) {
      // If the time zone info doesn't support Daylight Saving Time, we just need to
      // create one transition to one group with one transition to the standard period.
      TimeZonePeriod standardPeriodToSet = TimeZonePeriod();
      standardPeriodToSet.Id = _GetUniquePeriodId("${standardPeriod.Id}/$year");
      standardPeriodToSet.Name = standardPeriod.Name;
      standardPeriodToSet.Bias = standardBias;
      timeZoneDefinition!.Periods[standardPeriodToSet.Id] = standardPeriodToSet;

      transitionToStandard = TimeZoneTransition.withTimeZonePeriod(
        timeZoneDefinition!,
        standardPeriodToSet,
      );
      transitions.add(transitionToStandard!);
    } else {
      TimeZonePeriod daylightPeriod = TimeZonePeriod();

      // Generate an Id of the form "Daylight/2008"
      daylightPeriod.Id = _GetUniquePeriodId(
        "${TimeZonePeriod.DaylightPeriodId}/$year",
      );
      daylightPeriod.Name = TimeZonePeriod.DaylightPeriodName;
      daylightPeriod.Bias = TimeSpan(
        standardBias.time - adjustmentRule.DaylightDelta.inMilliseconds,
      );

      timeZoneDefinition!.Periods[daylightPeriod.Id] = daylightPeriod;

      transitionToDaylight = TimeZoneTransition.CreateTimeZoneTransition(
        timeZoneDefinition!,
        daylightPeriod,
        adjustmentRule.DaylightTransitionStart!,
      );

      TimeZonePeriod standardPeriodToSet = TimeZonePeriod();
      standardPeriodToSet.Id = _GetUniquePeriodId("${standardPeriod.Id}/$year");
      standardPeriodToSet.Name = standardPeriod.Name;
      standardPeriodToSet.Bias = standardBias;
      timeZoneDefinition!.Periods[standardPeriodToSet.Id] = standardPeriodToSet;

      transitionToStandard = TimeZoneTransition.CreateTimeZoneTransition(
        timeZoneDefinition!,
        standardPeriodToSet,
        adjustmentRule.DaylightTransitionEnd!,
      );

      transitions.add(transitionToDaylight!);
      transitions.add(transitionToStandard!);
    }
  }

  /// <summary>
  /// Returns the specified period id, made unique within the time zone definition.
  /// C# would throw on a duplicate id; in Dart several rules can start in the same
  /// year (offset changes are kept exactly), so a suffix is appended instead.
  /// </summary>
  String _GetUniquePeriodId(String id) {
    String result = id;
    int suffix = 1;
    while (timeZoneDefinition!.Periods.containsKey(result)) {
      result = "${id}_$suffix";
      suffix++;
    }
    return result;
  }

  /// <summary>
  /// Validates this transition group.
  /// </summary>
  @override
  void Validate() {
    // There must be exactly one or two transitions in the group.
    if (transitions.isEmpty || transitions.length > 2) {
      throw ServiceLocalException(
        "Strings.InvalidOrUnsupportedTimeZoneDefinition",
      );
    }

    // If there is only one transition, it must be of type TimeZoneTransition
    if (transitions.length == 1 &&
        !(transitions[0].runtimeType == TimeZoneTransition)) {
      throw ServiceLocalException(
        "Strings.InvalidOrUnsupportedTimeZoneDefinition",
      );
    }

    // If there are two transitions, none of them should be of type TimeZoneTransition
    if (transitions.length == 2) {
      for (TimeZoneTransition transition in transitions) {
        if (transition.runtimeType == TimeZoneTransition) {
          throw ServiceLocalException(
            "Strings.InvalidOrUnsupportedTimeZoneDefinition",
          );
        }
      }
    }

    // All the transitions in the group must be to a period.
    for (TimeZoneTransition transition in transitions) {
      if (transition.TargetPeriod == null) {
        throw ServiceLocalException(
          "Strings.InvalidOrUnsupportedTimeZoneDefinition",
        );
      }
    }
  }

  /// <summary>
  /// Gets a value indicating whether this group contains a transition to the Daylight period.
  /// </summary>
  /// <value><c>true</c> if this group contains a transition to daylight; otherwise, <c>false</c>.</value>
  bool get SupportsDaylight => transitions.length == 2;

  /// <summary>
  /// Initializes the /* private */ members holding references to the transitions to the Daylight
  /// and Standard periods.
  /// </summary>
  /* private */
  void InitializeTransitions() {
    if (transitionToStandard == null) {
      for (TimeZoneTransition transition in transitions) {
        if (transition.TargetPeriod!.IsStandardPeriod ||
            (transitions.length == 1)) {
          transitionToStandard = transition;
        } else {
          transitionToDaylight = transition;
        }
      }
    }

    // If we didn't find a Standard period, this is an invalid time zone group.
    if (transitionToStandard == null) {
      throw ServiceLocalException(
        "Strings.InvalidOrUnsupportedTimeZoneDefinition",
      );
    }
  }

  /// <summary>
  /// Gets the transition to the Daylight period.
  /// </summary>
  /* private */
  TimeZoneTransition? get TransitionToDaylight {
    InitializeTransitions();

    return transitionToDaylight;
  }

  /// <summary>
  /// Gets the transition to the Standard period.
  /// </summary>
  /* private */
  TimeZoneTransition? get TransitionToStandard {
    InitializeTransitions();

    return transitionToStandard;
  }

  /// <summary>
  /// Gets the offset to UTC based on this group's transitions.
  /// </summary>
  CustomTimeZoneCreateParams GetCustomTimeZoneCreationParams() {
    CustomTimeZoneCreateParams result = CustomTimeZoneCreateParams();

    if (TransitionToDaylight != null) {
      result.DaylightDisplayName = TransitionToDaylight!.TargetPeriod!.Name;
    }

    result.StandardDisplayName = TransitionToStandard!.TargetPeriod!.Name;

    // Assume that the standard period's offset is the base offset to UTC.
    // EWS returns a positive offset for time zones that are behind UTC, and
    // a negative one for time zones ahead of UTC. TimeZoneInfo does it the other
    // way around.
    result.BaseOffsetToUtc = TimeSpan(
      -TransitionToStandard!.TargetPeriod!.Bias!.time,
    );

    return result;
  }

  /// <summary>
  /// Gets the delta offset for the daylight.
  /// </summary>
  /// <returns></returns>
  TimeSpan GetDaylightDelta() {
    if (SupportsDaylight) {
      // EWS returns a positive offset for time zones that are behind UTC, and
      // a negative one for time zones ahead of UTC. TimeZoneInfo does it the other
      // way around.
      return TimeSpan(
        TransitionToStandard!.TargetPeriod!.Bias!.time -
            TransitionToDaylight!.TargetPeriod!.Bias!.time,
      );
    } else {
      return TimeSpan.ZERO;
    }
  }

  /// <summary>
  /// Creates a time zone adjustment rule.
  /// </summary>
  /// <param name="startDate">The start date of the adjustment rule (null = DateTime.MinValue).</param>
  /// <param name="endDate">The exclusive end date of the adjustment rule (null = DateTime.MaxValue).</param>
  /// <returns>A TimeZoneAdjustmentRule.</returns>
  /// <remarks>
  /// C# returns null when there is only one transition and assumes that the base
  /// offset to UTC is unchanged. Rules in Dart carry their own standard offset, so a
  /// rule without daylight saving time is returned instead, which keeps historical
  /// changes of the standard offset.
  /// </remarks>
  TimeZoneAdjustmentRule CreateAdjustmentRule(
    DateTime? startDate,
    DateTime? endDate,
  ) {
    final standardOffset = Duration(
      milliseconds: -TransitionToStandard!.TargetPeriod!.Bias!.time,
    );

    if (transitions.length == 1) {
      return TimeZoneAdjustmentRule.Standard(
        startDate,
        endDate,
        standardOffset,
      );
    }

    return TimeZoneAdjustmentRule(
      startDate,
      endDate,
      standardOffset,
      Duration(milliseconds: GetDaylightDelta().time),
      TransitionToDaylight!.CreateTransitionTime(),
      TransitionToStandard!.CreateTransitionTime(),
    );
  }

  /// <summary>
  /// Initializes a new instance of the <see cref="TimeZoneTransitionGroup"/> class.
  /// </summary>
  /// <param name="timeZoneDefinition">The time zone definition.</param>
  TimeZoneTransitionGroup(TimeZoneDefinition this.timeZoneDefinition) : super();

  /// <summary>
  /// Initializes a new instance of the <see cref="TimeZoneTransitionGroup"/> class.
  /// </summary>
  /// <param name="timeZoneDefinition">The time zone definition.</param>
  /// <param name="id">The Id of the new transition group.</param>
  TimeZoneTransitionGroup.withId(
    TimeZoneDefinition this.timeZoneDefinition,
    String this.id,
  ) : super();

  /// <summary>
  /// Gets or sets the id of this group.
  /// </summary>
  String? get Id => id;

  set Id(String? value) => id = value;

  /// <summary>
  /// Gets the transitions in this group.
  /// </summary>
  List<TimeZoneTransition> get Transitions => transitions;
}
