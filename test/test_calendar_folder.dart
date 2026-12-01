import 'dart:convert';

import 'package:ews/ews.dart';
import 'package:ews/misc/Std/EnumToString.dart';
import 'package:test/test.dart';

import '_shared.dart';

void main() {
  test('load events', () async {
    final service = prepareExchangeService(primaryUserCredential);
    DateTime startDate = DateTime.now().subtract(Duration(days: 31));
    DateTime endDate = DateTime.now().add(Duration(days: 365));
    const int NUM_APPTS = 50;

    //    ExtendedPropertyDefinition extendedPropertyDefinition =
    //    new ExtendedPropertyDefinition.withPropertySetAndId(PropertySetId., "Expiration Date", MapiPropertyType.String);

    // Initialize the calendar folder object with only the folder ID.
    CalendarFolder calendar =
        await CalendarFolder.BindWithWellKnownFolderAndPropertySet(
          service,
          WellKnownFolderName.Calendar,
          PropertySet.idOnly(),
        );

    // Set the start and end time and number of appointments to retrieve.
    CalendarView cView = CalendarView.withMaxItemsReturned(
      startDate,
      endDate,
      NUM_APPTS,
    );

    // Limit the properties returned to the appointment's subject, start time, and end time.
    final specialProperty =
        ExtendedPropertyDefinition.withDefaultPropertySetAndId(
          DefaultExtendedPropertySet.Meeting,
          3,
          MapiPropertyType.Binary,
        );
    cView.PropertySet = PropertySet.fromPropertyDefinitions([
      specialProperty,
      ItemSchema.Subject,
      AppointmentSchema.Start,
      AppointmentSchema.End,
      AppointmentSchema.AppointmentType,
      AppointmentSchema.Duration,
    ]);

    // Retrieve a collection of appointments by using the calendar view.
    FindItemsResults<Appointment> appointments =
        await calendar.FindAppointments(cView);

    print("MoreAvailable : ${appointments.moreAvailable}");

    for (Appointment a in appointments) {
      if (a.ExtendedProperties.isNotEmpty) {
        final ExtendedProperty specialPropertyValue =
            a.ExtendedProperties.first;
        print("3: ${base64.encode(specialPropertyValue.Value as List<int>)} ");
      }
      //      print("ICalUid: " + a.ICalUid.toString() + " ");
      print("Subject: ${a.Subject} ");
      print("Start: ${a.Start} ");
      print("End: ${a.End}");
      print("Duration: ${a.Duration}");
      //      print("IsCancelled: " + (a.IsCancelled ?? false).toString());
      print("Appointment Type: ${EnumToString.parse(a.AppointmentType)!}");

      //      final fullAppointment = await Appointment
      //          .BindWithItemIdAndPropertySet(service, a.Id, new PropertySet.fromPropertyDefinitions([AppointmentSchema.RequiredAttendees, AppointmentSchema.OptionalAttendees]));
      //
      //      print("Required Attendess: " + fullAppointment.RequiredAttendees.join(", "));
      print("");
    }
  });
}
