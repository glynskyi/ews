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

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:ews/Core/EwsUtilities.dart';
import 'package:ews/Core/ExchangeServiceBase.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/Exceptions/ArgumentException.dart';
import 'package:ews/Exceptions/ServiceXmlSerializationException.dart';
import 'package:ews/Interfaces/ISearchStringProvider.dart';
import 'package:ews/Xml/XmlNode.dart';
import 'package:ews/Xml/XmlWriter.dart';
import 'package:ews/misc/IDisposable.dart';
import 'package:ews/misc/OutParam.dart';
import 'package:ews/misc/StringUtils.dart';
import 'package:ews/misc/TimeSpan.dart';
import 'package:ews/misc/Uuid.dart';

/// <summary>
/// XML writer
/// </summary>
class EwsServiceXmlWriter implements IDisposable {
  /// <summary>
  /// Buffer size for writing Base64 encoded content.
  /// </summary>
  static const int _BufferSize = 4096;

  /// <summary>
  /// UTF-8 encoding that does not create leading Byte order marks
  /// </summary>
  static final Encoding? _utf8Encoding = Encoding.getByName("utf8");

  bool _isDisposed = false;
  final ExchangeServiceBase _service;
  XmlWriter? _xmlWriter;
  bool _isTimeZoneHeaderEmitted = false;
  bool _requireWSSecurityUtilityNamespace = false;

  /// <summary>
  /// Initializes a new instance of the <see cref="EwsServiceXmlWriter"/> class.
  /// </summary>
  /// <param name="service">The service.</param>
  /// <param name="stream">The stream.</param>
  EwsServiceXmlWriter(this._service, StreamConsumer<List<int>>? stream) {
    //            XmlWriterSettings settings = new XmlWriterSettings();
    //            settings.Indent = true;
    //
    //            settings.Encoding = EwsServiceXmlWriter.utf8Encoding;
    //
    //            this.xmlWriter = XmlWriter.Create(stream, settings);
    // todo("implement constructor with arguments")
    _xmlWriter = XmlWriter(stream);
  }

  /// <summary>
  /// Try to convert object to a string.
  /// </summary>
  /// <param name="value">The value.</param>
  /// <param name="strValue">The String representation of value.</param>
  /// <returns>True if object was converted, false otherwise.</returns>
  /// <remarks>A null object will be "successfully" converted to a null string.</remarks>
  bool TryConvertObjectToString(Object? value, OutParam<String> strValueOut) {
    strValueOut.param = null;
    bool converted = true;

    if (value != null) {
      // Enums go through the EWS name maps first; other enums use their name,
      // like C# EwsUtilities.SerializeEnum falls back to Enum.ToString().
      if (EwsUtilities.TrySerializeEnum(value, strValueOut)) {
      } else if (value is Enum) {
        strValueOut.param = value.name;
      } else if (value is bool) {
        strValueOut.param = EwsUtilities.BoolToXSBool(value);
      } else if (value is DateTime) {
        strValueOut.param = Service.ConvertDateTimeToUniversalDateTimeString(
          value,
        );
      } else if (value is String) {
        strValueOut.param = value;
      } else if (value is int || value is BigInt) {
        strValueOut.param = value.toString();
      } else if (value is double) {
        // C# formats integral doubles without a fractional part ("1", not "1.0").
        strValueOut.param = value.isFinite && value == value.truncateToDouble()
            ? value.toStringAsFixed(0)
            : value.toString();
      } else if (value is TimeSpan) {
        // IFormattable in C#.
        strValueOut.param = value.toString();
      } else if (value is Uuid) {
        // Guid is IFormattable in C#; its default format is the plain id.
        strValueOut.param = value.value;
      } else if (value is ISearchStringProvider) {
        // If the value type doesn't implement IConvertible or IFormattable but implements
        // ISearchStringProvider convert to a string.
        strValueOut.param = value.GetSearchString();
      } else if (value is List<int>) {
        // Special case for byte arrays. Convert to Base64-encoded string.
        strValueOut.param = base64.encode(value);
      } else {
        converted = false;
      }
    }

    return converted;
  }

  /// <summary>
  /// Performs application-defined tasks associated with freeing, releasing, or resetting unmanaged resources.
  /// </summary>
  @override
  Future<void> Dispose() async {
    if (!_isDisposed) {
      await _xmlWriter!.Close();

      _isDisposed = true;
    }
  }

  /// <summary>
  /// Flushes this instance.
  /// </summary>
  Future<void> Flush() {
    return _xmlWriter!.Flush();
  }

  /// <summary>
  /// Writes the start element.
  /// </summary>
  /// <param name="xmlNamespace">The XML namespace.</param>
  /// <param name="localName">The local name of the element.</param>
  void WriteStartElement(XmlNamespace xmlNamespace, String? localName) {
    _xmlWriter!.WriteStartElement(
      prefix: EwsUtilities.GetNamespacePrefix(xmlNamespace),
      localName: localName,
      ns: EwsUtilities.GetNamespaceUri(xmlNamespace),
    );
  }

  /// <summary>
  /// Writes the end element.
  /// </summary>
  void WriteEndElement() {
    _xmlWriter!.WriteEndElement();
  }

  /// <summary>
  /// Writes the attribute value.  Does not emit empty String values.
  /// </summary>
  /// <param name="localName">The local name of the attribute.</param>
  //        /// <param name="value">The value.</param>
  // void WriteAttributeValue(String localName, Object value)
  //        {
  //            this.WriteAttributeStringValue(localName, false /* alwaysWriteEmptyString */, value);
  //        }

  /// <summary>
  /// Writes the attribute value.  Optionally emits empty String values.
  /// </summary>
  /// <param name="localName">The local name of the attribute.</param>
  /// <param name="alwaysWriteEmptyString">Always emit the empty String as the value.</param>
  /// <param name="value">The value.</param>
  void WriteAttributeValue(
    String localName,
    Object? value, [
    bool alwaysWriteEmptyString = false,
  ]) {
    OutParam<String> stringValue = OutParam();
    if (TryConvertObjectToString(value, stringValue)) {
      if ((stringValue.param != null) &&
          (alwaysWriteEmptyString || (stringValue.param!.isNotEmpty))) {
        WriteAttributeString(localName, stringValue.param);
      }
    } else {
      throw ServiceXmlSerializationException(
        "AttributeValueCannotBeSerialized(${value.runtimeType}, $localName)",
      );
    }
  }

  /// <summary>
  /// Writes the attribute value.
  /// </summary>
  /// <param name="namespacePrefix">The namespace prefix.</param>
  /// <param name="localName">The local name of the attribute.</param>
  /// <param name="value">The value.</param>
  void WriteAttributeValueWithPrefix(
    String namespacePrefix,
    String localName,
    Object value,
  ) {
    OutParam<String> stringValue = OutParam();
    if (TryConvertObjectToString(value, stringValue)) {
      if (!StringUtils.IsNullOrEmpty(stringValue.param)) {
        WriteAttributeStringWithPrefix(
          namespacePrefix,
          localName,
          stringValue.param,
        );
      }
    } else {
      throw ServiceXmlSerializationException(
        "AttributeValueCannotBeSerialized(${value.runtimeType}, $localName)",
      );
    }
  }

  /// <summary>
  /// Writes the attribute value.
  /// </summary>
  /// <param name="localName">The local name of the attribute.</param>
  /// <param name="stringValue">The String value.</param>
  /// <exception cref="ServiceXmlSerializationException">Thrown if String value isn't valid for XML.</exception>
  void WriteAttributeString(String localName, String? stringValue) {
    try {
      _xmlWriter!.WriteAttributeStringJust(localName, stringValue);
    } on ArgumentException catch (ex, stacktrace) {
      // XmlTextWriter will throw ArgumentException if String includes invalid characters.
      throw ServiceXmlSerializationException(
        "InvalidAttributeValue($stringValue, $localName)",
        ex,
        stacktrace,
      );
    }
  }

  /// <summary>
  /// Writes the attribute value.
  /// </summary>
  /// <param name="namespacePrefix">The namespace prefix.</param>
  /// <param name="localName">The local name of the attribute.</param>
  /// <param name="stringValue">The String value.</param>
  /// <exception cref="ServiceXmlSerializationException">Thrown if String value isn't valid for XML.</exception>
  void WriteAttributeStringWithPrefix(
    String namespacePrefix,
    String localName,
    String? stringValue,
  ) {
    try {
      _xmlWriter!.WriteAttributeString(
        prefix: namespacePrefix,
        localName: localName,
        ns: null,
        value: stringValue,
      );
    } on ArgumentException catch (ex, stacktrace) {
      // XmlTextWriter will throw ArgumentException if String includes invalid characters.
      throw ServiceXmlSerializationException(
        "InvalidAttributeValue($stringValue, $localName)",
        ex,
        stacktrace,
      );
    }
  }

  /// <summary>
  /// Writes String value.
  /// </summary>
  /// <param name="value">The value.</param>
  /// <param name="name">Element name (used for error handling)</param>
  /// <exception cref="ServiceXmlSerializationException">Thrown if String value isn't valid for XML.</exception>
  void WriteValue(String? value, String? name) {
    try {
      _xmlWriter!.WriteValue(value);
    } on ArgumentException catch (ex, stacktrace) {
      // XmlTextWriter will throw ArgumentException if String includes invalid characters.
      throw ServiceXmlSerializationException(
        "InvalidElementStringValue($value, $name)",
        ex,
        stacktrace,
      );
    }
  }

  /// <summary>
  /// Writes the element value.
  /// </summary>
  /// <param name="xmlNamespace">The XML namespace.</param>
  /// <param name="localName">The local name of the element.</param>
  /// <param name="displayName">The name that should appear in the exception message when the value can not be serialized.</param>
  /// <param name="value">The value.</param>
  void WriteElementValue(
    XmlNamespace xmlNamespace,
    String? localName,
    String? displayName,
    Object? value,
  ) {
    String? stringValue;
    OutParam<String> strOut = OutParam<String>();
    if (TryConvertObjectToString(value, strOut)) {
      stringValue = strOut.param;
      //  PS # 205106: The code here used to check IsNullOrEmpty on stringValue instead of just null.
      //  Unfortunately, that meant that if someone really needed to update a String property to be the

      //  an error on the server because an update is required to have a single sub-element that is the
      //  value to update.  So we need to allow an empty String to create an empty element (like <Value />).
      //  Note that changing this check to just check for null is fine, because the other types that get
      //  converted by TryConvertObjectToString() won't return an empty String if the conversion is
      //  successful (for instance, converting an integer to a String won't return an empty String - it'll
      //  always return the stringized integer).
      if (stringValue != null) {
        WriteStartElement(xmlNamespace, localName);
        WriteValue(stringValue, displayName);
        WriteEndElement();
      }
    } else {
      throw ServiceXmlSerializationException(
        "ElementValueCannotBeSerialized(${value.runtimeType}, $localName)",
      );
    }
  }

  /// <summary>
  /// Writes the Xml Node
  /// </summary>
  /// <param name="xmlNode">The XML node.</param>
  void WriteNode(XmlNode xmlNode) {
    xmlNode.WriteTo(_xmlWriter);
  }

  /// <summary>
  /// Writes the element value.
  /// </summary>
  /// <param name="xmlNamespace">The XML namespace.</param>
  /// <param name="localName">The local name of the element.</param>
  /// <param name="value">The value.</param>
  void WriteElementValueWithNamespace(
    XmlNamespace xmlNamespace,
    String localName,
    Object? value,
  ) {
    WriteElementValue(xmlNamespace, localName, localName, value);
  }

  /// <summary>
  /// Writes the base64-encoded element value.
  /// </summary>
  /// <param name="buffer">The buffer.</param>
  void WriteBase64ElementValue(Uint8List buffer) {
    _xmlWriter!.WriteValue(base64.encode(buffer));
  }

  /// <summary>
  /// Writes the base64-encoded element value.
  /// </summary>
  /// <param name="stream">The stream.</param>
  // void WriteBase64ElementValue(Stream stream)
  //        {
  //            Uint8List buffer = new byte[BufferSize];
  //            int bytesRead;
  //
  //
  //            {
  //                do
  //                {
  //                    bytesRead = reader.Read(buffer, 0, BufferSize);
  //
  //                    if (bytesRead > 0)
  //                    {
  //                        this.xmlWriter.WriteBase64(buffer, 0, bytesRead);
  //                    }
  //                }
  //                while (bytesRead > 0);
  //            }
  //        }

  /// <summary>
  /// Gets the XML writer.
  /// </summary>
  /// <value>The writer.</value>
  XmlWriter? get InternalWriter => _xmlWriter;

  /// <summary>
  /// Gets the service.
  /// </summary>
  /// <value>The service.</value>
  ExchangeServiceBase get Service => _service;

  /// <summary>
  /// Gets or sets a value indicating whether the time zone SOAP header was emitted through this writer.
  /// </summary>
  /// <value>
  ///     <c>true</c> if the time zone SOAP header was emitted; otherwise, <c>false</c>.
  /// </value>
  bool get IsTimeZoneHeaderEmitted => _isTimeZoneHeaderEmitted;

  set IsTimeZoneHeaderEmitted(bool value) {
    _isTimeZoneHeaderEmitted = value;
  }

  /// <summary>
  /// Gets or sets a value indicating whether the SOAP message need WSSecurity Utility namespace.
  /// </summary>
  bool get RequireWSSecurityUtilityNamespace =>
      _requireWSSecurityUtilityNamespace;

  set RequireWSSecurityUtilityNamespace(bool value) {
    _requireWSSecurityUtilityNamespace = value;
  }
}
