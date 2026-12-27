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

import 'dart:convert';
import 'dart:typed_data';

import 'package:ews/Core/EwsUtilities.dart';
import 'package:ews/Core/LazyMember.dart';
import 'package:ews/Enumerations/MapiPropertyType.dart';
import 'package:ews/misc/MapiTypeConverterMapEntry.dart' as misc;
import 'package:ews/misc/Uuid.dart';

/// <summary>
/// Utility class to convert between MAPI Property type values and strings.
/// </summary>
class MapiTypeConverter {
  /// <summary>
  /// Map from MAPI property type to converter entry.
  /// </summary>
  /* private */
  static LazyMember<Map<MapiPropertyType, misc.MapiTypeConverterMapEntry>>
  MapiTypeConverterMap = LazyMember(() {
    final map = <MapiPropertyType, misc.MapiTypeConverterMapEntry>{};

    misc.MapiTypeConverterMapEntry entry(
      Type type, {
      bool isArray = false,
      misc.Func<String?, Object?>? parse,
      misc.Func<Object, String>? convertToString,
    }) {
      final result = misc.MapiTypeConverterMapEntry(type);
      result.IsArray = isArray;
      if (parse != null) {
        result.Parse = parse;
      }
      if (convertToString != null) {
        result.ConvertToString = convertToString;
      }
      return result;
    }

    map[MapiPropertyType.ApplicationTime] = entry(double);

    map[MapiPropertyType.ApplicationTimeArray] = entry(double, isArray: true);

    map[MapiPropertyType.Binary] = entry(
      Uint8List,
      parse: _ParseBase64,
      convertToString: _ToBase64,
    );

    map[MapiPropertyType.BinaryArray] = entry(
      Uint8List,
      parse: _ParseBase64,
      convertToString: _ToBase64,
      isArray: true,
    );

    map[MapiPropertyType.Boolean] = entry(bool, convertToString: _BoolToString);

    map[MapiPropertyType.CLSID] = entry(
      Uuid,
      parse: _ParseGuid,
      convertToString: _GuidToString,
    );

    map[MapiPropertyType.CLSIDArray] = entry(
      Uuid,
      parse: _ParseGuid,
      convertToString: _GuidToString,
      isArray: true,
    );

    map[MapiPropertyType.Currency] = entry(int);

    map[MapiPropertyType.CurrencyArray] = entry(int, isArray: true);

    map[MapiPropertyType.Double] = entry(double);

    map[MapiPropertyType.DoubleArray] = entry(double, isArray: true);

    map[MapiPropertyType.Error] = entry(int);

    map[MapiPropertyType.Float] = entry(double);

    map[MapiPropertyType.FloatArray] = entry(double, isArray: true);

    map[MapiPropertyType.Integer] = entry(
      int,
      parse: MapiTypeConverter.ParseMapiIntegerValue,
    );

    map[MapiPropertyType.IntegerArray] = entry(int, isArray: true);

    map[MapiPropertyType.Long] = entry(int);

    map[MapiPropertyType.LongArray] = entry(int, isArray: true);

    map[MapiPropertyType.Object] = entry(String, parse: _Identity);

    map[MapiPropertyType.ObjectArray] = entry(
      String,
      parse: _Identity,
      isArray: true,
    );

    map[MapiPropertyType.Short] = entry(int);

    map[MapiPropertyType.ShortArray] = entry(int, isArray: true);

    map[MapiPropertyType.String] = entry(String, parse: _Identity);

    map[MapiPropertyType.StringArray] = entry(
      String,
      parse: _Identity,
      isArray: true,
    );

    // Can't use DataTime.ToString()
    map[MapiPropertyType.SystemTime] = entry(
      DateTime,
      parse: _ParseUtcDateTime,
      convertToString: _DateTimeToXSDateTime,
    );

    map[MapiPropertyType.SystemTimeArray] = entry(
      DateTime,
      parse: _ParseUtcDateTime,
      convertToString: _DateTimeToXSDateTime,
      isArray: true,
    );

    return map;
  });

  static Uint8List? _ParseBase64(String? s) =>
      (s == null || s.isEmpty) ? null : EwsUtilities.DecodeBase64(s);

  static String _ToBase64(Object o) => base64.encode(o as List<int>);

  static String _BoolToString(Object o) => (o as bool).toString();

  static Uuid _ParseGuid(String? s) =>
      misc.MapiTypeConverterMapEntry.ParseGuid(s ?? "");

  static String _GuidToString(Object o) => (o as Uuid).value ?? "";

  static String? _Identity(String? s) => s;

  static final RegExp _timeZoneSuffix = RegExp(r"(Z|[+-]\d{2}:?\d{2})$");

  /// <summary>
  /// DateTime.Parse(s, CultureInfo.InvariantCulture,
  /// DateTimeStyles.AdjustToUniversal | DateTimeStyles.AssumeUniversal):
  /// a value without an offset is taken as UTC, and the result is UTC.
  /// </summary>
  static DateTime _ParseUtcDateTime(String? s) {
    if (s == null) {
      throw const FormatException("null is not a valid DateTime");
    }
    final value = s.trim();
    if (_timeZoneSuffix.hasMatch(value) || !value.contains("T")) {
      final parsed = DateTime.parse(value);
      return value.contains("T") ? parsed.toUtc() : _AsUtc(parsed);
    }
    return DateTime.parse("${value}Z");
  }

  static DateTime _AsUtc(DateTime value) => value.isUtc
      ? value
      : DateTime.utc(
          value.year,
          value.month,
          value.day,
          value.hour,
          value.minute,
          value.second,
          value.millisecond,
          value.microsecond,
        );

  /// <summary>
  /// Formats a DateTime as an xs:dateTime in UTC ("yyyy-MM-ddTHH:mm:ssZ"),
  /// like EwsUtilities.DateTimeToXSDateTime does for UTC values. A local
  /// DateTime is converted to UTC first (the same instant).
  /// </summary>
  static String _DateTimeToXSDateTime(Object value) {
    final utc = (value as DateTime).toUtc();
    String two(int n) => n.toString().padLeft(2, "0");
    return "${utc.year.toString().padLeft(4, "0")}-${two(utc.month)}-"
        "${two(utc.day)}T${two(utc.hour)}:${two(utc.minute)}:"
        "${two(utc.second)}Z";
  }

  /// <summary>
  /// Converts the String list to array.
  /// </summary>
  /// <param name="mapiPropType">Type of the MAPI property.</param>
  /// <param name="strings">Strings.</param>
  /// <returns>Array of objects.</returns>
  static List ConvertToValue(
    MapiPropertyType? mapiPropType,
    Iterable<String?> strings,
  ) {
    EwsUtilities.ValidateParam(strings, "strings");

    misc.MapiTypeConverterMapEntry typeConverter =
        MapiTypeConverterMap.Member![mapiPropType!]!;

    final values = <Object?>[
      for (String? stringValue in strings)
        typeConverter.ConvertToValueOrDefault(stringValue),
    ];

    return typeConverter.CreateArray(values);
  }

  /// <summary>
  /// Converts a String to value consistent with MAPI type.
  /// </summary>
  /// <param name="mapiPropType">Type of the MAPI property.</param>
  /// <param name="stringValue">String to convert to a value.</param>
  /// <returns></returns>
  static Object? ConvertToValueWithStringValue(
    MapiPropertyType? mapiPropType,
    String? stringValue,
  ) {
    if (!MapiTypeConverterMap.Member!.containsKey(mapiPropType)) {
      throw UnsupportedError(
        "MAPI property type $mapiPropType is not supported",
      );
    }
    return MapiTypeConverterMap.Member![mapiPropType!]!.ConvertToValue(
      stringValue,
    );
  }

  /// <summary>
  /// Converts a value to a string.
  /// </summary>
  /// <param name="mapiPropType">Type of the MAPI property.</param>
  /// <param name="value">Value to convert to string.</param>
  /// <returns>String value.</returns>
  static String ConvertToString(MapiPropertyType? mapiPropType, Object? value) {
    return (value == null)
        ? ""
        : MapiTypeConverterMap.Member![mapiPropType!]!.ConvertToString(value);
  }

  /// <summary>
  /// Change value to a value of compatible type.
  /// </summary>
  /// <param name="mapiType">Type of the mapi property.</param>
  /// <param name="value">The value.</param>
  /// <returns>Compatible value.</returns>
  static Object? ChangeType(MapiPropertyType? mapiType, Object? value) {
    EwsUtilities.ValidateParam(value, "value");

    return MapiTypeConverterMap.Member![mapiType!]!.ChangeType(value);
  }

  /// <summary>
  /// Converts a MAPI Integer value.
  /// </summary>
  /// <remarks>
  /// Usually the value is an integer but there are cases where the value has been "schematized" to an
  /// Enumeration value (e.g. NoData) which we have no choice but to fallback and represent as a string.
  /// </remarks>
  /// <param name="s">The String value.</param>
  /// <returns>Integer value or the original String if the value could not be parsed as such.</returns>
  static Object? ParseMapiIntegerValue(String? s) {
    final intValue = s == null ? null : int.tryParse(s.trim());
    if (intValue != null && intValue >= -2147483648 && intValue <= 2147483647) {
      return intValue;
    } else {
      return s;
    }
  }

  /// <summary>
  /// Determines whether MapiPropertyType is an array type.
  /// </summary>
  /// <param name="mapiType">Type of the mapi.</param>
  /// <returns>True if this is an array type.</returns>
  static bool IsArrayType(MapiPropertyType? mapiType) {
    return MapiTypeConverterMap.Member![mapiType!]!.IsArray;
  }
}
