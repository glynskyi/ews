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
import 'dart:io';
import 'dart:typed_data';

import 'package:ews/ComplexProperties/Attachment.dart';
import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/EwsServiceXmlWriter.dart';
import 'package:ews/Core/EwsUtilities.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/ExchangeVersion.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/Exceptions/ServiceValidationException.dart';
import 'package:ktx/strings.dart';

/// <summary>
/// Represents a file attachment.
/// </summary>
class FileAttachment extends Attachment {
  String? _fileName;

  _StreamUpload? _upload;

  Uint8List? _content;

  Stream<Uint8List>? _loadToStream;

  bool? _isContactPhoto = false;

  /// <summary>
  /// Initializes a new instance of the <see cref="FileAttachment"/> class.
  /// </summary>
  /// <param name="owner">The owner.</param>
  FileAttachment.withOwner(super.owner) : super.withOwner();

  /// <summary>
  /// Initializes a new instance of the <see cref="FileAttachment"/> class.
  /// </summary>
  /// <param name="service">The service.</param>
  FileAttachment.withExchangeService(super.service)
    : super.withExchangeService();

  /// <summary>
  /// Gets the name of the XML element.
  /// </summary>
  /// <returns>XML element name.</returns>
  @override
  String GetXmlElementName() {
    return XmlElementNames.FileAttachment;
  }

  /// <summary>
  /// Validates this instance.
  /// </summary>
  /// <param name="attachmentIndex">Index of this attachment.</param>
  @override
  void ValidateWithIndex(int attachmentIndex) {
    if (_fileName.isNullOrEmpty() && (_content == null) && (_upload == null)) {
      throw ServiceValidationException(
        "FileAttachmentContentIsNotSet($attachmentIndex)",
      );
    }
  }

  /// <summary>
  /// Tries to read element from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <returns>True if element was read.</returns>
  @override
  Future<bool> TryReadElementFromXml(EwsServiceXmlReader reader) async {
    bool result = await _readAttachmentElement(reader);

    if (!result) {
      if (reader.LocalName == XmlElementNames.IsContactPhoto) {
        _isContactPhoto = await reader.ReadElementValue<bool>();
      } else if (reader.LocalName == XmlElementNames.Content) {
        if (_loadToStream != null) {
          reader.ReadBase64ElementValueWithStream(_loadToStream);
        } else {
          // If there's a file attachment content handler, use it. Otherwise
          // load the content into a byte array.
          // TODO: Should we mark the attachment to indicate that content is stored elsewhere?
          if (reader.Service.FileAttachmentContentHandler != null) {
            Stream outputStream = reader.Service.FileAttachmentContentHandler!
                .GetOutputStream(Id);

            reader.ReadBase64ElementValueWithStream(outputStream);
          } else {
            _content = await reader.ReadBase64ElementValue();
          }
        }

        result = true;
      }
    }

    return result;
  }

  /// CreateItem patches the ID, while CreateAttachment loads the attachment.
  @override
  Future<bool> TryReadElementFromXmlToPatch(EwsServiceXmlReader reader) =>
      _readAttachmentElement(reader);

  Future<bool> _readAttachmentElement(EwsServiceXmlReader reader) async {
    final read = await super.TryReadElementFromXml(reader);
    if (read && !IsNew) {
      _upload = null;
    }
    return read;
  }

  /// <summary>
  /// Writes elements and content to XML.
  /// </summary>
  /// <param name="writer">The writer.</param>
  @override
  void WriteElementsToXml(EwsServiceXmlWriter writer) {
    super.WriteElementsToXml(writer);

    if (writer.Service.RequestedServerVersion.index >
        ExchangeVersion.Exchange2007_SP1.index) {
      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.IsContactPhoto,
        _isContactPhoto,
      );
    }

    writer.WriteStartElement(XmlNamespace.Types, XmlElementNames.Content);

    final fileName = FileName;
    final upload = _upload;
    if (fileName != null && fileName.isNotEmpty) {
      writer.WriteDeferredValue(
        () => base64.encoder.bind(File(fileName).openRead()).join(),
      );
    } else if (upload != null) {
      writer.WriteDeferredValue(() => upload.encoded);
    } else if (Content != null) {
      writer.WriteBase64ElementValue(Content!);
    } else {
      EwsUtilities.Assert(
        false,
        "FileAttachment.WriteElementsToXml",
        "The attachment's content is not set.",
      );
    }

    writer.WriteEndElement();
  }

  /// <summary>
  /// Loads the content of the file attachment into the specified stream. Calling this method results in a call to EWS.
  /// </summary>
  /// <param name="stream">The stream to load the content of the attachment into.</param>
  Future<void> LoadWithStream(Stream stream) {
    _loadToStream = stream as Stream<Uint8List>?;

    try {
      return Load();
    } finally {
      _loadToStream = null;
    }
  }

  /// <summary>
  /// Loads the content of the file attachment into the specified file. Calling this method results in a call to EWS.
  /// </summary>
  /// <param name="fileName">The name of the file to load the content of the attachment into. If the file already exists, it is overwritten.</param>
  // void LoadWithFileName(String fileName)
  //        {
  //            this.loadToStream = new FileStream(fileName, FileMode.Create);
  //
  //            try
  //            {
  //                this.Load();
  //            }
  //            finally
  //            {
  //                this.loadToStream.Dispose();
  //                this.loadToStream = null;
  //            }
  //
  //            this.fileName = fileName;
  //            this.content = null;
  //            this.contentStream = null;
  //        }

  /// The local path to read when saving or sending this attachment.
  String? get FileName => _fileName;

  set FileName(String? value) {
    ThrowIfThisIsNotNew();

    _fileName = value;
    _content = null;
    _upload = null;
  }

  /// The pending byte stream, released when Exchange assigns an attachment ID.
  Stream<List<int>>? get ContentStream => _upload?.stream;

  set ContentStream(Stream<List<int>>? value) {
    ThrowIfThisIsNotNew();

    _upload = value == null ? null : _StreamUpload(value);
    _content = null;
    _fileName = null;
  }

  /// <summary>
  /// Gets the content of the attachment into memory. Content is set only when Load() is called.
  /// </summary>
  Uint8List? get Content => _content;

  set Content(Uint8List? value) {
    ThrowIfThisIsNotNew();

    _content = value;
    _fileName = null;
    _upload = null;
  }

  /// <summary>
  /// Gets or sets a value indicating whether this attachment is a contact photo.
  /// </summary>
  bool? get IsContactPhoto {
    EwsUtilities.ValidatePropertyVersion(
      Service,
      ExchangeVersion.Exchange2010,
      "IsContactPhoto",
    );
    return _isContactPhoto;
  }

  set IsContactPhoto(bool? value) {
    EwsUtilities.ValidatePropertyVersion(
      Service,
      ExchangeVersion.Exchange2010,
      "IsContactPhoto",
    );
    ThrowIfThisIsNotNew();
    _isContactPhoto = value;
  }
}

/// One encoder carries incomplete triples across chunks. Keep the result until
/// Exchange assigns an ID so retrying the request never rereads a one-shot stream.
class _StreamUpload {
  _StreamUpload(this.stream);

  final Stream<List<int>> stream;
  late final Future<String> encoded = base64.encoder.bind(stream).join();
}
