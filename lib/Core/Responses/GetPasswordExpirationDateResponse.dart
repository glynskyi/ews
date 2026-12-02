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
import 'package:ews/Core/Responses/ServiceResponse.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';

/// <summary>
/// Represents the response to a GetPasswordExpirationDate operation
/// </summary>
class GetPasswordExpirationDateResponse extends ServiceResponse {
  DateTime? _passwordExpirationDate;

  /// <summary>
  /// Initializes a new instance of the <see cref="GetPasswordExpirationDateResponse"/> class.
  /// </summary>
  GetPasswordExpirationDateResponse() : super();

  /// <summary>
  /// Reads response elements from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  @override
  Future<void> ReadElementsFromXml(EwsServiceXmlReader reader) async {
    await super.ReadElementsFromXml(reader);

    // The C# API reads this element with XmlNamespace.NotSpecified; Exchange
    // puts it in the messages namespace (as a default xmlns), which the Dart
    // reader matches by namespace URI.
    await reader.ReadStartElementWithNamespace(
      XmlNamespace.Messages,
      XmlElementNames.PasswordExpirationDate,
    );
    _passwordExpirationDate = await reader.ReadElementValueAsDateTime();
  }

  /// <summary>
  /// Password expiration date
  /// </summary>
  DateTime? get PasswordExpirationDate => _passwordExpirationDate;
}
