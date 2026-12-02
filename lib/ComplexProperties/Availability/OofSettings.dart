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
import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/EwsServiceXmlWriter.dart';
import 'package:ews/Core/EwsUtilities.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/OofExternalAudience.dart';
import 'package:ews/Enumerations/OofState.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/Exceptions/ArgumentException.dart';
import 'package:ews/misc/Availability/OofReply.dart';
import 'package:ews/misc/Availability/TimeWindow.dart';

/// <summary>
/// Represents a user's Out of Office (OOF) settings.
/// </summary>
class OofSettings extends ComplexProperty {
  OofState _state = OofState.Disabled;
  OofExternalAudience _externalAudience = OofExternalAudience.None;
  OofExternalAudience _allowExternalOof = OofExternalAudience.None;
  TimeWindow? _duration;
  OofReply? _internalReply;
  OofReply? _externalReply;

  /// <summary>
  /// Serializes an OofReply. Emits an empty OofReply in case the one passed in is null.
  /// </summary>
  /// <param name="oofReply">The oof reply.</param>
  /// <param name="writer">The writer.</param>
  /// <param name="xmlElementName">Name of the XML element.</param>
  void _SerializeOofReply(
    OofReply? oofReply,
    EwsServiceXmlWriter writer,
    String xmlElementName,
  ) {
    if (oofReply != null) {
      oofReply.WriteToXml(writer, xmlElementName);
    } else {
      OofReply.WriteEmptyReplyToXml(writer, xmlElementName);
    }
  }

  /// <summary>
  /// Initializes a new instance of OofSettings.
  /// </summary>
  OofSettings() : super();

  /// <summary>
  /// Tries to read element from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <returns>True if appropriate element was read.</returns>
  @override
  Future<bool> TryReadElementFromXml(EwsServiceXmlReader reader) async {
    switch (reader.LocalName) {
      case XmlElementNames.OofState:
        _state = (await reader.ReadValue<OofState>())!;
        return true;
      case XmlElementNames.ExternalAudience:
        _externalAudience = (await reader.ReadValue<OofExternalAudience>())!;
        return true;
      case XmlElementNames.Duration:
        _duration = TimeWindow.empty();
        await _duration!.LoadFromXml(reader);
        return true;
      case XmlElementNames.InternalReply:
        _internalReply = OofReply();
        await _internalReply!.LoadFromXml(reader, reader.LocalName);
        return true;
      case XmlElementNames.ExternalReply:
        _externalReply = OofReply();
        await _externalReply!.LoadFromXml(reader, reader.LocalName);
        return true;
      default:
        return false;
    }
  }

  /// <summary>
  /// Writes elements to XML.
  /// </summary>
  /// <param name="writer">The writer.</param>
  @override
  void WriteElementsToXml(EwsServiceXmlWriter writer) {
    super.WriteElementsToXml(writer);

    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.OofState,
      State,
    );

    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.ExternalAudience,
      ExternalAudience,
    );

    if (Duration != null && State == OofState.Scheduled) {
      Duration!.WriteToXml(writer, XmlElementNames.Duration);
    }

    _SerializeOofReply(InternalReply, writer, XmlElementNames.InternalReply);
    _SerializeOofReply(ExternalReply, writer, XmlElementNames.ExternalReply);
  }

  /// <summary>
  /// Gets or sets the user's OOF state.
  /// </summary>
  /// <value>The user's OOF state.</value>
  OofState get State => _state;

  set State(OofState value) => _state = value;

  /// <summary>
  /// Gets or sets a value indicating who should receive external OOF messages.
  /// </summary>
  OofExternalAudience get ExternalAudience => _externalAudience;

  set ExternalAudience(OofExternalAudience value) => _externalAudience = value;

  /// <summary>
  /// Gets or sets the duration of the OOF status when State is set to OofState.Scheduled.
  /// </summary>
  TimeWindow? get Duration => _duration;

  set Duration(TimeWindow? value) => _duration = value;

  /// <summary>
  /// Gets or sets the OOF response sent other users in the user's domain or trusted domain.
  /// </summary>
  OofReply? get InternalReply => _internalReply;

  set InternalReply(OofReply? value) => _internalReply = value;

  /// <summary>
  /// Gets or sets the OOF response sent to addresses outside the user's domain or trusted domain.
  /// </summary>
  OofReply? get ExternalReply => _externalReply;

  set ExternalReply(OofReply? value) => _externalReply = value;

  /// <summary>
  /// Gets a value indicating the authorized external OOF notifications.
  /// </summary>
  OofExternalAudience get AllowExternalOof => _allowExternalOof;

  set AllowExternalOof(OofExternalAudience value) => _allowExternalOof = value;

  /// <summary>
  /// Validates this instance.
  /// </summary>
  @override
  void InternalValidate() {
    super.InternalValidate();

    if (State == OofState.Scheduled) {
      if (Duration == null) {
        throw ArgumentException(
          "Duration must be specified when State is equal to Scheduled.",
        );
      }

      EwsUtilities.ValidateParam(Duration, "Duration");
    }
  }
}
