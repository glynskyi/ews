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

import 'dart:collection';
import 'dart:convert';
import 'dart:typed_data';

import 'package:ews/ComplexProperties/ComplexProperty.dart';
import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/EwsServiceXmlWriter.dart';
import 'package:ews/Core/EwsUtilities.dart';
import 'package:ews/Core/ExchangeService.dart';
import 'package:ews/Core/ExchangeServiceBase.dart';
import 'package:ews/Core/XmlAttributeNames.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/UserConfigurationDictionaryObjectType.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/Exceptions/ServiceLocalException.dart';
import 'package:ews/misc/OutParam.dart';

/// <summary>
/// Represents an explicitly typed integer value of a user configuration dictionary.
/// </summary>
/// <remarks>
/// Dart has a single int type, while EWS distinguishes Byte, Integer32, UnsignedInteger32,
/// Integer64 and UnsignedInteger64 dictionary objects (C# byte, int, uint, long and ulong).
/// A plain Dart int is written as Integer32 when it fits in 32 bits and as Integer64 otherwise;
/// use this class to send a specific type. Values read from the server are returned as plain
/// int for Integer32 and as instances of this class for the other integer types, so that
/// the type is preserved when the dictionary is written back.
/// </remarks>
class UserConfigurationDictionaryInteger {
  static final BigInt _byteMax = BigInt.from(0xFF);
  static final BigInt _int32Min = BigInt.from(-0x80000000);
  static final BigInt _int32Max = BigInt.from(0x7FFFFFFF);
  static final BigInt _uint32Max = BigInt.from(0xFFFFFFFF);
  static final BigInt _int64Min = BigInt.parse("-9223372036854775808");
  static final BigInt _int64Max = BigInt.parse("9223372036854775807");
  static final BigInt _uint64Max = BigInt.parse("18446744073709551615");

  final UserConfigurationDictionaryObjectType _type;
  final BigInt _value;

  UserConfigurationDictionaryInteger._(this._type, this._value) {
    BigInt min;
    BigInt max;
    switch (_type) {
      case UserConfigurationDictionaryObjectType.Byte:
        min = BigInt.zero;
        max = _byteMax;
        break;
      case UserConfigurationDictionaryObjectType.Integer32:
        min = _int32Min;
        max = _int32Max;
        break;
      case UserConfigurationDictionaryObjectType.UnsignedInteger32:
        min = BigInt.zero;
        max = _uint32Max;
        break;
      case UserConfigurationDictionaryObjectType.Integer64:
        min = _int64Min;
        max = _int64Max;
        break;
      case UserConfigurationDictionaryObjectType.UnsignedInteger64:
        min = BigInt.zero;
        max = _uint64Max;
        break;
      default:
        throw ArgumentError.value(_type, "type", "Not an integer type");
    }
    if (_value < min || _value > max) {
      throw RangeError("Value $_value is out of range for ${_type.name}");
    }
  }

  /// <summary>
  /// Creates a Byte (C# byte) value.
  /// </summary>
  UserConfigurationDictionaryInteger.Byte(int value)
    : this._(UserConfigurationDictionaryObjectType.Byte, BigInt.from(value));

  /// <summary>
  /// Creates an Integer32 (C# int) value.
  /// </summary>
  UserConfigurationDictionaryInteger.Integer32(int value)
    : this._(
        UserConfigurationDictionaryObjectType.Integer32,
        BigInt.from(value),
      );

  /// <summary>
  /// Creates an UnsignedInteger32 (C# uint) value.
  /// </summary>
  UserConfigurationDictionaryInteger.UnsignedInteger32(int value)
    : this._(
        UserConfigurationDictionaryObjectType.UnsignedInteger32,
        BigInt.from(value),
      );

  /// <summary>
  /// Creates an Integer64 (C# long) value.
  /// </summary>
  UserConfigurationDictionaryInteger.Integer64(int value)
    : this._(
        UserConfigurationDictionaryObjectType.Integer64,
        BigInt.from(value),
      );

  /// <summary>
  /// Creates an UnsignedInteger64 (C# ulong) value.
  /// </summary>
  UserConfigurationDictionaryInteger.UnsignedInteger64(BigInt value)
    : this._(UserConfigurationDictionaryObjectType.UnsignedInteger64, value);

  /// <summary>
  /// Gets the dictionary object type of this value.
  /// </summary>
  UserConfigurationDictionaryObjectType get Type => _type;

  /// <summary>
  /// Gets the value.
  /// </summary>
  BigInt get Value => _value;

  /// <summary>
  /// Gets the value as int (UnsignedInteger64 values above 2^63-1 are not representable).
  /// </summary>
  int get IntValue => _value.toInt();

  @override
  bool operator ==(Object other) =>
      other is UserConfigurationDictionaryInteger &&
      other._type == _type &&
      other._value == _value;

  @override
  int get hashCode => Object.hash(_type, _value);

  @override
  String toString() => _value.toString();
}

/// <summary>
/// Represents a user configuration's Dictionary property.
/// </summary>
/// <remarks>
/// Supported keys and values (C# type -> Dart type):
/// DateTime -> DateTime, bool -> bool, byte[] -> Uint8List, string -> String,
/// string[] -> List&lt;String&gt;, int -> int (Integer32 when it fits in 32 bits,
/// Integer64 otherwise), byte/uint/long/ulong -> <see cref="UserConfigurationDictionaryInteger"/>.
/// </remarks>
//    [EditorBrowsable(EditorBrowsableState.Never)]
class UserConfigurationDictionary extends ComplexProperty
    with IterableMixin<MapEntry<Object, Object?>> {
  // TODO: Consider implementing IsDirty mechanism in ComplexProperty.
  final Map<Object, Object?> _dictionary = <Object, Object?>{};
  bool _isDirty = false;

  /// <summary>
  /// Initializes a new instance of <see cref="UserConfigurationDictionary"/> class.
  /// </summary>
  UserConfigurationDictionary() : super();

  /// <summary>
  /// Gets or sets the element with the specified key.
  /// </summary>
  /// <param name="key">The key of the element to get or set.</param>
  /// <returns>The element with the specified key.</returns>
  Object? operator [](Object key) {
    if (!_dictionary.containsKey(key)) {
      // C# Dictionary indexer throws KeyNotFoundException.
      throw ArgumentError.value(key, "key", "The given key was not present");
    }
    return _dictionary[key];
  }

  void operator []=(Object key, Object? value) {
    _ValidateEntry(key, value);

    _dictionary[key] = value;

    Changed();
  }

  /// <summary>
  /// Adds an element with the provided key and value to the user configuration dictionary.
  /// </summary>
  /// <param name="key">The object to use as the key of the element to add.</param>
  /// <param name="value">The object to use as the value of the element to add.</param>
  void Add(Object key, Object? value) {
    _ValidateEntry(key, value);

    if (_dictionary.containsKey(key)) {
      // C# Dictionary.Add throws ArgumentException for a duplicate key.
      throw ArgumentError.value(
        key,
        "key",
        "An item with the same key has already been added",
      );
    }
    _dictionary[key] = value;

    Changed();
  }

  /// <summary>
  /// Determines whether the user configuration dictionary contains an element with the specified key.
  /// </summary>
  /// <param name="key">The key to locate in the user configuration dictionary.</param>
  /// <returns>true if the user configuration dictionary contains an element with the key; otherwise false.</returns>
  bool ContainsKey(Object key) {
    return _dictionary.containsKey(key);
  }

  /// <summary>
  /// Removes the element with the specified key from the user configuration dictionary.
  /// </summary>
  /// <param name="key">The key of the element to remove.</param>
  /// <returns>true if the element is successfully removed; otherwise false.</returns>
  bool Remove(Object key) {
    bool isRemoved = _dictionary.containsKey(key);

    if (isRemoved) {
      _dictionary.remove(key);
      Changed();
    }

    return isRemoved;
  }

  /// <summary>
  /// Gets the value associated with the specified key.
  /// </summary>
  /// <param name="key">The key whose value to get.</param>
  /// <param name="value">When this method returns, the value associated with the specified key, if the key is found; otherwise, null.</param>
  /// <returns>true if the user configuration dictionary contains the key; otherwise false.</returns>
  bool TryGetValue(Object key, OutParam<Object> value) {
    if (_dictionary.containsKey(key)) {
      value.param = _dictionary[key];
      return true;
    }
    value.param = null;
    return false;
  }

  /// <summary>
  /// Gets the number of elements in the user configuration dictionary.
  /// </summary>
  int get Count => _dictionary.length;

  /// <summary>
  /// Removes all items from the user configuration dictionary.
  /// </summary>
  void Clear() {
    if (_dictionary.isNotEmpty) {
      _dictionary.clear();

      Changed();
    }
  }

  /// <summary>
  /// Returns an enumerator that iterates through the user configuration dictionary.
  /// </summary>
  /// <returns>An IEnumerator that can be used to iterate through the user configuration dictionary.</returns>
  @override
  Iterator<MapEntry<Object, Object?>> get iterator =>
      _dictionary.entries.iterator;

  /// <summary>
  /// Gets or sets the isDirty flag.
  /// </summary>
  bool get IsDirty => _isDirty;

  set IsDirty(bool value) => _isDirty = value;

  /// <summary>
  /// Instance was changed.
  /// </summary>
  @override
  void Changed() {
    super.Changed();

    _isDirty = true;
  }

  /// <summary>
  /// Writes elements to XML.
  /// </summary>
  /// <param name="writer">The writer.</param>
  @override
  void WriteElementsToXml(EwsServiceXmlWriter writer) {
    for (MapEntry<Object, Object?> dictionaryEntry in _dictionary.entries) {
      writer.WriteStartElement(
        XmlNamespace.Types,
        XmlElementNames.DictionaryEntry,
      );

      _WriteObjectToXml(
        writer,
        XmlElementNames.DictionaryKey,
        dictionaryEntry.key,
      );

      _WriteObjectToXml(
        writer,
        XmlElementNames.DictionaryValue,
        dictionaryEntry.value,
      );

      writer.WriteEndElement();
    }
  }

  /// <summary>
  /// Gets the type code.
  /// </summary>
  /// <param name="service">The service.</param>
  /// <param name="dictionaryObject">The dictionary object.</param>
  /// <param name="dictionaryObjectType">Type of the dictionary object.</param>
  /// <param name="valueAsString">The value as string.</param>
  static void _GetTypeCode(
    ExchangeServiceBase service,
    Object dictionaryObject,
    OutParam<UserConfigurationDictionaryObjectType> dictionaryObjectType,
    OutParam<String> valueAsString,
  ) {
    // Handle all other types by TypeCode
    if (dictionaryObject is bool) {
      dictionaryObjectType.param =
          UserConfigurationDictionaryObjectType.Boolean;
      valueAsString.param = EwsUtilities.BoolToXSBool(dictionaryObject);
    } else if (dictionaryObject is UserConfigurationDictionaryInteger) {
      dictionaryObjectType.param = dictionaryObject.Type;
      valueAsString.param = dictionaryObject.Value.toString();
    } else if (dictionaryObject is DateTime) {
      dictionaryObjectType.param =
          UserConfigurationDictionaryObjectType.DateTime;
      valueAsString.param = service.ConvertDateTimeToUniversalDateTimeString(
        dictionaryObject,
      );
    } else if (dictionaryObject is int) {
      dictionaryObjectType.param = _IsInt32(dictionaryObject)
          ? UserConfigurationDictionaryObjectType.Integer32
          : UserConfigurationDictionaryObjectType.Integer64;
      valueAsString.param = dictionaryObject.toString();
    } else if (dictionaryObject is String) {
      dictionaryObjectType.param = UserConfigurationDictionaryObjectType.String;
      valueAsString.param = dictionaryObject;
    } else {
      EwsUtilities.Assert(
        false,
        "UserConfigurationDictionary.WriteObjectValueToXml",
        "Unsupported type: ${dictionaryObject.runtimeType}",
      );
    }
  }

  static bool _IsInt32(int value) =>
      value >= -0x80000000 && value <= 0x7FFFFFFF;

  /// <summary>
  /// Gets the type of the object.
  /// </summary>
  /// <param name="type">The type.</param>
  /// <returns></returns>
  static UserConfigurationDictionaryObjectType _GetObjectTypeFromString(
    String type,
  ) {
    return UserConfigurationDictionaryObjectType.values.byName(type);
  }

  /// <summary>
  /// Writes a dictionary object (key or value) to Xml.
  /// </summary>
  /// <param name="writer">The writer.</param>
  /// <param name="xmlElementName">The Xml element name.</param>
  /// <param name="dictionaryObject">The object to write.</param>
  void _WriteObjectToXml(
    EwsServiceXmlWriter writer,
    String xmlElementName,
    Object? dictionaryObject,
  ) {
    writer.WriteStartElement(XmlNamespace.Types, xmlElementName);

    if (dictionaryObject == null) {
      EwsUtilities.Assert(
        xmlElementName != XmlElementNames.DictionaryKey,
        "UserConfigurationDictionary.WriteObjectToXml",
        "Key is null",
      );

      writer.WriteAttributeValueWithPrefix(
        EwsUtilities.EwsXmlSchemaInstanceNamespacePrefix,
        XmlAttributeNames.Nil,
        EwsUtilities.XSTrue,
      );
    } else {
      _WriteObjectValueToXml(writer, dictionaryObject);
    }

    writer.WriteEndElement();
  }

  /// <summary>
  /// Writes a dictionary Object's value to Xml.
  /// </summary>
  /// <param name="writer">The writer.</param>
  /// <param name="dictionaryObject">The dictionary object to write.</param>
  void _WriteObjectValueToXml(
    EwsServiceXmlWriter writer,
    Object dictionaryObject,
  ) {
    // This logic is based on Microsoft.Exchange.Services.Core.GetUserConfiguration.ConstructDictionaryObject().
    //
    // Object values are either:
    //   . an array of strings
    //   . a single value
    //
    // Single values can be:
    //   . base64 String (from a byte array)
    //   . datetime, boolean, byte, short, int, long, string, ushort, unint, ulong
    //
    // First check for a String array
    if (dictionaryObject is List<String?>) {
      _WriteEntryTypeToXml(
        writer,
        UserConfigurationDictionaryObjectType.StringArray,
      );

      for (String? arrayElement in dictionaryObject) {
        _WriteEntryValueToXml(writer, arrayElement);
      }
    } else {
      // if not a String array, all other object values are returned as a single element
      OutParam<UserConfigurationDictionaryObjectType> dictionaryObjectType =
          OutParam<UserConfigurationDictionaryObjectType>()
            ..param = UserConfigurationDictionaryObjectType.String;
      OutParam<String> valueAsString = OutParam<String>();

      if (dictionaryObject is Uint8List) {
        // Convert byte array to base64 string
        dictionaryObjectType.param =
            UserConfigurationDictionaryObjectType.ByteArray;
        valueAsString.param = base64.encode(dictionaryObject);
      } else {
        _GetTypeCode(
          writer.Service,
          dictionaryObject,
          dictionaryObjectType,
          valueAsString,
        );
      }

      _WriteEntryTypeToXml(writer, dictionaryObjectType.param!);
      _WriteEntryValueToXml(writer, valueAsString.param);
    }
  }

  /// <summary>
  /// Writes a dictionary entry type to Xml.
  /// </summary>
  /// <param name="writer">The writer.</param>
  /// <param name="dictionaryObjectType">Type to write.</param>
  void _WriteEntryTypeToXml(
    EwsServiceXmlWriter writer,
    UserConfigurationDictionaryObjectType dictionaryObjectType,
  ) {
    writer.WriteStartElement(XmlNamespace.Types, XmlElementNames.Type);
    writer.WriteValue(dictionaryObjectType.name, XmlElementNames.Type);
    writer.WriteEndElement();
  }

  /// <summary>
  /// Writes a dictionary entry value to Xml.
  /// </summary>
  /// <param name="writer">The writer.</param>
  /// <param name="value">Value to write.</param>
  void _WriteEntryValueToXml(EwsServiceXmlWriter writer, String? value) {
    writer.WriteStartElement(XmlNamespace.Types, XmlElementNames.Value);

    // While an entry value can't be null, if the entry is an array, an element of the array can be null.
    if (value != null) {
      writer.WriteValue(value, XmlElementNames.Value);
    }

    writer.WriteEndElement();
  }

  /// <summary>
  /// Loads this dictionary from the specified reader.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <param name="xmlNamespace">The dictionary's XML namespace.</param>
  /// <param name="xmlElementName">Name of the XML element representing the dictionary.</param>
  @override
  Future<void> LoadFromXmlWithNamespace(
    EwsServiceXmlReader reader,
    XmlNamespace xmlNamespace,
    String? xmlElementName,
  ) async {
    await super.LoadFromXmlWithNamespace(reader, xmlNamespace, xmlElementName);

    _isDirty = false;
  }

  /// <summary>
  /// Tries to read element from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <returns>True if element was read.</returns>
  @override
  Future<bool> TryReadElementFromXml(EwsServiceXmlReader reader) async {
    reader.EnsureCurrentNodeIsStartElementWithNamespace(
      Namespace,
      XmlElementNames.DictionaryEntry,
    );

    await _LoadEntry(reader);

    return true;
  }

  /// <summary>
  /// Loads an entry, consisting of a key value pair, into this dictionary from the specified reader.
  /// </summary>
  /// <param name="reader">The reader.</param>
  Future<void> _LoadEntry(EwsServiceXmlReader reader) async {
    Object? key;
    Object? value;

    // Position at DictionaryKey
    await reader.ReadStartElementWithNamespace(
      Namespace,
      XmlElementNames.DictionaryKey,
    );

    key = await _GetDictionaryObject(reader);

    // Position at DictionaryValue
    await reader.ReadStartElementWithNamespace(
      Namespace,
      XmlElementNames.DictionaryValue,
    );

    String? nil = reader.ReadAttributeValueWithNamespace(
      XmlNamespace.XmlSchemaInstance,
      XmlAttributeNames.Nil,
    );
    bool hasValue = (nil == null) || (nil.toLowerCase() != "true");
    if (hasValue) {
      value = await _GetDictionaryObject(reader);
    }

    if (_dictionary.containsKey(key)) {
      // C# Dictionary.Add throws ArgumentException for a duplicate key.
      throw ArgumentError.value(
        key,
        "key",
        "An item with the same key has already been added",
      );
    }
    _dictionary[key!] = value;
  }

  /// <summary>
  /// Extracts a dictionary object (key or entry value) from the specified reader.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <returns>Dictionary object.</returns>
  Future<Object?> _GetDictionaryObject(EwsServiceXmlReader reader) async {
    UserConfigurationDictionaryObjectType type = await _GetObjectType(reader);

    List<String?> values = await _GetObjectValue(reader, type);

    return _ConstructObject(type, values, reader.Service);
  }

  /// <summary>
  /// Extracts a dictionary object (key or entry value) as a String list from the
  /// specified reader.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <param name="type">The object type.</param>
  /// <returns>String list representing a dictionary object.</returns>
  Future<List<String?>> _GetObjectValue(
    EwsServiceXmlReader reader,
    UserConfigurationDictionaryObjectType type,
  ) async {
    List<String?> values = <String?>[];

    await reader.ReadStartElementWithNamespace(
      Namespace,
      XmlElementNames.Value,
    );

    do {
      String? value;

      if (reader.IsEmptyElement) {
        // Only String types can be represented with empty values.
        switch (type) {
          case UserConfigurationDictionaryObjectType.String:
          case UserConfigurationDictionaryObjectType.StringArray:
            value = "";
            break;
          default:
            EwsUtilities.Assert(
              false,
              "UserConfigurationDictionary.GetObjectValue",
              "Empty element passed for type: ${type.name}",
            );
            break;
        }
      } else {
        value = await reader.ReadElementValue<String>();
      }

      values.add(value);

      await reader.Read(); // Position at next element or DictionaryKey/DictionaryValue end element
    } while (reader.IsStartElementWithNamespace(
      Namespace,
      XmlElementNames.Value,
    ));

    return values;
  }

  /// <summary>
  /// Extracts the dictionary object (key or entry value) type from the specified reader.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <returns>Dictionary object type.</returns>
  Future<UserConfigurationDictionaryObjectType> _GetObjectType(
    EwsServiceXmlReader reader,
  ) async {
    await reader.ReadStartElementWithNamespace(Namespace, XmlElementNames.Type);

    String? type = await reader.ReadElementValue<String>();

    return _GetObjectTypeFromString(type!);
  }

  /// <summary>
  /// Constructs a dictionary object (key or entry value) from the specified type and String list.
  /// </summary>
  /// <param name="type">Object type to construct.</param>
  /// <param name="value">Value of the dictionary object as a String list</param>
  /// <param name="service">The service.</param>
  /// <returns>Dictionary object.</returns>
  Object? _ConstructObject(
    UserConfigurationDictionaryObjectType type,
    List<String?> value,
    ExchangeService service,
  ) {
    EwsUtilities.Assert(
      (value.length == 1 ||
          type == UserConfigurationDictionaryObjectType.StringArray),
      "UserConfigurationDictionary.ConstructObject",
      "value is array but type is not StringArray",
    );

    Object? dictionaryObject;

    switch (type) {
      case UserConfigurationDictionaryObjectType.Boolean:
        dictionaryObject = _ParseBool(value[0]!);
        break;

      case UserConfigurationDictionaryObjectType.Byte:
        dictionaryObject = UserConfigurationDictionaryInteger.Byte(
          int.parse(value[0]!),
        );
        break;

      case UserConfigurationDictionaryObjectType.ByteArray:
        dictionaryObject = EwsUtilities.DecodeBase64(value[0]!);
        break;

      case UserConfigurationDictionaryObjectType.DateTime:
        DateTime? dateTime =
            service.ConvertUniversalDateTimeStringToLocalDateTime(value[0]);

        if (dateTime != null) {
          dictionaryObject = dateTime;
        } else {
          EwsUtilities.Assert(
            false,
            "UserConfigurationDictionary.ConstructObject",
            "DateTime is null",
          );
        }

        break;

      case UserConfigurationDictionaryObjectType.Integer32:
        dictionaryObject = UserConfigurationDictionaryInteger.Integer32(
          int.parse(value[0]!),
        ).IntValue;
        break;

      case UserConfigurationDictionaryObjectType.Integer64:
        dictionaryObject = UserConfigurationDictionaryInteger.Integer64(
          int.parse(value[0]!),
        );
        break;

      case UserConfigurationDictionaryObjectType.String:
        dictionaryObject = value[0];
        break;

      case UserConfigurationDictionaryObjectType.StringArray:
        dictionaryObject = List<String>.of(value.map((v) => v ?? ""));
        break;

      case UserConfigurationDictionaryObjectType.UnsignedInteger32:
        dictionaryObject = UserConfigurationDictionaryInteger.UnsignedInteger32(
          int.parse(value[0]!),
        );
        break;

      case UserConfigurationDictionaryObjectType.UnsignedInteger64:
        dictionaryObject = UserConfigurationDictionaryInteger.UnsignedInteger64(
          BigInt.parse(value[0]!),
        );
        break;
    }

    return dictionaryObject;
  }

  /// <summary>
  /// Parses a boolean like C# bool.Parse (case-insensitive "True"/"False").
  /// </summary>
  static bool _ParseBool(String value) {
    switch (value.trim().toLowerCase()) {
      case "true":
        return true;
      case "false":
        return false;
      default:
        throw FormatException(
          "String was not recognized as a valid Boolean.",
          value,
        );
    }
  }

  /// <summary>
  ///  Validates the specified key and value.
  /// </summary>
  /// <param name="key">The dictionary entry key.</param>
  /// <param name="value">The dictionary entry value.</param>
  void _ValidateEntry(Object? key, Object? value) {
    _ValidateObject(key);
    _ValidateObject(value);
  }

  /// <summary>
  /// Validates the dictionary object (key or entry value).
  /// </summary>
  /// <param name="dictionaryObject">Object to validate.</param>
  void _ValidateObject(Object? dictionaryObject) {
    // Keys may not be null but we rely on the dictionary to throw if the key is null.
    if (dictionaryObject != null) {
      if (dictionaryObject is List) {
        _ValidateArrayObject(dictionaryObject);
      } else {
        _ValidateObjectType(dictionaryObject);
      }
    }
  }

  /// <summary>
  /// Validate the array object.
  /// </summary>
  /// <param name="dictionaryObjectAsArray">Object to validate</param>
  void _ValidateArrayObject(List dictionaryObjectAsArray) {
    // This logic is based on Microsoft.Exchange.Data.Storage.ConfigurationDictionary.CheckElementSupportedType().
    if (dictionaryObjectAsArray is Uint8List) {
      if (dictionaryObjectAsArray.isEmpty) {
        throw ServiceLocalException(
          "The array must contain at least one element.",
        );
      }
    } else if (dictionaryObjectAsArray is List<String?>) {
      if (dictionaryObjectAsArray.isNotEmpty) {
        for (Object? arrayElement in dictionaryObjectAsArray) {
          if (arrayElement == null) {
            throw ServiceLocalException(
              "The array contains at least one null element.",
            );
          }
        }
      } else {
        throw ServiceLocalException(
          "The array must contain at least one element.",
        );
      }
    } else {
      throw ServiceLocalException(
        _ObjectTypeNotSupportedMessage(dictionaryObjectAsArray.runtimeType),
      );
    }
  }

  /// <summary>
  /// Validates the dictionary object type.
  /// </summary>
  /// <param name="type">Type to validate.</param>
  void _ValidateObjectType(Object dictionaryObject) {
    // This logic is based on Microsoft.Exchange.Data.Storage.ConfigurationDictionary.CheckElementSupportedType().
    bool isValidType =
        dictionaryObject is bool ||
        dictionaryObject is DateTime ||
        dictionaryObject is int ||
        dictionaryObject is String ||
        dictionaryObject is UserConfigurationDictionaryInteger;

    if (!isValidType) {
      throw ServiceLocalException(
        _ObjectTypeNotSupportedMessage(dictionaryObject.runtimeType),
      );
    }
  }

  static String _ObjectTypeNotSupportedMessage(Type type) =>
      "Objects of type $type can't be added to the dictionary. The following types are supported: string array, byte array, boolean, byte, DateTime, integer, long, string, unsigned integer, and unsigned long.";
}
