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
import 'package:ews/Exceptions/ServiceXmlDeserializationException.dart';
import 'package:ktx/strings.dart';

/// <summary>
/// Represents a file attachment.
/// </summary>
class FileAttachment extends Attachment {
  String? _fileName;

  _StreamUpload? _upload;

  Uint8List? _content;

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
    if (await _readAttachmentElement(reader)) return true;
    if (reader.LocalName == XmlElementNames.IsContactPhoto) {
      _isContactPhoto = await reader.ReadElementValue<bool>();
      return true;
    }
    if (reader.IsStartElementWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.Content,
    )) {
      final service = reader.Service;
      final output =
          service.FileAttachmentSinkProvider?.call(Id) ??
          service.FileAttachmentContentHandler?.GetOutputStream(Id);
      if (output == null) {
        _content = await reader.ReadBase64ElementValue();
      } else {
        await reader.ReadBase64ElementValueWithStream(output);
        _content = null;
      }
      _fileName = null;
      return true;
    }
    return false;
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

  /// Downloads this attachment into [sink] without retaining [Content].
  /// An [IOSink] is flushed. The caller is responsible for closing the sink.
  /// Bytes already written remain in the sink if the request fails.
  Future<void> LoadWithSink(Sink<List<int>> sink) => LoadWithStream(sink);

  /// Downloads into a writable byte sink or [StreamConsumer]. A read-only
  /// [Stream] cannot receive data. Prefer [LoadWithSink] for new code.
  Future<void> LoadWithStream(Object stream) async {
    if (stream is! Sink<List<int>> && stream is! StreamConsumer<List<int>>) {
      throw ArgumentError.value(
        stream,
        'stream',
        'Expected a writable byte sink',
      );
    }
    await _FileDownload(
      this,
      (reader) => reader.ReadBase64ElementValueWithStream(stream),
    ).Load();
    _fileName = null;
    _content = null;
  }

  /// Downloads to a path chosen by the caller. The parent directory must exist.
  /// Replaces an existing file only after the full response has been read and
  /// the download has closed successfully.
  Future<void> LoadWithFileName(String fileName) async {
    EwsUtilities.ValidateParam(fileName, 'fileName');
    final destination = File(fileName).absolute;
    final staging = await destination.parent.createTemp('.ews-');
    try {
      final file = File.fromUri(staging.uri.resolve('attachment'));
      await _FileDownload(this, (reader) async {
        final sink = file.openWrite();
        try {
          await reader.ReadBase64ElementValueWithStream(sink);
        } finally {
          await sink.close();
        }
      }).Load();
      await file.rename(destination.path);
      _fileName = fileName;
      _content = null;
    } finally {
      await staging.delete(recursive: true);
    }
  }

  /// The path supplied for an upload or a successful [LoadWithFileName].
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

  /// In-memory attachment bytes. File and sink downloads leave this null.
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

/// Scope the destination to a single GetAttachment request. Concurrent loads
/// can share attachment metadata without sending bytes to each other's sinks.
class _FileDownload extends FileAttachment {
  _FileDownload(this.attachment, this.writeContent)
    : super.withExchangeService(attachment.Service) {
    EwsUtilities.ValidateParam(attachment.Id, 'attachment.Id');
    Id = attachment.Id;
  }

  final FileAttachment attachment;
  final Future<void> Function(EwsServiceXmlReader) writeContent;
  bool _received = false;

  @override
  Future<bool> TryReadElementFromXml(EwsServiceXmlReader reader) async {
    if (reader.LocalName != XmlElementNames.Content) {
      return attachment.TryReadElementFromXml(reader);
    }
    reader.EnsureCurrentNodeIsStartElementWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.Content,
    );
    if (_received) {
      throw ServiceXmlDeserializationException(
        'Duplicate file attachment content',
      );
    }
    await writeContent(reader);
    _received = true;
    return true;
  }

  @override
  Future<void> Load() async {
    await super.Load();
    if (!_received) {
      throw ServiceXmlDeserializationException(
        'Missing file attachment content',
      );
    }
  }
}

/// One encoder carries incomplete triples across chunks. Keep the result until
/// Exchange assigns an ID so retrying the request never rereads a one-shot stream.
class _StreamUpload {
  _StreamUpload(this.stream);

  final Stream<List<int>> stream;
  late final Future<String> encoded = base64.encoder.bind(stream).join();
}
