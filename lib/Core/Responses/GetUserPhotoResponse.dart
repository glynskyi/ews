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

import 'dart:io';
import 'dart:typed_data';

import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/Responses/ServiceResponse.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/GetUserPhotoStatus.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/Http/WebHeaderCollection.dart';
import 'package:ews/Search/GetUserPhotoResults.dart';
import 'package:ktx/collections.dart';

/// <summary>
/// Represents the response to GetUserPhoto operation.
/// </summary>
class GetUserPhotoResponse extends ServiceResponse {
  /// <summary>
  /// Initializes a new instance of the <see cref="GetUserPhotoResponse"/> class.
  /// </summary>
  GetUserPhotoResponse() : _results = GetUserPhotoResults();

  final GetUserPhotoResults _results;

  /// <summary>
  /// Gets GetUserPhoto results.
  /// </summary>
  /// <returns>GetUserPhoto results.</returns>
  GetUserPhotoResults get Results => _results;

  /// <summary>
  /// Read Photo results from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  @override
  Future<void> ReadElementsFromXml(EwsServiceXmlReader reader) async {
    bool hasChanged =
        await reader.ReadElementValueWithNamespace<bool>(
          XmlNamespace.Messages,
          XmlElementNames.HasChanged,
        ) ??
        false;

    await reader.ReadStartElementWithNamespace(
      XmlNamespace.Messages,
      XmlElementNames.PictureData,
    );
    Uint8List photoData = reader.IsEmptyElement
        ? Uint8List(0)
        : await reader.ReadBase64ElementValue();

    // We only get a content type if we get a photo
    if (photoData.isNotEmpty) {
      Results.Photo = photoData;
      Results.ContentType = await reader.ReadElementValueWithNamespace<String>(
        XmlNamespace.Messages,
        XmlElementNames.ContentType,
      );
    }

    if (hasChanged) {
      if (Results.Photo.isNullOrEmpty()) {
        Results.Status = GetUserPhotoStatus.PhotoOrUserNotFound;
      } else {
        Results.Status = GetUserPhotoStatus.PhotoReturned;
      }
    } else {
      Results.Status = GetUserPhotoStatus.PhotoUnchanged;
    }
  }

  /// <summary>
  /// Read Photo response headers
  /// </summary>
  /// <param name="responseHeaders">The response headers</param>
  void ReadHeader(WebHeaderCollection responseHeaders) {
    // Parse out the ETag, trimming the quotes
    String? etag = responseHeaders[HttpHeaders.etagHeader];
    if (etag != null) {
      etag = etag.replaceAll("\"", "");
      if (etag.isNotEmpty) {
        Results.EntityTag = etag;
      }
    }

    // Parse the Expires tag, leaving it in UTC
    String? expires = responseHeaders[HttpHeaders.expiresHeader];
    if (expires != null && expires.isNotEmpty) {
      Results.Expires = _ParseHttpDate(expires);
    }
  }

  /// <summary>
  /// Parses an HTTP date (RFC 1123) or an ISO 8601 date, keeping it in UTC.
  /// </summary>
  static DateTime? _ParseHttpDate(String value) {
    try {
      return HttpDate.parse(value);
    } on HttpException {
      return DateTime.tryParse(value)?.toUtc();
    }
  }
}
