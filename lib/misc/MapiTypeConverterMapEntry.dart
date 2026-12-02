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

import 'dart:core';
import 'dart:core' as core;
import 'dart:typed_data';

import 'package:ews/Core/EwsUtilities.dart';
import 'package:ews/Core/LazyMember.dart';
import 'package:ews/Exceptions/ArgumentException.dart';
import 'package:ews/Exceptions/ArgumentNullException.dart';
import 'package:ews/Exceptions/ServiceXmlDeserializationException.dart';
import 'package:ews/misc/Uuid.dart';

typedef Func<T, R> = R Function(T arg);

/// <summary>
/// Represents an entry in the MapiTypeConverter map.
/// </summary>
/// <remarks>
/// Dart has a single int and a single double type, so the CLR types map as
/// follows: Int16/Int32/Int64 -> int, float/double -> double, byte[] ->
/// Uint8List, Guid -> Uuid.
/// </remarks>
class MapiTypeConverterMapEntry {
  /// <summary>
  /// Map CLR types used for MAPI properties to matching default values.
  /// </summary>
  /* private */
  static LazyMember<Map<core.Type, Object?>> defaultValueMap =
      LazyMember<Map<core.Type, Object?>>(() {
        Map<core.Type, Object?> map = <core.Type, Object?>{};

        map[bool] = false;
        map[Uint8List] = null;
        map[int] = 0;
        map[double] = 0.0;
        // DateTime.MinValue
        map[DateTime] = DateTime.utc(1);
        // Guid.Empty
        map[Uuid] = Uuid("00000000-0000-0000-0000-000000000000");
        map[String] = null;

        return map;
      });

  /// <summary>
  /// Initializes a new instance of the <see cref="MapiTypeConverterMapEntry"/> class.
  /// </summary>
  /// <param name="type">The type.</param>
  /// <remarks>
  /// By default, converting a type to String is done by calling value.ToString. Instances
  /// can override this behavior.
  /// By default, converting a String to the appropriate value type is done by calling Convert.ChangeType
  /// Instances may override this behavior.
  /// </remarks>
  MapiTypeConverterMapEntry(core.Type type) {
    EwsUtilities.Assert(
      defaultValueMap.Member!.containsKey(type),
      "MapiTypeConverterMapEntry ctor",
      "No default value entry for type ${type.toString()}",
    );

    Type = type;
    ConvertToString = (o) => _ConvertValueToString(o);
    Parse = (s) => _ChangeStringType(s, type);
  }

  /// <summary>
  /// Change value to a value of compatible type.
  /// </summary>
  /// <param name="value">The value.</param>
  /// <returns>New value.</returns>
  /// <remarks>
  /// The type of a simple value should match exactly or be convertible to the appropriate type. An
  /// array value has to be a single dimension (rank), contain at least one value and contain
  /// elements that exactly match the expected type. (We could relax this last requirement so that,
  /// for example, you could pass an array of Int32 that could be converted to an array of Double
  /// but that seems like overkill).
  /// </remarks>
  Object? ChangeType(Object? value) {
    if (IsArray) {
      ValidateValueAsArray(value);
      return value;
    } else if (IsOfType(value)) {
      return value;
    } else {
      try {
        return _ChangeObjectType(value, Type!);
      } on FormatException catch (ex, stackTrace) {
        throw ArgumentException(
          "The value '$value' of type ${value.runtimeType} can't be converted to a value of type $Type.",
          ex,
          stackTrace,
        );
      }
    }
  }

  /// <summary>
  /// Converts a String to value consistent with type.
  /// </summary>
  /// <param name="stringValue">String to convert to a value.</param>
  /// <returns>Value.</returns>
  Object? ConvertToValue(String? stringValue) {
    try {
      return Parse(stringValue);
    } on FormatException {
      throw ServiceXmlDeserializationException(
        "The value '$stringValue' couldn't be converted to type $Type.",
      );
    } on ArgumentException {
      throw ServiceXmlDeserializationException(
        "The value '$stringValue' couldn't be converted to type $Type.",
      );
    }
  }

  /// <summary>
  /// Converts a String to value consistent with type (or uses the default value if the String is null or empty).
  /// </summary>
  /// <param name="stringValue">String to convert to a value.</param>
  /// <returns>Value.</returns>
  /// <remarks>For array types, this method is called for each array element.</remarks>
  Object? ConvertToValueOrDefault(String? stringValue) {
    return (stringValue == null || stringValue.isEmpty)
        ? DefaultValue
        : ConvertToValue(stringValue);
  }

  /// <summary>
  /// Validates array value.
  /// </summary>
  /// <param name="value">The value.</param>
  void ValidateValueAsArray(Object? value) {
    if (value == null) {
      throw ArgumentNullException("value");
    }

    if (value is! List || value is Uint8List && Type != Uint8List) {
      throw ArgumentException(
        "Type ${value.runtimeType} can't be used as an array of type $Type.",
      );
    } else if (value.isEmpty) {
      throw ArgumentException(
        "The Array value must have at least one element.",
      );
    } else if (!value.every(IsOfType)) {
      throw ArgumentException(
        "Type ${value.runtimeType} can't be used as an array of type $Type.",
      );
    }
  }

  /// <summary>
  /// Determines whether the value is of this entry's (element) type.
  /// </summary>
  bool IsOfType(Object? value) {
    switch (Type) {
      case const (bool):
        return value is bool;
      case const (Uint8List):
        return value is Uint8List;
      case const (int):
        return value is int;
      case const (double):
        return value is double;
      case const (DateTime):
        return value is DateTime;
      case const (Uuid):
        return value is Uuid;
      case const (String):
        return value is String;
      default:
        return value.runtimeType == Type;
    }
  }

  /// <summary>
  /// Creates a list typed with this entry's type (C# Array.CreateInstance).
  /// </summary>
  List<Object?> CreateArray(List<Object?> values) {
    switch (Type) {
      case const (bool):
        return _typedList<bool>(values);
      case const (Uint8List):
        return _typedList<Uint8List>(values);
      case const (int):
        return _typedList<int>(values);
      case const (double):
        return _typedList<double>(values);
      case const (DateTime):
        return _typedList<DateTime>(values);
      case const (Uuid):
        return _typedList<Uuid>(values);
      case const (String):
        return _typedList<String>(values);
      default:
        return List<Object?>.of(values);
    }
  }

  static List<Object?> _typedList<T extends Object>(List<Object?> values) =>
      values.contains(null)
      ? List<T?>.of(values.cast<T?>())
      : List<T>.of(values.cast<T>());

  /// Convert.ChangeType(o, typeof(string), CultureInfo.InvariantCulture).
  static String _ConvertValueToString(Object? value) {
    if (value is bool) {
      return value ? "True" : "False";
    } else if (value is double) {
      return FormatDouble(value);
    } else if (value is Uuid) {
      return value.value ?? "";
    } else {
      return value.toString();
    }
  }

  /// Formats a double like .NET's invariant culture ("1" rather than "1.0").
  static String FormatDouble(double value) {
    if (value.isNaN) {
      return "NaN";
    } else if (value.isInfinite) {
      return value > 0 ? "Infinity" : "-Infinity";
    } else if (value == value.truncateToDouble() && value.abs() < 1e15) {
      return value.toStringAsFixed(0);
    } else {
      return value.toString();
    }
  }

  /// Convert.ChangeType(s, type, CultureInfo.InvariantCulture).
  static Object? _ChangeStringType(String? value, core.Type type) {
    if (value == null) {
      if (type == String || type == Uint8List) {
        return null;
      }
      throw FormatException("null can't be converted to $type");
    }
    return _ChangeObjectType(value, type);
  }

  /// Convert.ChangeType(value, type, CultureInfo.InvariantCulture) for the
  /// MAPI types. Throws FormatException when the value can't be converted.
  static Object? _ChangeObjectType(Object? value, core.Type type) {
    if (value == null) {
      throw FormatException("null can't be converted to $type");
    }
    switch (type) {
      case const (String):
        return _ConvertValueToString(value);
      case const (bool):
        if (value is bool) {
          return value;
        } else if (value is num) {
          return value != 0;
        } else if (value is String) {
          final normalized = value.trim().toLowerCase();
          if (normalized == "true") {
            return true;
          } else if (normalized == "false") {
            return false;
          }
        }
        break;
      case const (int):
        if (value is int) {
          return value;
        } else if (value is double) {
          if (value.isFinite) {
            // Convert.ToInt32(double) rounds to even.
            return _roundHalfToEven(value);
          }
        } else if (value is bool) {
          return value ? 1 : 0;
        } else if (value is String) {
          return int.parse(value.trim());
        }
        break;
      case const (double):
        if (value is num) {
          return value.toDouble();
        } else if (value is bool) {
          return value ? 1.0 : 0.0;
        } else if (value is String) {
          return _parseDouble(value.trim());
        }
        break;
      case const (DateTime):
        if (value is DateTime) {
          return value;
        } else if (value is String) {
          return DateTime.parse(value.trim());
        }
        break;
      case const (Uint8List):
        if (value is Uint8List) {
          return value;
        } else if (value is List<int>) {
          return Uint8List.fromList(value);
        }
        break;
      case const (Uuid):
        if (value is Uuid) {
          return value;
        } else if (value is String) {
          return ParseGuid(value);
        }
        break;
    }
    throw FormatException(
      "The value '$value' of type ${value.runtimeType} can't be converted to $type",
    );
  }

  static int _roundHalfToEven(double value) {
    final floor = value.floorToDouble();
    final diff = value - floor;
    if (diff > 0.5) {
      return floor.toInt() + 1;
    } else if (diff < 0.5) {
      return floor.toInt();
    } else {
      final f = floor.toInt();
      return f.isEven ? f : f + 1;
    }
  }

  static double _parseDouble(String value) {
    switch (value) {
      case "NaN":
        return double.nan;
      case "Infinity":
        return double.infinity;
      case "-Infinity":
        return double.negativeInfinity;
      default:
        return double.parse(value);
    }
  }

  static final RegExp _guidPattern = RegExp(
    r"^[{(]?([0-9a-fA-F]{8})-?([0-9a-fA-F]{4})-?([0-9a-fA-F]{4})-?([0-9a-fA-F]{4})-?([0-9a-fA-F]{12})[})]?$",
  );

  /// <summary>
  /// Parses a GUID string (new Guid(s)) into a Uuid in the "D" format
  /// (lower case, with hyphens), which is what Guid.ToString() produces.
  /// </summary>
  static Uuid ParseGuid(String value) {
    final match = _guidPattern.firstMatch(value.trim());
    if (match == null) {
      throw FormatException("'$value' is not a valid GUID");
    }
    return Uuid(
      [
        match.group(1),
        match.group(2),
        match.group(3),
        match.group(4),
        match.group(5),
      ].join("-").toLowerCase(),
    );
  }

  /// <summary>
  /// Gets or sets the String parser.
  /// </summary>
  /// <remarks>For array types, this method is called for each array element.</remarks>
  late Func<String?, Object?> Parse;

  /// <summary>
  /// Gets or sets the String to object converter.
  /// </summary>
  /// <remarks>For array types, this method is called for each array element.</remarks>
  late Func<Object, String> ConvertToString;

  /// <summary>
  /// Gets or sets the type.
  /// </summary>
  /// <remarks>For array types, this is the type of an element.</remarks>
  core.Type? Type;

  /// <summary>
  /// Gets or sets a value indicating whether this instance is array.
  /// </summary>
  /// <value><c>true</c> if this instance is array; otherwise, <c>false</c>.</value>
  bool IsArray = false;

  /// <summary>
  /// Gets the default value for the type.
  /// </summary>
  Object? get DefaultValue => defaultValueMap.Member![Type!];
}
