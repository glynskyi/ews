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
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/LocationSource.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/Xml/XmlNodeType.dart';

/// <summary>
/// Represents PersonaPostalAddress.
/// </summary>
class PersonaPostalAddress extends ComplexProperty {
  String? _street;
  String? _city;
  String? _state;
  String? _country;
  String? _postalCode;
  String? _postOfficeBox;
  String? _type;
  double? _latitude;
  double? _longitude;
  double? _accuracy;
  double? _altitude;
  double? _altitudeAccuracy;
  String? _formattedAddress;
  String? _uri;
  LocationSource? _source;

  /// <summary>
  /// Initializes a new instance of the <see cref="PersonaPostalAddress"/> class.
  /// </summary>
  PersonaPostalAddress() : super();

  /// <summary>
  /// Initializes a new instance of the <see cref="PersonaPostalAddress"/> class.
  /// </summary>
  /// <param name="street">The Street Address.</param>
  /// <param name="city">The City value.</param>
  /// <param name="state">The State value.</param>
  /// <param name="country">The country value.</param>
  /// <param name="postalCode">The postal code value.</param>
  /// <param name="postOfficeBox">The Post Office Box.</param>
  /// <param name="locationSource">The location Source.</param>
  /// <param name="locationUri">The location Uri.</param>
  /// <param name="formattedAddress">The location street Address in formatted address.</param>
  /// <param name="latitude">The location latitude.</param>
  /// <param name="longitude">The location longitude.</param>
  /// <param name="accuracy">The location accuracy.</param>
  /// <param name="altitude">The location altitude.</param>
  /// <param name="altitudeAccuracy">The location altitude Accuracy.</param>
  PersonaPostalAddress.withDetails(
    String street,
    String city,
    String state,
    String country,
    String postalCode,
    String postOfficeBox,
    LocationSource locationSource,
    String locationUri,
    String formattedAddress,
    double latitude,
    double longitude,
    double accuracy,
    double altitude,
    double altitudeAccuracy,
  ) : super() {
    _street = street;
    _city = city;
    _state = state;
    _country = country;
    _postalCode = postalCode;
    _postOfficeBox = postOfficeBox;
    _latitude = latitude;
    _longitude = longitude;
    _source = locationSource;
    _uri = locationUri;
    _formattedAddress = formattedAddress;
    _accuracy = accuracy;
    _altitude = altitude;
    _altitudeAccuracy = altitudeAccuracy;
  }

  /// <summary>
  /// Tries to read element from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <returns>True if element was read.</returns>
  @override
  Future<bool> TryReadElementFromXml(EwsServiceXmlReader reader) async {
    switch (reader.LocalName) {
      case XmlElementNames.Street:
        _street = await reader.ReadValue<String>();
        return true;
      case XmlElementNames.City:
        _city = await reader.ReadValue<String>();
        return true;
      case XmlElementNames.State:
        _state = await reader.ReadValue<String>();
        return true;
      case XmlElementNames.Country:
        _country = await reader.ReadValue<String>();
        return true;
      case XmlElementNames.PostalCode:
        _postalCode = await reader.ReadValue<String>();
        return true;
      case XmlElementNames.PostOfficeBox:
        _postOfficeBox = await reader.ReadValue<String>();
        return true;
      case XmlElementNames.PostalAddressType:
        _type = await reader.ReadValue<String>();
        return true;
      case XmlElementNames.Latitude:
        _latitude = await reader.ReadValue<double>();
        return true;
      case XmlElementNames.Longitude:
        _longitude = await reader.ReadValue<double>();
        return true;
      case XmlElementNames.Accuracy:
        _accuracy = await reader.ReadValue<double>();
        return true;
      case XmlElementNames.Altitude:
        _altitude = await reader.ReadValue<double>();
        return true;
      case XmlElementNames.AltitudeAccuracy:
        _altitudeAccuracy = await reader.ReadValue<double>();
        return true;
      case XmlElementNames.FormattedAddress:
        _formattedAddress = await reader.ReadValue<String>();
        return true;
      case XmlElementNames.LocationUri:
        _uri = await reader.ReadValue<String>();
        return true;
      case XmlElementNames.LocationSource:
        _source = await reader.ReadValue<LocationSource>();
        return true;
      default:
        return false;
    }
  }

  /// <summary>
  /// Loads from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  Future<void> LoadFromXmlElementName(EwsServiceXmlReader reader) async {
    do {
      await reader.Read();

      if (reader.NodeType == XmlNodeType.Element) {
        await TryReadElementFromXml(reader);
      }
    } while (!reader.IsEndElementWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.PersonaPostalAddress,
    ));
  }

  /// <summary>
  /// Gets or sets the street.
  /// </summary>
  String? get Street => _street;

  set Street(String? value) {
    if (CanSetFieldValue(_street, value)) {
      _street = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets the City.
  /// </summary>
  String? get City => _city;

  set City(String? value) {
    if (CanSetFieldValue(_city, value)) {
      _city = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets the state.
  /// </summary>
  String? get State => _state;

  set State(String? value) {
    if (CanSetFieldValue(_state, value)) {
      _state = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets the Country.
  /// </summary>
  String? get Country => _country;

  set Country(String? value) {
    if (CanSetFieldValue(_country, value)) {
      _country = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets the postalCode.
  /// </summary>
  String? get PostalCode => _postalCode;

  set PostalCode(String? value) {
    if (CanSetFieldValue(_postalCode, value)) {
      _postalCode = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets the postOfficeBox.
  /// </summary>
  String? get PostOfficeBox => _postOfficeBox;

  set PostOfficeBox(String? value) {
    if (CanSetFieldValue(_postOfficeBox, value)) {
      _postOfficeBox = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets the type.
  /// </summary>
  String? get Type => _type;

  set Type(String? value) {
    if (CanSetFieldValue(_type, value)) {
      _type = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets the location source type.
  /// </summary>
  LocationSource? get Source => _source;

  set Source(LocationSource? value) {
    if (CanSetFieldValue(_source, value)) {
      _source = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets the location Uri.
  /// </summary>
  String? get Uri => _uri;

  set Uri(String? value) {
    if (CanSetFieldValue(_uri, value)) {
      _uri = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets a value indicating location latitude.
  /// </summary>
  double? get Latitude => _latitude;

  set Latitude(double? value) {
    if (CanSetFieldValue(_latitude, value)) {
      _latitude = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets a value indicating location longitude.
  /// </summary>
  double? get Longitude => _longitude;

  set Longitude(double? value) {
    if (CanSetFieldValue(_longitude, value)) {
      _longitude = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets the location accuracy.
  /// </summary>
  double? get Accuracy => _accuracy;

  set Accuracy(double? value) {
    if (CanSetFieldValue(_accuracy, value)) {
      _accuracy = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets the location altitude.
  /// </summary>
  double? get Altitude => _altitude;

  set Altitude(double? value) {
    if (CanSetFieldValue(_altitude, value)) {
      _altitude = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets the location altitude accuracy.
  /// </summary>
  double? get AltitudeAccuracy => _altitudeAccuracy;

  set AltitudeAccuracy(double? value) {
    if (CanSetFieldValue(_altitudeAccuracy, value)) {
      _altitudeAccuracy = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets the street address.
  /// </summary>
  String? get FormattedAddress => _formattedAddress;

  set FormattedAddress(String? value) {
    if (CanSetFieldValue(_formattedAddress, value)) {
      _formattedAddress = value;
      Changed();
    }
  }

  /// <summary>
  /// Writes elements to XML.
  /// </summary>
  /// <param name="writer">The writer.</param>
  @override
  void WriteElementsToXml(EwsServiceXmlWriter writer) {
    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.Street,
      _street,
    );
    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.City,
      _city,
    );
    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.State,
      _state,
    );
    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.Country,
      _country,
    );
    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.PostalCode,
      _postalCode,
    );
    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.PostOfficeBox,
      _postOfficeBox,
    );
    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.PostalAddressType,
      _type,
    );
    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.Latitude,
      _latitude,
    );
    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.Longitude,
      _longitude,
    );
    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.Accuracy,
      _accuracy,
    );
    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.Altitude,
      _altitude,
    );
    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.AltitudeAccuracy,
      _altitudeAccuracy,
    );
    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.FormattedAddress,
      _formattedAddress,
    );
    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.LocationUri,
      _uri,
    );
    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.LocationSource,
      _source,
    );
  }

  /// <summary>
  /// Writes to XML.
  /// </summary>
  /// <param name="writer">The writer.</param>
  void WriteToXmlElementName(EwsServiceXmlWriter writer) {
    writer.WriteStartElement(
      XmlNamespace.Types,
      XmlElementNames.PersonaPostalAddress,
    );

    WriteElementsToXml(writer);

    writer.WriteEndElement(); // xmlElementName
  }
}
