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

import 'package:ews/ComplexProperties/DictionaryProperty.dart';
import 'package:ews/ComplexProperties/PhoneNumberEntry.dart';
import 'package:ews/Enumerations/PhoneNumberKey.dart';
import 'package:ews/misc/OutParam.dart';

/// <summary>
/// Represents a dictionary of phone numbers.
/// </summary>
class PhoneNumberDictionary
    extends DictionaryProperty<PhoneNumberKey, PhoneNumberEntry> {
  /// <summary>
  /// Gets the field URI.
  /// </summary>
  /// <returns>Field URI.</returns>
  @override
  String GetFieldURI() {
    return "contacts:PhoneNumber";
  }

  /// <summary>
  /// Creates instance of dictionary entry.
  /// </summary>
  /// <returns>New instance.</returns>
  @override
  PhoneNumberEntry CreateEntryInstance() {
    return PhoneNumberEntry();
  }

  /// <summary>
  /// Gets or sets the phone number at the specified key.
  /// </summary>
  /// <param name="key">The key of the phone number to get or set.</param>
  /// <returns>The phone number at the specified key.</returns>
  String? operator [](PhoneNumberKey key) {
    return Entries[key]!.PhoneNumber;
  }

  operator []=(PhoneNumberKey key, String? value) {
    if (value == null) {
      InternalRemove(key);
    } else {
      if (Entries.containsKey(key)) {
        PhoneNumberEntry entry = Entries[key]!;
        entry.PhoneNumber = value;
        Changed();
      } else {
        PhoneNumberEntry entry = PhoneNumberEntry.withKey(key, value);
        InternalAdd(entry);
      }
    }
  }

  /// <summary>
  /// Tries to get the phone number associated with the specified key.
  /// </summary>
  /// <param name="key">The key.</param>
  /// <param name="phoneNumber">
  /// When this method returns, contains the phone number associated with the specified key,
  /// if the key is found; otherwise, null. This parameter is passed uninitialized.
  /// </param>
  /// <returns>
  /// true if the Dictionary contains a phone number associated with the specified key; otherwise, false.
  /// </returns>
  bool TryGetValue(PhoneNumberKey key, OutParam<String> phoneNumberOutParam) {
    PhoneNumberEntry? entry;

    if (Entries.containsKey(key)) {
      phoneNumberOutParam.param = entry!.PhoneNumber;
      return true;
    } else {
      phoneNumberOutParam.param = null;
      return false;
    }
  }
}
