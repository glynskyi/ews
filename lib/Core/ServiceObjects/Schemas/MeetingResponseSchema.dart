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
import 'package:ews/Core/ServiceObjects/Schemas/AppointmentSchema.dart';
import 'package:ews/Core/ServiceObjects/Schemas/MeetingMessageSchema.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/ExchangeVersion.dart';
import 'package:ews/Enumerations/PropertyDefinitionFlags.dart';
import 'package:ews/PropertyDefinitions/PropertyDefinition.dart';
import 'package:ews/PropertyDefinitions/ScopedDateTimePropertyDefinition.dart';

/// <summary>
/// Field URIs for MeetingMessage.
/// </summary>
class _MeetingResponseSchemaFieldUris {
  static const String ProposedStart = "meeting:ProposedStart";
  static const String ProposedEnd = "meeting:ProposedEnd";
}

/// <summary>
/// Represents the schema for meeting messages.
/// </summary>
//    [Schema]
class MeetingResponseSchema extends MeetingMessageSchema {
  /// <summary>
  /// Defines the Start property.
  /// </summary>
  static PropertyDefinition Start = AppointmentSchema.Start;

  /// <summary>
  /// Defines the End property.
  /// </summary>
  static PropertyDefinition End = AppointmentSchema.End;

  /// <summary>
  /// Defines the Location property.
  /// </summary>
  static PropertyDefinition Location = AppointmentSchema.Location;

  /// <summary>
  /// Defines the AppointmentType property.
  /// </summary>
  static PropertyDefinition AppointmentType = AppointmentSchema.AppointmentType;

  /// <summary>
  /// Defines the Recurrence property.
  /// </summary>
  static PropertyDefinition Recurrence = AppointmentSchema.Recurrence;

  /// <summary>
  /// Defines the Proposed Start property.
  /// </summary>
  static PropertyDefinition ProposedStart =
      ScopedDateTimePropertyDefinition.withUriAndFlags(
        XmlElementNames.ProposedStart,
        _MeetingResponseSchemaFieldUris.ProposedStart,
        [PropertyDefinitionFlags.CanFind],
        ExchangeVersion.Exchange2013,
        (ExchangeVersion version) {
          return AppointmentSchema.StartTimeZone;
        },
      );

  /// <summary>
  /// Defines the Proposed End property.
  /// </summary>
  static PropertyDefinition ProposedEnd =
      ScopedDateTimePropertyDefinition.withUriAndFlags(
        XmlElementNames.ProposedEnd,
        _MeetingResponseSchemaFieldUris.ProposedEnd,
        [PropertyDefinitionFlags.CanFind],
        ExchangeVersion.Exchange2013,
        (ExchangeVersion version) {
          return AppointmentSchema.EndTimeZone;
        },
      );

  /// <summary>
  /// Enhanced Location property.
  /// </summary>
  static PropertyDefinition EnhancedLocation =
      AppointmentSchema.EnhancedLocation;

  // This must be after the declaration of property definitions
  static MeetingResponseSchema Instance = MeetingResponseSchema();

  /// <summary>
  /// Registers properties.
  /// </summary>
  /// <remarks>
  /// IMPORTANT NOTE: PROPERTIES MUST BE REGISTERED IN SCHEMA ORDER (i.e. the same order as they are defined in types.xsd)
  /// </remarks>
  @override
  void RegisterProperties() {
    super.RegisterProperties();

    RegisterProperty(Start);
    RegisterProperty(End);
    RegisterProperty(Location);
    RegisterProperty(Recurrence);
    RegisterProperty(AppointmentType);
    RegisterProperty(ProposedStart);
    RegisterProperty(ProposedEnd);
    RegisterProperty(EnhancedLocation);
  }

  /// <summary>
  /// Initializes a new instance of the <see cref="MeetingMessageSchema"/> class.
  /// </summary>
  MeetingResponseSchema() : super();
}
