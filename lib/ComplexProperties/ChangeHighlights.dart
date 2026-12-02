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
import 'package:ews/Core/XmlElementNames.dart';

/// <summary>
/// Encapsulates information on the changehighlights of a meeting request.
/// </summary>
class ChangeHighlights extends ComplexProperty {
  bool _hasLocationChanged = false;

  String? _location;

  bool _hasStartTimeChanged = false;

  DateTime? _start;

  bool _hasEndTimeChanged = false;

  DateTime? _end;

  /// <summary>
  /// Initializes a new instance of the <see cref="ChangeHighlights"/> class.
  /// </summary>
  ChangeHighlights();

  /// <summary>
  /// Tries to read element from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <returns>True if element was read.</returns>
  @override
  Future<bool> TryReadElementFromXml(EwsServiceXmlReader reader) async {
    switch (reader.LocalName) {
      case XmlElementNames.HasLocationChanged:
        _hasLocationChanged = (await reader.ReadElementValue<bool>())!;
        return true;
      case XmlElementNames.Location:
        _location = await reader.ReadElementValue<String>();
        return true;
      case XmlElementNames.HasStartTimeChanged:
        _hasStartTimeChanged = (await reader.ReadElementValue<bool>())!;
        return true;
      case XmlElementNames.Start:
        _start = (await reader.ReadElementValueAsDateTime())!;
        return true;
      case XmlElementNames.HasEndTimeChanged:
        _hasEndTimeChanged = (await reader.ReadElementValue<bool>())!;
        return true;
      case XmlElementNames.End:
        _end = (await reader.ReadElementValueAsDateTime())!;
        return true;
      default:
        return false;
    }
  }

  /// <summary>
  /// Gets a value indicating whether the location has changed.
  /// </summary>
  bool get HasLocationChanged => _hasLocationChanged;

  /// <summary>
  /// Gets the old location
  /// </summary>
  String? get Location => _location;

  /// <summary>
  /// Gets a value indicating whether the the start time has changed.
  /// </summary>
  bool get HasStartTimeChanged => _hasStartTimeChanged;

  /// <summary>
  /// Gets the old start date and time of the meeting.
  /// </summary>
  DateTime? get Start => _start;

  /// <summary>
  /// Gets a value indicating whether the the end time has changed.
  /// </summary>
  bool get HasEndTimeChanged => _hasEndTimeChanged;

  /// <summary>
  /// Gets the old end date and time of the meeting.
  /// </summary>
  DateTime? get End => _end;
}
