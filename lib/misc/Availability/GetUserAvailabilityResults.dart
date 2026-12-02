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

import 'package:ews/ComplexProperties/Availability/Suggestion.dart';
import 'package:ews/Core/Responses/AttendeeAvailability.dart';
import 'package:ews/Core/Responses/ServiceResponseCollection.dart';
import 'package:ews/Core/Responses/SuggestionsResponse.dart' as responses;

/// <summary>
/// Represents the results of a GetUserAvailability operation.
/// </summary>
class GetUserAvailabilityResults {
  ServiceResponseCollection<AttendeeAvailability>? _attendeesAvailability;
  responses.SuggestionsResponse? _suggestionsResponse;

  /// <summary>
  /// Initializes a new instance of the <see cref="GetUserAvailabilityResults"/> class.
  /// </summary>
  GetUserAvailabilityResults();

  /// <summary>
  /// Gets or sets the suggestions response for the requested meeting time.
  /// </summary>
  responses.SuggestionsResponse? get SuggestionsResponse =>
      _suggestionsResponse;

  set SuggestionsResponse(responses.SuggestionsResponse? value) =>
      _suggestionsResponse = value;

  /// <summary>
  /// Gets a collection of AttendeeAvailability objects representing availability information for each of the specified attendees.
  /// </summary>
  ServiceResponseCollection<AttendeeAvailability>? get AttendeesAvailability =>
      _attendeesAvailability;

  set AttendeesAvailability(
    ServiceResponseCollection<AttendeeAvailability>? value,
  ) => _attendeesAvailability = value;

  /// <summary>
  /// Gets a collection of suggested meeting times for the specified time period.
  /// </summary>
  List<Suggestion>? get Suggestions {
    if (_suggestionsResponse == null) {
      return null;
    } else {
      _suggestionsResponse!.ThrowIfNecessary();

      return _suggestionsResponse!.Suggestions;
    }
  }
}
