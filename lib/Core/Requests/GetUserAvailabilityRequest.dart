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
import 'package:ews/Core/Requests/SimpleServiceRequestBase.dart';
import 'package:ews/Core/Responses/AttendeeAvailability.dart';
import 'package:ews/Core/Responses/ServiceResponseCollection.dart';
import 'package:ews/Core/Responses/SuggestionsResponse.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/AvailabilityData.dart';
import 'package:ews/Enumerations/ExchangeVersion.dart';
import 'package:ews/Enumerations/ServiceError.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/misc/Availability/AttendeeInfo.dart';
import 'package:ews/misc/Availability/AvailabilityOptions.dart';
import 'package:ews/misc/Availability/GetUserAvailabilityResults.dart';
import 'package:ews/misc/Availability/LegacyAvailabilityTimeZone.dart';
import 'package:ews/misc/Availability/TimeWindow.dart' as misc;

/// <summary>
/// Represents a GetUserAvailability request.
/// </summary>
class GetUserAvailabilityRequest extends SimpleServiceRequestBase {
  Iterable<AttendeeInfo>? _attendees;
  misc.TimeWindow? _timeWindow;
  AvailabilityData _requestedData = AvailabilityData.FreeBusyAndSuggestions;
  AvailabilityOptions? _options;

  /// <summary>
  /// Initializes a new instance of the <see cref="GetUserAvailabilityRequest"/> class.
  /// </summary>
  /// <param name="service">The service.</param>
  GetUserAvailabilityRequest(super.service);

  /// <summary>
  /// Gets the name of the XML element.
  /// </summary>
  /// <returns>XML element name,</returns>
  @override
  String GetXmlElementName() {
    return XmlElementNames.GetUserAvailabilityRequest;
  }

  /// <summary>
  /// Gets a value indicating whether the TimeZoneContext SOAP header should be eimitted.
  /// </summary>
  /// <value><c>true</c> if the time zone should be emitted; otherwise, <c>false</c>.</value>
  @override
  bool get EmitTimeZoneHeader => true;

  /// <summary>
  /// Gets a value indicating whether free/busy data is requested.
  /// </summary>
  bool get IsFreeBusyViewRequested =>
      _requestedData == AvailabilityData.FreeBusy ||
      _requestedData == AvailabilityData.FreeBusyAndSuggestions;

  /// <summary>
  /// Gets a value indicating whether suggestions are requested.
  /// </summary>
  bool get IsSuggestionsViewRequested =>
      _requestedData == AvailabilityData.Suggestions ||
      _requestedData == AvailabilityData.FreeBusyAndSuggestions;

  /// <summary>
  /// Validate request.
  /// </summary>
  @override
  void Validate() {
    super.Validate();

    Options!.Validate(TimeWindow!.Duration);
  }

  /// <summary>
  /// Writes XML elements.
  /// </summary>
  /// <param name="writer">The writer.</param>
  @override
  void WriteElementsToXml(EwsServiceXmlWriter writer) {
    // Only serialize the TimeZone property against an Exchange 2007 SP1 server.
    // Against Exchange 2010, the time zone is emitted in the request's SOAP header.
    if (writer.Service.RequestedServerVersion ==
        ExchangeVersion.Exchange2007_SP1) {
      final serviceTimeZone = writer.Service.TimeZone;
      LegacyAvailabilityTimeZone legacyTimeZone = serviceTimeZone != null
          ? LegacyAvailabilityTimeZone.withTimeZone(serviceTimeZone)
          : LegacyAvailabilityTimeZone.local();

      legacyTimeZone.WriteToXml(writer, XmlElementNames.TimeZone);
    }

    writer.WriteStartElement(
      XmlNamespace.Messages,
      XmlElementNames.MailboxDataArray,
    );

    for (AttendeeInfo attendee in Attendees!) {
      attendee.WriteToXml(writer);
    }

    writer.WriteEndElement(); // MailboxDataArray

    Options!.WriteToXml(writer, this);
  }

  /// <summary>
  /// Gets the name of the response XML element.
  /// </summary>
  /// <returns>XML element name,</returns>
  @override
  String GetResponseXmlElementName() {
    return XmlElementNames.GetUserAvailabilityResponse;
  }

  /// <summary>
  /// Parses the response.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <returns>Response object.</returns>
  @override
  Future<Object> ParseResponse(EwsServiceXmlReader reader) async {
    GetUserAvailabilityResults serviceResponse = GetUserAvailabilityResults();

    if (IsFreeBusyViewRequested) {
      serviceResponse.AttendeesAvailability =
          ServiceResponseCollection<AttendeeAvailability>();

      await reader.ReadStartElementWithNamespace(
        XmlNamespace.Messages,
        XmlElementNames.FreeBusyResponseArray,
      );

      do {
        await reader.Read();

        if (reader.IsStartElementWithNamespace(
          XmlNamespace.Messages,
          XmlElementNames.FreeBusyResponse,
        )) {
          AttendeeAvailability freeBusyResponse = AttendeeAvailability();

          await freeBusyResponse.LoadFromXml(
            reader,
            XmlElementNames.ResponseMessage,
          );

          if (freeBusyResponse.ErrorCode == ServiceError.NoError) {
            await freeBusyResponse.LoadFreeBusyViewFromXml(
              reader,
              Options!.RequestedFreeBusyView,
            );
          }

          serviceResponse.AttendeesAvailability!.Add(freeBusyResponse);
        }
      } while (!reader.IsEndElementWithNamespace(
        XmlNamespace.Messages,
        XmlElementNames.FreeBusyResponseArray,
      ));
    }

    if (IsSuggestionsViewRequested) {
      serviceResponse.SuggestionsResponse = SuggestionsResponse();

      await reader.ReadStartElementWithNamespace(
        XmlNamespace.Messages,
        XmlElementNames.SuggestionsResponse,
      );

      await serviceResponse.SuggestionsResponse!.LoadFromXml(
        reader,
        XmlElementNames.ResponseMessage,
      );

      if (serviceResponse.SuggestionsResponse!.ErrorCode ==
          ServiceError.NoError) {
        await serviceResponse.SuggestionsResponse!.LoadSuggestedDaysFromXml(
          reader,
        );
      }

      await reader.ReadEndElementWithNamespace(
        XmlNamespace.Messages,
        XmlElementNames.SuggestionsResponse,
      );
    }

    return serviceResponse;
  }

  /// <summary>
  /// Gets the request version.
  /// </summary>
  /// <returns>Earliest Exchange version in which this request is supported.</returns>
  @override
  ExchangeVersion GetMinimumRequiredServerVersion() {
    return ExchangeVersion.Exchange2007_SP1;
  }

  /// <summary>
  /// Executes this request.
  /// </summary>
  /// <returns>Service response.</returns>
  Future<GetUserAvailabilityResults> Execute() async {
    return (await InternalExecute()) as GetUserAvailabilityResults;
  }

  /// <summary>
  /// Gets or sets the attendees.
  /// </summary>
  Iterable<AttendeeInfo>? get Attendees => _attendees;

  set Attendees(Iterable<AttendeeInfo>? value) => _attendees = value;

  /// <summary>
  /// Gets or sets the time window in which to retrieve user availability information.
  /// </summary>
  misc.TimeWindow? get TimeWindow => _timeWindow;

  set TimeWindow(misc.TimeWindow? value) => _timeWindow = value;

  /// <summary>
  /// Gets or sets a value indicating what data is requested (free/busy and/or suggestions).
  /// </summary>
  AvailabilityData get RequestedData => _requestedData;

  set RequestedData(AvailabilityData value) => _requestedData = value;

  /// <summary>
  /// Gets an object that allows you to specify options controlling the information returned
  /// by the GetUserAvailability request.
  /// </summary>
  AvailabilityOptions? get Options => _options;

  set Options(AvailabilityOptions? value) => _options = value;
}
