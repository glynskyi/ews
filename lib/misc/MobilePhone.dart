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

import 'package:ews/Exceptions/ServiceValidationException.dart';
import 'package:ews/Interfaces/ISelfValidate.dart';
import 'package:ews/misc/StringUtils.dart';

/// <summary>
/// Represents a mobile phone.
/// </summary>
class MobilePhone implements ISelfValidate {
  /// <summary>
  /// Name of the mobile phone.
  /// </summary>
  String? _name;

  /// <summary>
  /// Phone number of the mobile phone.
  /// </summary>
  String? _phoneNumber;

  /// <summary>
  /// Initializes a new instance of the <see cref="MobilePhone"/> class.
  /// </summary>
  MobilePhone();

  /// <summary>
  /// Initializes a new instance of the <see cref="MobilePhone"/> class.
  /// </summary>
  /// <param name="name">The name associated with the mobile phone.</param>
  /// <param name="phoneNumber">The mobile phone number.</param>
  MobilePhone.withNumber(String? name, String? phoneNumber)
    : _name = name,
      _phoneNumber = phoneNumber;

  /// <summary>
  /// Gets or sets the name associated with this mobile phone.
  /// </summary>
  String? get Name => _name;

  set Name(String? value) => _name = value;

  /// <summary>
  /// Gets or sets the number of this mobile phone.
  /// </summary>
  String? get PhoneNumber => _phoneNumber;

  set PhoneNumber(String? value) => _phoneNumber = value;

  /// <summary>
  /// Validates this instance.
  /// </summary>
  @override
  void Validate() {
    if (StringUtils.IsNullOrEmpty(PhoneNumber)) {
      throw ServiceValidationException("PhoneNumber cannot be empty.");
    }
  }
}
