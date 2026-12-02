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
import 'package:ews/ComplexProperties/AppointmentOccurrenceId.dart';
import 'package:ews/ComplexProperties/AttendeeCollection.dart';
import 'package:ews/ComplexProperties/DeletedOccurrenceInfoCollection.dart';
import 'package:ews/ComplexProperties/EmailAddress.dart';
import 'package:ews/ComplexProperties/EnhancedLocation.dart' as complex;
import 'package:ews/ComplexProperties/FolderId.dart';
import 'package:ews/ComplexProperties/ItemAttachment.dart';
import 'package:ews/ComplexProperties/ItemCollection.dart';
import 'package:ews/ComplexProperties/ItemId.dart';
import 'package:ews/ComplexProperties/MessageBody.dart';
import 'package:ews/ComplexProperties/OccurrenceInfo.dart';
import 'package:ews/ComplexProperties/OccurrenceInfoCollection.dart';
import 'package:ews/ComplexProperties/OnlineMeetingSettings.dart' as complex;
import 'package:ews/ComplexProperties/Recurrence/Patterns/Recurrence.dart'
    as complex;
import 'package:ews/ComplexProperties/RecurringAppointmentMasterId.dart';
import 'package:ews/Core/EwsUtilities.dart';
import 'package:ews/Core/ExchangeService.dart';
import 'package:ews/Core/PropertySet.dart';
import 'package:ews/Core/ServiceObjects/Items/Item.dart';
import 'package:ews/Core/ServiceObjects/ResponseObjects/AcceptMeetingInvitationMessage.dart';
import 'package:ews/Core/ServiceObjects/ResponseObjects/CancelMeetingMessage.dart';
import 'package:ews/Core/ServiceObjects/ResponseObjects/DeclineMeetingInvitationMessage.dart';
import 'package:ews/Core/ServiceObjects/ResponseObjects/ResponseMessage.dart';
import 'package:ews/Core/ServiceObjects/Schemas/AppointmentSchema.dart';
import 'package:ews/Core/ServiceObjects/Schemas/ServiceObjectSchema.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/AppointmentType.dart' as enumerations;
import 'package:ews/Enumerations/ConflictResolutionMode.dart';
import 'package:ews/Enumerations/DeleteMode.dart';
import 'package:ews/Enumerations/ExchangeVersion.dart';
import 'package:ews/Enumerations/LegacyFreeBusyStatus.dart' as enumerations;
import 'package:ews/Enumerations/MessageDisposition.dart';
import 'package:ews/Enumerations/ResponseMessageType.dart';
import 'package:ews/Enumerations/ResponseType.dart';
import 'package:ews/Enumerations/SendCancellationsMode.dart';
import 'package:ews/Enumerations/SendInvitationsMode.dart';
import 'package:ews/Enumerations/SendInvitationsOrCancellationsMode.dart';
import 'package:ews/Enumerations/WellKnownFolderName.dart';
import 'package:ews/Exceptions/ServiceLocalException.dart';
import 'package:ews/Core/ExchangeServiceBase.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:ews/Interfaces/ICalendarActionProvider.dart';
import 'package:ews/misc/CalendarActionResults.dart';
import 'package:ews/misc/TimeSpan.dart';

/// <summary>
/// Represents an appointment or a meeting. Properties available on appointments are defined in the AppointmentSchema class.
/// </summary>
//    [Attachable]
//    [ServiceObjectDefinition(XmlElementNames.CalendarItem)]
class Appointment extends Item implements ICalendarActionProvider {
  /// <summary>
  /// Initializes an unsaved local instance of <see cref="Appointment"/>. To bind to an existing appointment, use Appointment.Bind() instead.
  /// </summary>
  /// <param name="service">The ExchangeService instance to which this appointmtnt is bound.</param>
  Appointment(ExchangeService service) : super(service) {
    // If we're running against Exchange 2007, we need to explicitly preset
    // the StartTimeZone property since Exchange 2007 will otherwise scope
    // start and end to UTC.
    if (service.RequestedServerVersion == ExchangeVersion.Exchange2007_SP1) {
      _presetStartTimeZone(service);
    }
  }

  /// <summary>
  /// Initializes a new instance of Appointment.
  /// </summary>
  /// <param name="parentAttachment">Parent attachment.</param>
  /// <param name="isNew">If true, attachment is new.</param>
  Appointment.withAttachment(ItemAttachment parentAttachment, bool isNew)
    : super.withAttachment(parentAttachment) {
    // If we're running against Exchange 2007, we need to explicitly preset
    // the StartTimeZone property since Exchange 2007 will otherwise scope
    // start and end to UTC.
    if (parentAttachment.Service.RequestedServerVersion ==
        ExchangeVersion.Exchange2007_SP1) {
      if (isNew) {
        _presetStartTimeZone(parentAttachment.Service);
      }
    }
  }

  /// <summary>
  /// Binds to an existing appointment and loads the specified set of properties.
  /// Calling this method results in a call to EWS.
  /// </summary>
  /// <param name="service">The service to use to bind to the appointment.</param>
  /// <param name="id">The Id of the appointment to bind to.</param>
  /// <param name="propertySet">The set of properties to load.</param>
  /// <returns>An Appointment instance representing the appointment corresponding to the specified Id.</returns>
  static Future<Appointment> BindWithItemIdAndPropertySet(
    ExchangeService service,
    ItemId id,
    PropertySet propertySet,
  ) {
    return service.BindToItemGeneric<Appointment>(id, propertySet);
  }

  /// <summary>
  /// Binds to an existing appointment and loads its first class properties.
  /// Calling this method results in a call to EWS.
  /// </summary>
  /// <param name="service">The service to use to bind to the appointment.</param>
  /// <param name="id">The Id of the appointment to bind to.</param>
  /// <returns>An Appointment instance representing the appointment corresponding to the specified Id.</returns>
  static Future<Appointment> BindWithItemId(
    ExchangeService service,
    ItemId id,
  ) {
    return Appointment.BindWithItemIdAndPropertySet(
      service,
      id,
      PropertySet.FirstClassProperties,
    );
  }

  /// <summary>
  /// Binds to an occurence of an existing appointment and loads its first class properties.
  /// Calling this method results in a call to EWS.
  /// </summary>
  /// <param name="service">The service to use to bind to the appointment.</param>
  /// <param name="recurringMasterId">The Id of the recurring master that the index represents an occurrence of.</param>
  /// <param name="occurenceIndex">The index of the occurrence.</param>
  /// <returns>An Appointment instance representing the appointment occurence corresponding to the specified occurence index .</returns>
  static Future<Appointment> BindToOccurrence(
    ExchangeService service,
    ItemId recurringMasterId,
    int occurenceIndex,
  ) {
    return Appointment.BindToOccurrenceWithPropertySet(
      service,
      recurringMasterId,
      occurenceIndex,
      PropertySet.FirstClassProperties,
    );
  }

  /// <summary>
  /// Binds to an occurence of an existing appointment and loads the specified set of properties.
  /// Calling this method results in a call to EWS.
  /// </summary>
  /// <param name="service">The service to use to bind to the appointment.</param>
  /// <param name="recurringMasterId">The Id of the recurring master that the index represents an occurrence of.</param>
  /// <param name="occurenceIndex">The index of the occurrence.</param>
  /// <param name="propertySet">The set of properties to load.</param>
  /// <returns>An Appointment instance representing the appointment occurence corresponding to the specified occurence index.</returns>
  static Future<Appointment> BindToOccurrenceWithPropertySet(
    ExchangeService service,
    ItemId recurringMasterId,
    int occurenceIndex,
    PropertySet propertySet,
  ) {
    AppointmentOccurrenceId occurenceId = AppointmentOccurrenceId(
      recurringMasterId.UniqueId!,
      occurenceIndex,
    );
    return Appointment.BindWithItemIdAndPropertySet(
      service,
      occurenceId,
      propertySet,
    );
  }

  /// <summary>
  /// Binds to the master appointment of a recurring series and loads its first class properties.
  /// Calling this method results in a call to EWS.
  /// </summary>
  /// <param name="service">The service to use to bind to the appointment.</param>
  /// <param name="occurrenceId">The Id of one of the occurrences in the series.</param>
  /// <returns>An Appointment instance representing the master appointment of the recurring series to which the specified occurrence belongs.</returns>
  static Future<Appointment> BindToRecurringMaster(
    ExchangeService service,
    ItemId occurrenceId,
  ) {
    return Appointment.BindToRecurringMasterWithPropertySet(
      service,
      occurrenceId,
      PropertySet.FirstClassProperties,
    );
  }

  /// <summary>
  /// Binds to the master appointment of a recurring series and loads the specified set of properties.
  /// Calling this method results in a call to EWS.
  /// </summary>
  /// <param name="service">The service to use to bind to the appointment.</param>
  /// <param name="occurrenceId">The Id of one of the occurrences in the series.</param>
  /// <param name="propertySet">The set of properties to load.</param>
  /// <returns>An Appointment instance representing the master appointment of the recurring series to which the specified occurrence belongs.</returns>
  static Future<Appointment> BindToRecurringMasterWithPropertySet(
    ExchangeService service,
    ItemId occurrenceId,
    PropertySet propertySet,
  ) {
    RecurringAppointmentMasterId recurringMasterId =
        RecurringAppointmentMasterId(occurrenceId.UniqueId!);
    return Appointment.BindWithItemIdAndPropertySet(
      service,
      recurringMasterId,
      propertySet,
    );
  }

  /// <summary>
  /// method to return the schema associated with this type of object.
  /// </summary>
  /// <returns>The schema associated with this type of object.</returns>
  @override
  ServiceObjectSchema GetSchema() {
    return AppointmentSchema.Instance;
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
  /// Gets a value indicating whether a time zone SOAP header should be emitted in a CreateItem
  /// or UpdateItem request so this item can be property saved or updated.
  /// </summary>
  /// <param name="isUpdateOperation">Indicates whether the operation being petrformed is an update operation.</param>
  /// <returns>
  ///     <c>true</c> if a time zone SOAP header should be emitted; otherwise, <c>false</c>.
  /// </returns>
  @override
  bool GetIsTimeZoneHeaderRequired(bool isUpdateOperation) {
    if (isUpdateOperation) {
      return false;
    } else {
      bool isStartTimeZoneSetOrUpdated = PropertyBag.IsPropertyUpdated(
        AppointmentSchema.StartTimeZone,
      );
      bool isEndTimeZoneSetOrUpdated = PropertyBag.IsPropertyUpdated(
        AppointmentSchema.EndTimeZone,
      );

      if (isStartTimeZoneSetOrUpdated && isEndTimeZoneSetOrUpdated) {
        // If both StartTimeZone and EndTimeZone have been set or updated and are the same as the service's
        // time zone, we emit the time zone header and StartTimeZone and EndTimeZone are not emitted.
        final serviceTimeZone = Service.TimeZone;
        return serviceTimeZone != null &&
            (PropertyBag[AppointmentSchema.StartTimeZone] == serviceTimeZone ||
                PropertyBag[AppointmentSchema.EndTimeZone] == serviceTimeZone);
      } else {
        return true;
      }
    }
  }

  /// <summary>
  /// Determines whether properties defined with ScopedDateTimePropertyDefinition require custom time zone scoping.
  /// </summary>
  /// <returns>
  ///     <c>true</c> if this item type requires custom scoping for scoped date/time properties; otherwise, <c>false</c>.
  /// </returns>
  @override
  bool GetIsCustomDateTimeScopingRequired() {
    return true;
  }

  /// <summary>
  /// Validates this instance.
  /// </summary>
  @override
  void Validate() {
    super.Validate();

    //  Make sure that if we're on the Exchange2007_SP1 schema version, if any of the following
    //  properties are set or updated:
    //      o   Start
    //      o   End
    //      o   IsAllDayEvent
    //      o   Recurrence
    //  ... then, we must send the MeetingTimeZone element (which is generated from StartTimeZone for
    //  Exchange2007_SP1 requests (see StartTimeZonePropertyDefinition.cs).  If the StartTimeZone isn't
    //  in the property bag, then throw, because clients must supply the proper time zone - either by
    //  loading it from a currently-existing appointment, or by setting it directly.  Otherwise, to dirty
    //  the StartTimeZone property, we just set it to its current value.
    if ((Service.RequestedServerVersion == ExchangeVersion.Exchange2007_SP1) &&
        !Service.Exchange2007CompatibilityMode) {
      //              throw UnimplementedError("Appointment.Validate");
      if (PropertyBag.IsPropertyUpdated(AppointmentSchema.Start) ||
          PropertyBag.IsPropertyUpdated(AppointmentSchema.End) ||
          PropertyBag.IsPropertyUpdated(AppointmentSchema.IsAllDayEvent) ||
          PropertyBag.IsPropertyUpdated(AppointmentSchema.Recurrence)) {
        //  If the property isn't in the property bag, throw....
        //  C# throws StartTimeZoneRequired when the property is missing, but it is
        //  always preset there (TimeZoneInfo.Local). A Dart service has no time zone
        //  unless one is set, so without one the server keeps scoping to UTC as before.
        if (PropertyBag.Contains(AppointmentSchema.StartTimeZone)) {
          //  Set the time zone to its current value to force it to be sent with the request.
          PropertyBag[AppointmentSchema.StartTimeZone] =
              PropertyBag[AppointmentSchema.StartTimeZone];
        }
      }
    }
  }

  /// <summary>
  /// Creates a reply response to the organizer and/or attendees of the meeting.
  /// </summary>
  /// <param name="replyAll">Indicates whether the reply should go to the organizer only or to all the attendees.</param>
  /// <returns>A ResponseMessage representing the reply response that can subsequently be modified and sent.</returns>
  ResponseMessage CreateReply(bool replyAll) {
    ThrowIfThisIsNew();

    return ResponseMessage(
      this,
      replyAll ? ResponseMessageType.ReplyAll : ResponseMessageType.Reply,
    );
  }

  /// <summary>
  /// Replies to the organizer and/or the attendees of the meeting. Calling this method results in a call to EWS.
  /// </summary>
  /// <param name="bodyPrefix">The prefix to prepend to the body of the meeting.</param>
  /// <param name="replyAll">Indicates whether the reply should go to the organizer only or to all the attendees.</param>
  Future<void> Reply(MessageBody bodyPrefix, bool replyAll) async {
    ResponseMessage responseMessage = CreateReply(replyAll);

    responseMessage.BodyPrefix = bodyPrefix;

    await responseMessage.SendAndSaveCopy();
  }

  /// <summary>
  /// Creates a forward message from this appointment.
  /// </summary>
  /// <returns>A ResponseMessage representing the forward response that can subsequently be modified and sent.</returns>
  ResponseMessage CreateForward() {
    ThrowIfThisIsNew();

    return ResponseMessage(this, ResponseMessageType.Forward);
  }

  /// <summary>
  /// Forwards the appointment. Calling this method results in a call to EWS.
  /// </summary>
  /// <param name="bodyPrefix">The prefix to prepend to the original body of the message.</param>
  /// <param name="toRecipients">The recipients to forward the appointment to.</param>
  /// <remarks>
  /// Covers both C# overloads (params EmailAddress[] and IEnumerable&lt;EmailAddress&gt;):
  /// a Dart List is an Iterable.
  /// </remarks>
  Future<void> Forward(
    MessageBody bodyPrefix,
    Iterable<EmailAddress> toRecipients,
  ) async {
    ResponseMessage responseMessage = CreateForward();

    responseMessage.BodyPrefix = bodyPrefix;
    responseMessage.ToRecipients.AddRange(toRecipients);

    await responseMessage.SendAndSaveCopy();
  }

  /// <summary>
  /// Saves this appointment in the specified folder. Calling this method results in at least one call to EWS.
  /// Mutliple calls to EWS might be made if attachments have been added.
  /// </summary>
  /// <param name="destinationFolderName">The name of the folder in which to save this appointment.</param>
  /// <param name="sendInvitationsMode">Specifies if and how invitations should be sent if this appointment is a meeting.</param>
  Future<void> SaveWithWellKnownFolderAndSendInvitationsMode(
    WellKnownFolderName destinationFolderName,
    SendInvitationsMode sendInvitationsMode,
  ) {
    return InternalCreate(
      FolderId.fromWellKnownFolder(destinationFolderName),
      null,
      sendInvitationsMode,
    );
  }

  /// <summary>
  /// Saves this appointment in the specified folder. Calling this method results in at least one call to EWS.
  /// Mutliple calls to EWS might be made if attachments have been added.
  /// </summary>
  /// <param name="destinationFolderId">The Id of the folder in which to save this appointment.</param>
  /// <param name="sendInvitationsMode">Specifies if and how invitations should be sent if this appointment is a meeting.</param>
  Future<void> SaveWithFolderIdAndInvitationsMode(
    FolderId destinationFolderId,
    SendInvitationsMode sendInvitationsMode,
  ) {
    EwsUtilities.ValidateParam(destinationFolderId, "destinationFolderId");

    return InternalCreate(destinationFolderId, null, sendInvitationsMode);
  }

  /// <summary>
  /// Saves this appointment in the Calendar folder. Calling this method results in at least one call to EWS.
  /// Mutliple calls to EWS might be made if attachments have been added.
  /// </summary>
  /// <param name="sendInvitationsMode">Specifies if and how invitations should be sent if this appointment is a meeting.</param>
  Future<void> SaveWithSendInvitationsMode(
    SendInvitationsMode sendInvitationsMode,
  ) {
    return InternalCreate(null, null, sendInvitationsMode);
  }

  /// <summary>
  /// Applies the local changes that have been made to this appointment. Calling this method results in at least one call to EWS.
  /// Mutliple calls to EWS might be made if attachments have been added or removed.
  /// </summary>
  /// <param name="conflictResolutionMode">Specifies how conflicts should be resolved.</param>
  /// <param name="sendInvitationsOrCancellationsMode">Specifies if and how invitations or cancellations should be sent if this appointment is a meeting.</param>
  Future<void> UpdateWithSendInvitationsOrCancellationsMode(
    ConflictResolutionMode conflictResolutionMode,
    SendInvitationsOrCancellationsMode sendInvitationsOrCancellationsMode,
  ) async {
    // C# passes a null MessageDisposition here; ExchangeService.UpdateItem takes a
    // non-nullable one in Dart, so SaveOnly is used (what Item.Update sends as well).
    await InternalUpdate(
      null,
      conflictResolutionMode,
      MessageDisposition.SaveOnly,
      sendInvitationsOrCancellationsMode,
    );
  }

  /// <summary>
  /// Deletes this appointment. Calling this method results in a call to EWS.
  /// </summary>
  /// <param name="deleteMode">The deletion mode.</param>
  /// <param name="sendCancellationsMode">Specifies if and how cancellations should be sent if this appointment is a meeting.</param>
  Future<void> DeleteWithSendCancellationsMode(
    DeleteMode deleteMode,
    SendCancellationsMode sendCancellationsMode,
  ) {
    return InternalDelete(deleteMode, sendCancellationsMode, null);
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
  /// Creates a local meeting cancellation message that can be customized and sent.
  /// </summary>
  /// <returns>A CancelMeetingMessage representing the meeting cancellation message. </returns>
  CancelMeetingMessage CreateCancelMeetingMessage() {
    return CancelMeetingMessage(this);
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
  /// Cancels the meeting and sends cancellation messages to all attendees. Calling this method results in a call to EWS.
  /// </summary>
  /// <returns>
  /// A CalendarActionResults object containing the various items that were created or modified as a
  /// results of this operation.
  /// </returns>
  Future<CalendarActionResults> CancelMeeting() {
    return CreateCancelMeetingMessage().SendAndSaveCopy();
  }

  /// <summary>
  /// Cancels the meeting and sends cancellation messages to all attendees. Calling this method results in a call to EWS.
  /// </summary>
  /// <param name="cancellationMessageText">Cancellation message text sent to all attendees.</param>
  /// <returns>
  /// A CalendarActionResults object containing the various items that were created or modified as a
  /// results of this operation.
  /// </returns>
  Future<CalendarActionResults> CancelMeetingWithMessageText(
    String cancellationMessageText,
  ) {
    CancelMeetingMessage cancelMsg = CreateCancelMeetingMessage();
    // C# relies on the implicit string -> MessageBody (HTML) conversion.
    cancelMsg.Body = MessageBody.withText(cancellationMessageText);
    return cancelMsg.SendAndSaveCopy();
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
  /// Gets the default setting for sending cancellations on Delete.
  /// </summary>
  /// <returns>If Delete() is called on Appointment, we want to send cancellations and save a copy.</returns>
  @override
  SendCancellationsMode get DefaultSendCancellationsMode =>
      SendCancellationsMode.SendToAllAndSaveCopy;

  /// <summary>
  /// Gets the default settings for sending invitations on Save.
  /// </summary>
  @override
  SendInvitationsMode get DefaultSendInvitationsMode =>
      SendInvitationsMode.SendToAllAndSaveCopy;

  /// <summary>
  /// Gets the default settings for sending invitations or cancellations on Update.
  /// </summary>
  @override
  SendInvitationsOrCancellationsMode
  get DefaultSendInvitationsOrCancellationsMode =>
      SendInvitationsOrCancellationsMode.SendToAllAndSaveCopy;

  /// <summary>
  /// Gets or sets the start time of the appointment.
  /// </summary>
  DateTime? get Start => PropertyBag[AppointmentSchema.Start] as DateTime?;

  set Start(DateTime? value) => PropertyBag[AppointmentSchema.Start] = value;

  /// <summary>
  /// Gets or sets the end time of the appointment.
  /// </summary>
  DateTime? get End => PropertyBag[AppointmentSchema.End] as DateTime?;

  set End(DateTime? value) => PropertyBag[AppointmentSchema.End] = value;

  /// <summary>
  /// Gets the original start time of this appointment.
  /// </summary>
  DateTime? get OriginalStart =>
      PropertyBag[AppointmentSchema.OriginalStart] as DateTime?;

  /// <summary>
  /// Gets or sets a value indicating whether this appointment is an all day event.
  /// </summary>
  bool? get IsAllDayEvent =>
      PropertyBag[AppointmentSchema.IsAllDayEvent] as bool?;

  set IsAllDayEvent(bool? value) =>
      PropertyBag[AppointmentSchema.IsAllDayEvent] = value;

  /// <summary>
  /// Gets or sets a value indicating the free/busy status of the owner of this appointment.
  /// </summary>
  enumerations.LegacyFreeBusyStatus? get LegacyFreeBusyStatus =>
      PropertyBag[AppointmentSchema.LegacyFreeBusyStatus]
          as enumerations.LegacyFreeBusyStatus?;

  set LegacyFreeBusyStatus(enumerations.LegacyFreeBusyStatus? value) =>
      PropertyBag[AppointmentSchema.LegacyFreeBusyStatus] = value;

  /// <summary>
  /// Gets or sets the location of this appointment.
  /// </summary>
  String? get Location => PropertyBag[AppointmentSchema.Location] as String?;

  set Location(String? value) =>
      PropertyBag[AppointmentSchema.Location] = value;

  /// <summary>

  /// </summary>
  String? get When => PropertyBag[AppointmentSchema.When] as String?;

  /// <summary>
  /// Gets a value indicating whether the appointment is a meeting.
  /// </summary>
  bool? get IsMeeting => PropertyBag[AppointmentSchema.IsMeeting] as bool?;

  /// <summary>
  /// Gets a value indicating whether the appointment has been cancelled.
  /// </summary>
  bool? get IsCancelled => PropertyBag[AppointmentSchema.IsCancelled] as bool?;

  /// <summary>
  /// Gets a value indicating whether the appointment is recurring.
  /// </summary>
  bool? get IsRecurring => PropertyBag[AppointmentSchema.IsRecurring] as bool?;

  /// <summary>
  /// Gets a value indicating whether the meeting request has already been sent.
  /// </summary>
  bool? get MeetingRequestWasSent =>
      PropertyBag[AppointmentSchema.MeetingRequestWasSent] as bool?;

  /// <summary>
  /// Gets or sets a value indicating whether responses are requested when invitations are sent for this meeting.
  /// </summary>
  bool? get IsResponseRequested =>
      PropertyBag[AppointmentSchema.IsResponseRequested] as bool?;

  set IsResponseRequested(bool? value) =>
      PropertyBag[AppointmentSchema.IsResponseRequested] = value;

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
  /// Gets the organizer of this meeting. The Organizer property is read-only and is only relevant for attendees.
  /// The organizer of a meeting is automatically set to the user that created the meeting.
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
  /// Gets or sets the recurrence pattern for this appointment. Available recurrence pattern classes include
  /// Recurrence.DailyPattern, Recurrence.MonthlyPattern and Recurrence.YearlyPattern.
  /// </summary>
  complex.Recurrence? get Recurrence =>
      PropertyBag[AppointmentSchema.Recurrence] as complex.Recurrence?;

  set Recurrence(complex.Recurrence? value) {
    if (value != null) {
      if (value.IsRegenerationPattern) {
        throw ServiceLocalException(
          "Strings.RegenerationPatternsOnlyValidForTasks",
        );
      }
    }

    PropertyBag[AppointmentSchema.Recurrence] = value;
  }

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
  /// Gets or sets time zone of the start property of this appointment.
  /// </summary>
  /// Values read from the server are [tz.Location]s built from the server's
  /// time zone definition; a fixed-offset service [TimeZone] preset for
  /// Exchange 2007 is reported as null.
  tz.Location? get StartTimeZone =>
      switch (PropertyBag[AppointmentSchema.StartTimeZone]) {
        tz.Location location => location,
        _ => null,
      };

  set StartTimeZone(tz.Location? value) =>
      PropertyBag[AppointmentSchema.StartTimeZone] = value;

  /// <summary>
  /// Gets or sets time zone of the end property of this appointment.
  /// </summary>
  tz.Location? get EndTimeZone =>
      switch (PropertyBag[AppointmentSchema.EndTimeZone]) {
        tz.Location location => location,
        _ => null,
      };

  set EndTimeZone(tz.Location? value) =>
      PropertyBag[AppointmentSchema.EndTimeZone] = value;

  /// Exchange 2007 scopes start and end to UTC unless StartTimeZone is
  /// sent, so preset it to the service's time zone, as C# does.
  void _presetStartTimeZone(ExchangeServiceBase service) {
    final timeZone = service.TimeZone;
    if (timeZone != null) {
      PropertyBag[AppointmentSchema.StartTimeZone] = timeZone;
    }
  }

  /// <summary>
  /// Gets or sets the type of conferencing that will be used during the meeting.
  /// </summary>
  int? get ConferenceType =>
      PropertyBag[AppointmentSchema.ConferenceType] as int?;

  set ConferenceType(int? value) =>
      PropertyBag[AppointmentSchema.ConferenceType] = value;

  /// <summary>
  /// Gets or sets a value indicating whether new time proposals are allowed for attendees of this meeting.
  /// </summary>
  bool? get AllowNewTimeProposal =>
      PropertyBag[AppointmentSchema.AllowNewTimeProposal] as bool?;

  set AllowNewTimeProposal(bool? value) =>
      PropertyBag[AppointmentSchema.AllowNewTimeProposal] = value;

  /// <summary>
  /// Gets or sets a value indicating whether this is an online meeting.
  /// </summary>
  bool? get IsOnlineMeeting =>
      PropertyBag[AppointmentSchema.IsOnlineMeeting] as bool?;

  set IsOnlineMeeting(bool? value) =>
      PropertyBag[AppointmentSchema.IsOnlineMeeting] = value;

  /// <summary>
  /// Gets or sets the URL of the meeting workspace. A meeting workspace is a shared Web site for planning meetings and tracking results.
  /// </summary>
  String? get MeetingWorkspaceUrl =>
      PropertyBag[AppointmentSchema.MeetingWorkspaceUrl] as String?;

  set MeetingWorkspaceUrl(String? value) =>
      PropertyBag[AppointmentSchema.MeetingWorkspaceUrl] = value;

  /// <summary>
  /// Gets or sets the URL of the Microsoft NetShow online meeting.
  /// </summary>
  String? get NetShowUrl =>
      PropertyBag[AppointmentSchema.NetShowUrl] as String?;

  set NetShowUrl(String? value) =>
      PropertyBag[AppointmentSchema.NetShowUrl] = value;

  /// <summary>
  /// Gets or sets the ICalendar Uid.
  /// </summary>
  @override
  String? get ICalUid => PropertyBag[AppointmentSchema.ICalUid] as String?;

  set ICalUid(String? value) => PropertyBag[AppointmentSchema.ICalUid] = value;

  /// <summary>
  /// Gets the ICalendar RecurrenceId.
  /// </summary>
  DateTime? get ICalRecurrenceId =>
      PropertyBag[AppointmentSchema.ICalRecurrenceId] as DateTime?;

  /// <summary>
  /// Gets the ICalendar DateTimeStamp.
  /// </summary>
  DateTime? get ICalDateTimeStamp =>
      PropertyBag[AppointmentSchema.ICalDateTimeStamp] as DateTime?;

  /// <summary>
  /// Gets or sets the Enhanced location object.
  /// </summary>
  complex.EnhancedLocation? get EnhancedLocation =>
      PropertyBag[AppointmentSchema.EnhancedLocation]
          as complex.EnhancedLocation?;

  set EnhancedLocation(complex.EnhancedLocation? value) =>
      PropertyBag[AppointmentSchema.EnhancedLocation] = value;

  /// <summary>
  /// Gets the Url for joining an online meeting
  /// </summary>
  String? get JoinOnlineMeetingUrl =>
      PropertyBag[AppointmentSchema.JoinOnlineMeetingUrl] as String?;

  @override
  ServiceObjectDefinitionAttribute getServiceObjectDefinitionAttribute() {
    return ServiceObjectDefinitionAttribute(XmlElementNames.CalendarItem);
  }

  /// <summary>
  /// Gets the Online Meeting Settings
  /// </summary>
  complex.OnlineMeetingSettings? get OnlineMeetingSettings =>
      PropertyBag[AppointmentSchema.OnlineMeetingSettings]
          as complex.OnlineMeetingSettings?;
}
