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
import 'package:ews/Enumerations/ConflictType.dart' as enumerations;
import 'package:ews/Enumerations/LegacyFreeBusyStatus.dart';

/// <summary>
/// Represents a conflict in a meeting time suggestion.
/// </summary>
class Conflict extends ComplexProperty {
  final enumerations.ConflictType _conflictType;
  int _numberOfMembers = 0;
  int _numberOfMembersAvailable = 0;
  int _numberOfMembersWithConflict = 0;
  int _numberOfMembersWithNoData = 0;
  LegacyFreeBusyStatus? _freeBusyStatus;

  /// <summary>
  /// Initializes a new instance of the <see cref="Conflict"/> class.
  /// </summary>
  /// <param name="conflictType">The type of the conflict.</param>
  Conflict(this._conflictType) : super();

  /// <summary>
  /// Tries to read element from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <returns>True if appropriate element was read.</returns>
  @override
  Future<bool> TryReadElementFromXml(EwsServiceXmlReader reader) async {
    switch (reader.LocalName) {
      case XmlElementNames.NumberOfMembers:
        _numberOfMembers = (await reader.ReadElementValue<int>()) ?? 0;
        return true;
      case XmlElementNames.NumberOfMembersAvailable:
        _numberOfMembersAvailable = (await reader.ReadElementValue<int>()) ?? 0;
        return true;
      case XmlElementNames.NumberOfMembersWithConflict:
        _numberOfMembersWithConflict =
            (await reader.ReadElementValue<int>()) ?? 0;
        return true;
      case XmlElementNames.NumberOfMembersWithNoData:
        _numberOfMembersWithNoData =
            (await reader.ReadElementValue<int>()) ?? 0;
        return true;
      case XmlElementNames.BusyType:
        _freeBusyStatus = await reader.ReadElementValue<LegacyFreeBusyStatus>();
        return true;
      default:
        return false;
    }
  }

  /// <summary>
  /// Gets the type of the conflict.
  /// </summary>
  enumerations.ConflictType get ConflictType => _conflictType;

  /// <summary>
  /// Gets the number of users, resources, and rooms in the conflicting group. The value of this property
  /// is only meaningful when ConflictType is equal to ConflictType.GroupConflict.
  /// </summary>
  int get NumberOfMembers => _numberOfMembers;

  /// <summary>
  /// Gets the number of members who are available (whose status is Free) in the conflicting group. The value
  /// of this property is only meaningful when ConflictType is equal to ConflictType.GroupConflict.
  /// </summary>
  int get NumberOfMembersAvailable => _numberOfMembersAvailable;

  /// <summary>
  /// Gets the number of members who have a conflict (whose status is Busy, OOF or Tentative) in the conflicting
  /// group. The value of this property is only meaningful when ConflictType is equal to ConflictType.GroupConflict.
  /// </summary>
  int get NumberOfMembersWithConflict => _numberOfMembersWithConflict;

  /// <summary>
  /// Gets the number of members who do not have published free/busy data in the conflicting group. The value
  /// of this property is only meaningful when ConflictType is equal to ConflictType.GroupConflict.
  /// </summary>
  int get NumberOfMembersWithNoData => _numberOfMembersWithNoData;

  /// <summary>
  /// Gets the free/busy status of the conflicting attendee. The value of this property is only meaningful when
  /// ConflictType is equal to ConflictType.IndividualAttendee.
  /// </summary>
  LegacyFreeBusyStatus? get FreeBusyStatus => _freeBusyStatus;
}
