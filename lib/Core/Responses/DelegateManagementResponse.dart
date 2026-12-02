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

import 'package:ews/ComplexProperties/DelegateUser.dart';
import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/Responses/DelegateUserResponse.dart';
import 'package:ews/Core/Responses/ServiceResponse.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/ServiceError.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';

/// <summary>
/// Represents the response to a delegate managent-related operation.
/// </summary>
class DelegateManagementResponse extends ServiceResponse {
  final bool _readDelegateUsers;
  final List<DelegateUser>? _delegateUsers;
  List<DelegateUserResponse>? _delegateUserResponses;

  /// <summary>
  /// Initializes a new instance of the <see cref="DelegateManagementResponse"/> class.
  /// </summary>
  /// <param name="readDelegateUsers">if set to <c>true</c> [read delegate users].</param>
  /// <param name="delegateUsers">List of existing delegate users to load.</param>
  DelegateManagementResponse(this._readDelegateUsers, this._delegateUsers)
    : super();

  /// <summary>
  /// Reads response elements from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  @override
  Future<void> ReadElementsFromXml(EwsServiceXmlReader reader) async {
    if (ErrorCode == ServiceError.NoError) {
      _delegateUserResponses = <DelegateUserResponse>[];

      await reader.Read();

      if (reader.IsStartElementWithNamespace(
        XmlNamespace.Messages,
        XmlElementNames.ResponseMessages,
      )) {
        int delegateUserIndex = 0;
        do {
          await reader.Read();

          if (reader.IsStartElementWithNamespace(
            XmlNamespace.Messages,
            XmlElementNames.DelegateUserResponseMessageType,
          )) {
            DelegateUser? delegateUser;
            if (_readDelegateUsers && (_delegateUsers != null)) {
              delegateUser = _delegateUsers[delegateUserIndex];
            }

            DelegateUserResponse delegateUserResponse = DelegateUserResponse(
              _readDelegateUsers,
              delegateUser,
            );

            await delegateUserResponse.LoadFromXml(
              reader,
              XmlElementNames.DelegateUserResponseMessageType,
            );

            _delegateUserResponses!.add(delegateUserResponse);

            delegateUserIndex++;
          }
        } while (!reader.IsEndElementWithNamespace(
          XmlNamespace.Messages,
          XmlElementNames.ResponseMessages,
        ));
      }
    }
  }

  /// <summary>
  /// Gets a collection of responses for each of the delegate users concerned by the operation.
  /// </summary>
  List<DelegateUserResponse>? get DelegateUserResponses =>
      _delegateUserResponses;
}
