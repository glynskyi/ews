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

import 'package:ews/Core/EwsServiceXmlWriter.dart';
import 'package:ews/Core/EwsUtilities.dart';
import 'package:ews/Core/Requests/GetUserAvailabilityRequest.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/FreeBusyViewType.dart';
import 'package:ews/Enumerations/SuggestionQuality.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/Exceptions/ArgumentException.dart';
import 'package:ews/misc/Availability/TimeWindow.dart';
import 'package:ews/misc/TimeSpan.dart';

/// <summary>
/// Represents the options of a GetAvailability request.
/// </summary>
class AvailabilityOptions {
  int _mergedFreeBusyInterval = 30;
  FreeBusyViewType _requestedFreeBusyView = FreeBusyViewType.Detailed;
  int _goodSuggestionThreshold = 25;
  int _maximumSuggestionsPerDay = 10;
  int _maximumNonWorkHoursSuggestionsPerDay = 0;
  int _meetingDuration = 60;
  SuggestionQuality _minimumSuggestionQuality = SuggestionQuality.Fair;
  TimeWindow? _detailedSuggestionsWindow;
  DateTime? _currentMeetingTime;
  String? _globalObjectId;

  /// <summary>
  /// Validates this instance against the specified time window.
  /// </summary>
  /// <param name="timeWindow">The time window.</param>
  void Validate(TimeSpan timeWindow) {
    if (TimeSpan.fromUnitAndValue(
          TimeSpan.MINUTES,
          MergedFreeBusyInterval,
        ).time >
        timeWindow.time) {
      throw ArgumentException(
        "MergedFreeBusyInterval must be smaller than the specified time window.",
      );
    }

    EwsUtilities.ValidateParamAllowNull(
      DetailedSuggestionsWindow,
      "DetailedSuggestionsWindow",
    );
  }

  /// <summary>
  /// Writes to XML.
  /// </summary>
  /// <param name="writer">The writer.</param>
  /// <param name="request">The request being emitted.</param>
  void WriteToXml(
    EwsServiceXmlWriter writer,
    GetUserAvailabilityRequest request,
  ) {
    if (request.IsFreeBusyViewRequested) {
      writer.WriteStartElement(
        XmlNamespace.Types,
        XmlElementNames.FreeBusyViewOptions,
      );

      request.TimeWindow!.WriteToXmlUnscopedDatesOnly(
        writer,
        XmlElementNames.TimeWindow,
      );

      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.MergedFreeBusyIntervalInMinutes,
        MergedFreeBusyInterval,
      );

      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.RequestedView,
        RequestedFreeBusyView,
      );

      writer.WriteEndElement(); // FreeBusyViewOptions
    }

    if (request.IsSuggestionsViewRequested) {
      writer.WriteStartElement(
        XmlNamespace.Types,
        XmlElementNames.SuggestionsViewOptions,
      );

      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.GoodThreshold,
        GoodSuggestionThreshold,
      );

      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.MaximumResultsByDay,
        MaximumSuggestionsPerDay,
      );

      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.MaximumNonWorkHourResultsByDay,
        MaximumNonWorkHoursSuggestionsPerDay,
      );

      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.MeetingDurationInMinutes,
        MeetingDuration,
      );

      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.MinimumSuggestionQuality,
        MinimumSuggestionQuality,
      );

      TimeWindow timeWindowToSerialize =
          DetailedSuggestionsWindow ?? request.TimeWindow!;

      timeWindowToSerialize.WriteToXmlUnscopedDatesOnly(
        writer,
        XmlElementNames.DetailedSuggestionsWindow,
      );

      if (CurrentMeetingTime != null) {
        writer.WriteElementValueWithNamespace(
          XmlNamespace.Types,
          XmlElementNames.CurrentMeetingTime,
          CurrentMeetingTime,
        );
      }

      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.GlobalObjectId,
        GlobalObjectId,
      );

      writer.WriteEndElement(); // SuggestionsViewOptions
    }
  }

  /// <summary>
  /// Initializes a new instance of the <see cref="AvailabilityOptions"/> class.
  /// </summary>
  AvailabilityOptions();

  static void _ValidateRange(String name, int value, int min, int max) {
    if (value < min || value > max) {
      throw ArgumentException("$name must be between $min and $max.");
    }
  }

  /// <summary>
  /// Gets or sets the time difference between two successive slots in a FreeBusyMerged view.
  /// MergedFreeBusyInterval must be between 5 and 1440. The default value is 30.
  /// </summary>
  int get MergedFreeBusyInterval => _mergedFreeBusyInterval;

  set MergedFreeBusyInterval(int value) {
    _ValidateRange("MergedFreeBusyInterval", value, 5, 1440);

    _mergedFreeBusyInterval = value;
  }

  /// <summary>
  /// Gets or sets the requested type of free/busy view. The default value is FreeBusyViewType.Detailed.
  /// </summary>
  FreeBusyViewType get RequestedFreeBusyView => _requestedFreeBusyView;

  set RequestedFreeBusyView(FreeBusyViewType value) =>
      _requestedFreeBusyView = value;

  /// <summary>
  /// Gets or sets the percentage of attendees that must have the time period open for the time period to qualify as a good suggested meeting time.
  /// GoodSuggestionThreshold must be between 1 and 49. The default value is 25.
  /// </summary>
  int get GoodSuggestionThreshold => _goodSuggestionThreshold;

  set GoodSuggestionThreshold(int value) {
    _ValidateRange("GoodSuggestionThreshold", value, 1, 49);

    _goodSuggestionThreshold = value;
  }

  /// <summary>
  /// Gets or sets the number of suggested meeting times that should be returned per day.
  /// MaximumSuggestionsPerDay must be between 0 and 48. The default value is 10.
  /// </summary>
  int get MaximumSuggestionsPerDay => _maximumSuggestionsPerDay;

  set MaximumSuggestionsPerDay(int value) {
    _ValidateRange("MaximumSuggestionsPerDay", value, 0, 48);

    _maximumSuggestionsPerDay = value;
  }

  /// <summary>
  /// Gets or sets the number of suggested meeting times outside regular working hours per day.
  /// MaximumNonWorkHoursSuggestionsPerDay must be between 0 and 48. The default value is 0.
  /// </summary>
  int get MaximumNonWorkHoursSuggestionsPerDay =>
      _maximumNonWorkHoursSuggestionsPerDay;

  set MaximumNonWorkHoursSuggestionsPerDay(int value) {
    _ValidateRange("MaximumNonWorkHoursSuggestionsPerDay", value, 0, 48);

    _maximumNonWorkHoursSuggestionsPerDay = value;
  }

  /// <summary>
  /// Gets or sets the duration, in minutes, of the meeting for which to obtain suggestions.
  /// MeetingDuration must be between 30 and 1440. The default value is 60.
  /// </summary>
  int get MeetingDuration => _meetingDuration;

  set MeetingDuration(int value) {
    _ValidateRange("MeetingDuration", value, 30, 1440);

    _meetingDuration = value;
  }

  /// <summary>
  /// Gets or sets the minimum quality of suggestions that should be returned.
  /// The default is SuggestionQuality.Fair.
  /// </summary>
  SuggestionQuality get MinimumSuggestionQuality => _minimumSuggestionQuality;

  set MinimumSuggestionQuality(SuggestionQuality value) =>
      _minimumSuggestionQuality = value;

  /// <summary>
  /// Gets or sets the time window for which detailed information about suggested meeting times should be returned.
  /// </summary>
  TimeWindow? get DetailedSuggestionsWindow => _detailedSuggestionsWindow;

  set DetailedSuggestionsWindow(TimeWindow? value) =>
      _detailedSuggestionsWindow = value;

  /// <summary>
  /// Gets or sets the start time of a meeting that you want to update with the suggested meeting times.
  /// </summary>
  DateTime? get CurrentMeetingTime => _currentMeetingTime;

  set CurrentMeetingTime(DateTime? value) => _currentMeetingTime = value;

  /// <summary>
  /// Gets or sets the global object Id of a meeting that will be modified based on the data returned by GetUserAvailability.
  /// </summary>
  String? get GlobalObjectId => _globalObjectId;

  set GlobalObjectId(String? value) => _globalObjectId = value;
}
