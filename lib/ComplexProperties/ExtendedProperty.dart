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
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/PropertyDefinitions/ExtendedPropertyDefinition.dart';
import 'package:ews/misc/MapiTypeConverter.dart';

import 'StringList.dart';

/// <summary>
/// Represents an extended property.
/// </summary>
class ExtendedProperty extends ComplexProperty {
  ExtendedPropertyDefinition? _propertyDefinition;

  Object? _value;

  /// <summary>
  /// Initializes a new instance of the <see cref="ExtendedProperty"/> class.
  /// </summary>
  ExtendedProperty();

  /// <summary>
  /// Initializes a new instance of the <see cref="ExtendedProperty"/> class.
  /// </summary>
  /// <param name="propertyDefinition">The definition of the extended property.</param>
  ExtendedProperty.withDefinition(this._propertyDefinition) {
    EwsUtilities.ValidateParam(_propertyDefinition, "propertyDefinition");
  }

  /// <summary>
  /// Tries to read element from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <returns>True if element was read.</returns>
  @override
  Future<bool> TryReadElementFromXml(EwsServiceXmlReader reader) async {
    switch (reader.LocalName) {
      case XmlElementNames.ExtendedFieldURI:
        _propertyDefinition = ExtendedPropertyDefinition();
        await _propertyDefinition!.LoadFromXml(reader);
        return true;
      case XmlElementNames.Value:
        EwsUtilities.Assert(
          PropertyDefinition != null,
          "ExtendedProperty.TryReadElementFromXml",
          "PropertyDefintion is missing",
        );

        String? stringValue = await reader.ReadElementValue<String>();
        _value = MapiTypeConverter.ConvertToValueWithStringValue(
          PropertyDefinition!.MapiType,
          stringValue,
        );
        return true;
      case XmlElementNames.Values:
        EwsUtilities.Assert(
          PropertyDefinition != null,
          "ExtendedProperty.TryReadElementFromXml",
          "PropertyDefintion is missing",
        );

        StringList stringList = StringList.fromElementName(
          XmlElementNames.Value,
        );
        await stringList.LoadFromXml(reader, reader.LocalName);
        _value = MapiTypeConverter.ConvertToValue(
          PropertyDefinition!.MapiType,
          stringList,
        );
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
    PropertyDefinition!.WriteToXml(writer);

    if (MapiTypeConverter.IsArrayType(PropertyDefinition!.MapiType)) {
      List array = Value as List;
      writer.WriteStartElement(XmlNamespace.Types, XmlElementNames.Values);
      for (final value in array) {
        writer.WriteElementValueWithNamespace(
          XmlNamespace.Types,
          XmlElementNames.Value,
          MapiTypeConverter.ConvertToString(
            PropertyDefinition!.MapiType,
            value,
          ),
        );
      }
      writer.WriteEndElement();
    } else {
      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.Value,
        MapiTypeConverter.ConvertToString(PropertyDefinition!.MapiType, Value),
      );
    }
  }

  /// <summary>
  /// Gets the definition of the extended property.
  /// </summary>
  ExtendedPropertyDefinition? get PropertyDefinition => _propertyDefinition;

  /// <summary>
  /// Gets or sets the value of the extended property.
  /// </summary>
  Object? get Value => _value;

  set Value(Object? value) {
    EwsUtilities.ValidateParam(value, "value");
    final mapiValue = MapiTypeConverter.ChangeType(
      PropertyDefinition!.MapiType,
      value,
    );
    if (CanSetFieldValue(_value, mapiValue)) {
      _value = mapiValue;
      Changed();
    }
  }

  // Compare each value in its wire format. A comma in a string must not
  // become an array separator, and a single Binary value is itself a list.
  String _format(Object? value) =>
      MapiTypeConverter.ConvertToString(PropertyDefinition?.MapiType, value);

  bool get _hasArrayValue =>
      Value != null &&
      MapiTypeConverter.IsArrayType(PropertyDefinition!.MapiType);

  @override
  bool operator ==(Object other) {
    if (other is! ExtendedProperty ||
        other.PropertyDefinition != PropertyDefinition) {
      return false;
    }
    if (identical(Value, other.Value)) return true;
    if (Value == null || other.Value == null) return false;
    if (!_hasArrayValue) return _format(Value) == _format(other.Value);

    final left = Value as List;
    final right = other.Value as List;
    if (left.length != right.length) return false;
    for (var i = 0; i < left.length; i++) {
      if (_format(left[i]) != _format(right[i])) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    PropertyDefinition,
    _hasArrayValue
        ? Object.hashAll((Value as List).map(_format))
        : _format(Value),
  );
}
