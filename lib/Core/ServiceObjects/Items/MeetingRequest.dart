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

import 'package:ews/Attributes/ServiceObjectDefinitionAttribute.dart';
import 'package:ews/ComplexProperties/AttendeeCollection.dart';
import 'package:ews/ComplexProperties/DeletedOccurrenceInfoCollection.dart';
import 'package:ews/ComplexProperties/EmailAddress.dart';
import 'package:ews/ComplexProperties/ChangeHighlights.dart' as complex;
import 'package:ews/ComplexProperties/EnhancedLocation.dart' as complex;
import 'package:ews/ComplexProperties/ItemCollection.dart';
import 'package:ews/ComplexProperties/ItemId.dart';
import 'package:ews/ComplexProperties/OccurrenceInfo.dart';
import 'package:ews/ComplexProperties/OccurrenceInfoCollection.dart';
import 'package:ews/ComplexProperties/Recurrence/Patterns/Recurrence.dart'
    as complex;
import 'package:ews/Core/ExchangeService.dart';
import 'package:ews/Core/PropertySet.dart';
import 'package:ews/Core/ServiceObjects/Items/Appointment.dart';
import 'package:ews/Core/ServiceObjects/Items/MeetingMessage.dart';
import 'package:ews/Core/ServiceObjects/ResponseObjects/AcceptMeetingInvitationMessage.dart';
import 'package:ews/Core/ServiceObjects/ResponseObjects/DeclineMeetingInvitationMessage.dart';
import 'package:ews/Core/ServiceObjects/Schemas/AppointmentSchema.dart';
import 'package:ews/Core/ServiceObjects/Schemas/MeetingRequestSchema.dart';
import 'package:ews/Core/ServiceObjects/Schemas/ServiceObjectSchema.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/AppointmentType.dart' as enumerations;
import 'package:ews/Enumerations/ExchangeVersion.dart';
import 'package:ews/Enumerations/LegacyFreeBusyStatus.dart' as enumerations;
import 'package:ews/Enumerations/MeetingRequestType.dart' as enumerations;
import 'package:ews/Enumerations/ResponseType.dart';
import 'package:ews/Interfaces/ICalendarActionProvider.dart';
import 'package:ews/misc/CalendarActionResults.dart';
import 'package:ews/misc/TimeSpan.dart';

/// <summary>
/// Represents a meeting request that an attendee can accept or decline. Properties available on meeting requests are defined in the MeetingRequestSchema class.
/// </summary>
//    [ServiceObjectDefinition(XmlElementNames.MeetingRequest)]
class MeetingRequest extends MeetingMessage implements ICalendarActionProvider {
  /// <summary>
  /// Initializes a new instance of the <see cref="MeetingRequest"/> class.
  /// </summary>
  /// <param name="parentAttachment">The parent attachment.</param>
  MeetingRequest.withAttachment(super.parentAttachment)
    : super.withAttachment();

  /// <summary>
  /// Initializes a new instance of the <see cref="MeetingRequest"/> class.
  /// </summary>
  /// <param name="service">EWS service to which this object belongs.</param>
  MeetingRequest(super.service);

  /// <summary>
  /// Binds to an existing meeting request and loads the specified set of properties.
  /// Calling this method results in a call to EWS.
  /// </summary>
  /// <param name="service">The service to use to bind to the meeting request.</param>
  /// <param name="id">The Id of the meeting request to bind to.</param>
  /// <param name="propertySet">The set of properties to load.</param>
  /// <returns>A MeetingRequest instance representing the meeting request corresponding to the specified Id.</returns>
  static Future<MeetingRequest> BindItemIdAndPropertySet(
    ExchangeService service,
    ItemId id,
    PropertySet propertySet,
  ) {
    return service.BindToItemGeneric<MeetingRequest>(id, propertySet);
  }

  /// <summary>
  /// Binds to an existing meeting request and loads its first class properties.
  /// Calling this method results in a call to EWS.
  /// </summary>
  /// <param name="service">The service to use to bind to the meeting request.</param>
  /// <param name="id">The Id of the meeting request to bind to.</param>
  /// <returns>A MeetingRequest instance representing the meeting request corresponding to the specified Id.</returns>
  static Future<MeetingRequest> Bind(ExchangeService service, ItemId id) {
    return MeetingRequest.BindItemIdAndPropertySet(
      service,
      id,
      PropertySet.FirstClassProperties,
    );
  }

  /// <summary>
  /// method to return the schema associated with this type of object.
  /// </summary>
  /// <returns>The schema associated with this type of object.</returns>
  @override
  ServiceObjectSchema GetSchema() {
    return MeetingRequestSchema.Instance;
  }

  /// <summary>
  /// Gets the minimum required server version.
  /// </summary>
  /// <returns>Earliest Exchange version in which this service object type is supported.</returns>
  @override
  ExchangeVersion GetMinimumRequiredServerVersion() {
    return ExchangeVersion.Exchange2007_SP1;
  }

  /// <summary>
  /// Creates a local meeting acceptance message that can be customized and sent.
  /// </summary>
  /// <param name="tentative">Specifies whether the meeting will be tentatively accepted.</param>
  /// <returns>An AcceptMeetingInvitationMessage representing the meeting acceptance message. </returns>
  @override
  AcceptMeetingInvitationMessage CreateAcceptMessage(bool tentative) {
    return AcceptMeetingInvitationMessage(this, tentative);
  }

  /// <summary>
  /// Creates a local meeting declination message that can be customized and sent.
  /// </summary>
  /// <returns>A DeclineMeetingInvitation representing the meeting declination message. </returns>
  @override
  DeclineMeetingInvitationMessage CreateDeclineMessage() {
    return DeclineMeetingInvitationMessage(this);
  }

  /// <summary>
  /// Accepts the meeting. Calling this method results in a call to EWS.
  /// </summary>
  /// <param name="sendResponse">Indicates whether to send a response to the organizer.</param>
  /// <returns>
  /// A CalendarActionResults object containing the various items that were created or modified as a
  /// results of this operation.
  /// </returns>
  @override
  Future<CalendarActionResults> Accept(bool sendResponse) {
    return InternalAccept(false, sendResponse);
  }

  /// <summary>
  /// Tentatively accepts the meeting. Calling this method results in a call to EWS.
  /// </summary>
  /// <param name="sendResponse">Indicates whether to send a response to the organizer.</param>
  /// <returns>
  /// A CalendarActionResults object containing the various items that were created or modified as a
  /// results of this operation.
  /// </returns>
  @override
  Future<CalendarActionResults> AcceptTentatively(bool sendResponse) {
    return InternalAccept(true, sendResponse);
  }

  /// <summary>
  /// Accepts the meeting.
  /// </summary>
  /// <param name="tentative">True if tentative accept.</param>
  /// <param name="sendResponse">Indicates whether to send a response to the organizer.</param>
  /// <returns>
  /// A CalendarActionResults object containing the various items that were created or modified as a
  /// results of this operation.
  /// </returns>
  Future<CalendarActionResults> InternalAccept(
    bool tentative,
    bool sendResponse,
  ) {
    AcceptMeetingInvitationMessage accept = CreateAcceptMessage(tentative);

    if (sendResponse) {
      return accept.SendAndSaveCopy();
    } else {
      return accept.SaveCalendarResponse();
    }
  }

  /// <summary>
  /// Declines the meeting invitation. Calling this method results in a call to EWS.
  /// </summary>
  /// <param name="sendResponse">Indicates whether to send a response to the organizer.</param>
  /// <returns>
  /// A CalendarActionResults object containing the various items that were created or modified as a
  /// results of this operation.
  /// </returns>
  @override
  Future<CalendarActionResults> Decline(bool sendResponse) {
    DeclineMeetingInvitationMessage decline = CreateDeclineMessage();

    if (sendResponse) {
      return decline.SendAndSaveCopy();
    } else {
      return decline.SaveCalendarResponse();
    }
  }

  /// <summary>
  /// Gets the type of this meeting request.
  /// </summary>
  enumerations.MeetingRequestType? get MeetingRequestType =>
      PropertyBag[MeetingRequestSchema.MeetingRequestType]
          as enumerations.MeetingRequestType?;

  /// <summary>
  /// Gets the a value representing the intended free/busy status of the meeting.
  /// </summary>
  enumerations.LegacyFreeBusyStatus? get IntendedFreeBusyStatus =>
      PropertyBag[MeetingRequestSchema.IntendedFreeBusyStatus]
          as enumerations.LegacyFreeBusyStatus?;

  /// <summary>
  /// Gets the change highlights of the meeting request.
  /// </summary>
  complex.ChangeHighlights? get ChangeHighlights =>
      PropertyBag[MeetingRequestSchema.ChangeHighlights]
          as complex.ChangeHighlights?;

  /// <summary>
  /// Gets the Enhanced location object.
  /// </summary>
  complex.EnhancedLocation? get EnhancedLocation =>
      PropertyBag[MeetingRequestSchema.EnhancedLocation]
          as complex.EnhancedLocation?;

  /// <summary>
  /// Gets the start time of the appointment.
  /// </summary>
  DateTime? get Start => PropertyBag[AppointmentSchema.Start] as DateTime?;

  /// <summary>
  /// Gets the end time of the appointment.
  /// </summary>
  DateTime? get End => PropertyBag[AppointmentSchema.End] as DateTime?;

  /// <summary>
  /// Gets the original start time of this appointment.
  /// </summary>
  DateTime? get OriginalStart =>
      PropertyBag[AppointmentSchema.OriginalStart] as DateTime?;

  /// <summary>
  /// Gets a value indicating whether this appointment is an all day event.
  /// </summary>
  bool? get IsAllDayEvent =>
      PropertyBag[AppointmentSchema.IsAllDayEvent] as bool?;

  /// <summary>
  /// Gets a value indicating the free/busy status of the owner of this appointment.
  /// </summary>
  enumerations.LegacyFreeBusyStatus? get LegacyFreeBusyStatus =>
      PropertyBag[AppointmentSchema.LegacyFreeBusyStatus]
          as enumerations.LegacyFreeBusyStatus?;

  /// <summary>
  /// Gets the location of this appointment.
  /// </summary>
  String? get Location => PropertyBag[AppointmentSchema.Location] as String?;

  /// <summary>

  /// </summary>
  String? get When => PropertyBag[AppointmentSchema.When] as String?;

  /// <summary>
  /// Gets a value indicating whether the appointment is a meeting.
  /// </summary>
  bool? get IsMeeting => PropertyBag[AppointmentSchema.IsMeeting] as bool?;

  /// <summary>
  ///  Gets a value indicating whether the appointment has been cancelled.
  /// </summary>
  bool? get IsCancelled => PropertyBag[AppointmentSchema.IsCancelled] as bool?;

  /// <summary>
  ///  Gets a value indicating whether the appointment is recurring.
  /// </summary>
  bool? get IsRecurring => PropertyBag[AppointmentSchema.IsRecurring] as bool?;

  /// <summary>
  ///  Gets a value indicating whether the meeting request has already been sent.
  /// </summary>
  bool? get MeetingRequestWasSent =>
      PropertyBag[AppointmentSchema.MeetingRequestWasSent] as bool?;

  /// <summary>
  /// Gets a value indicating the type of this appointment.
  /// </summary>
  enumerations.AppointmentType? get AppointmentType =>
      PropertyBag[AppointmentSchema.AppointmentType]
          as enumerations.AppointmentType?;

  /// <summary>
  /// Gets a value indicating what was the last response of the user that loaded this meeting.
  /// </summary>
  MeetingResponseType? get MyResponseType =>
      PropertyBag[AppointmentSchema.MyResponseType] as MeetingResponseType?;

  /// <summary>
  /// Gets the organizer of this meeting.
  /// </summary>
  EmailAddress? get Organizer =>
      PropertyBag[AppointmentSchema.Organizer] as EmailAddress?;

  /// <summary>
  /// Gets a list of required attendees for this meeting.
  /// </summary>
  AttendeeCollection get RequiredAttendees =>
      PropertyBag[AppointmentSchema.RequiredAttendees] as AttendeeCollection;

  /// <summary>
  /// Gets a list of optional attendeed for this meeting.
  /// </summary>
  AttendeeCollection get OptionalAttendees =>
      PropertyBag[AppointmentSchema.OptionalAttendees] as AttendeeCollection;

  /// <summary>
  /// Gets a list of resources for this meeting.
  /// </summary>
  AttendeeCollection get Resources =>
      PropertyBag[AppointmentSchema.Resources] as AttendeeCollection;

  /// <summary>
  /// Gets the number of calendar entries that conflict with this appointment in the authenticated user's calendar.
  /// </summary>
  int? get ConflictingMeetingCount =>
      PropertyBag[AppointmentSchema.ConflictingMeetingCount] as int?;

  /// <summary>
  /// Gets the number of calendar entries that are adjacent to this appointment in the authenticated user's calendar.
  /// </summary>
  int? get AdjacentMeetingCount =>
      PropertyBag[AppointmentSchema.AdjacentMeetingCount] as int?;

  /// <summary>
  /// Gets a list of meetings that conflict with this appointment in the authenticated user's calendar.
  /// </summary>
  ItemCollection<Appointment>? get ConflictingMeetings =>
      PropertyBag[AppointmentSchema.ConflictingMeetings]
          as ItemCollection<Appointment>?;

  /// <summary>
  /// Gets a list of meetings that conflict with this appointment in the authenticated user's calendar.
  /// </summary>
  ItemCollection<Appointment>? get AdjacentMeetings =>
      PropertyBag[AppointmentSchema.AdjacentMeetings]
          as ItemCollection<Appointment>?;

  /// <summary>
  /// Gets the duration of this appointment.
  /// </summary>
  TimeSpan? get Duration =>
      PropertyBag[AppointmentSchema.Duration] as TimeSpan?;

  /// <summary>
  /// Gets the name of the time zone this appointment is defined in.
  /// </summary>
  String? get TimeZone => PropertyBag[AppointmentSchema.TimeZone] as String?;

  /// <summary>
  /// Gets the time when the attendee replied to the meeting request.
  /// </summary>
  DateTime? get AppointmentReplyTime =>
      PropertyBag[AppointmentSchema.AppointmentReplyTime] as DateTime?;

  /// <summary>
  /// Gets the sequence number of this appointment.
  /// </summary>
  int? get AppointmentSequenceNumber =>
      PropertyBag[AppointmentSchema.AppointmentSequenceNumber] as int?;

  /// <summary>
  /// Gets the state of this appointment.
  /// </summary>
  int? get AppointmentState =>
      PropertyBag[AppointmentSchema.AppointmentState] as int?;

  /// <summary>
  /// Gets the recurrence pattern for this meeting request.
  /// </summary>
  complex.Recurrence? get Recurrence =>
      PropertyBag[AppointmentSchema.Recurrence] as complex.Recurrence?;

  /// <summary>
  /// Gets an OccurrenceInfo identifying the first occurrence of this meeting.
  /// </summary>
  OccurrenceInfo? get FirstOccurrence =>
      PropertyBag[AppointmentSchema.FirstOccurrence] as OccurrenceInfo?;

  /// <summary>
  /// Gets an OccurrenceInfo identifying the last occurrence of this meeting.
  /// </summary>
  OccurrenceInfo? get LastOccurrence =>
      PropertyBag[AppointmentSchema.LastOccurrence] as OccurrenceInfo?;

  /// <summary>
  /// Gets a list of modified occurrences for this meeting.
  /// </summary>
  OccurrenceInfoCollection? get ModifiedOccurrences =>
      PropertyBag[AppointmentSchema.ModifiedOccurrences]
          as OccurrenceInfoCollection?;

  /// <summary>
  /// Gets a list of deleted occurrences for this meeting.
  /// </summary>
  DeletedOccurrenceInfoCollection? get DeletedOccurrences =>
      PropertyBag[AppointmentSchema.DeletedOccurrences]
          as DeletedOccurrenceInfoCollection?;

  /// <summary>
  /// Gets time zone of the start property of this meeting request.
  /// </summary>
  //        TimeZoneInfo get StartTimeZone => this.PropertyBag[AppointmentSchema.StartTimeZone];

  /// <summary>
  /// Gets time zone of the end property of this meeting request.
  /// </summary>
  //        TimeZoneInfo get EndTimeZone => this.PropertyBag[AppointmentSchema.EndTimeZone];

  /// <summary>
  /// Gets the type of conferencing that will be used during the meeting.
  /// </summary>
  int? get ConferenceType =>
      PropertyBag[AppointmentSchema.ConferenceType] as int?;

  /// <summary>
  /// Gets a value indicating whether new time proposals are allowed for attendees of this meeting.
  /// </summary>
  bool? get AllowNewTimeProposal =>
      PropertyBag[AppointmentSchema.AllowNewTimeProposal] as bool?;

  /// <summary>
  /// Gets a value indicating whether this is an online meeting.
  /// </summary>
  bool? get IsOnlineMeeting =>
      PropertyBag[AppointmentSchema.IsOnlineMeeting] as bool?;

  /// <summary>
  /// Gets the URL of the meeting workspace. A meeting workspace is a shared Web site for planning meetings and tracking results.
  /// </summary>
  String? get MeetingWorkspaceUrl =>
      PropertyBag[AppointmentSchema.MeetingWorkspaceUrl] as String?;

  /// <summary>
  /// Gets the URL of the Microsoft NetShow online meeting.
  /// </summary>
  String? get NetShowUrl =>
      PropertyBag[AppointmentSchema.NetShowUrl] as String?;

  @override
  ServiceObjectDefinitionAttribute getServiceObjectDefinitionAttribute() {
    return ServiceObjectDefinitionAttribute(XmlElementNames.MeetingRequest);
  }
}
