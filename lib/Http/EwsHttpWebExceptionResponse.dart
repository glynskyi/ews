import 'dart:async';
import 'dart:io';

import 'package:ews/Http/WebException.dart';
import 'package:ews/Http/WebHeaderCollection.dart';
import 'package:ews/Interfaces/IEwsHttpWebResponse.dart';

class EwsHttpWebExceptionResponse implements IEwsHttpWebResponse {
  final WebException _webException;

  bool _isStreamTaken = false;

  EwsHttpWebExceptionResponse(this._webException);

  /// <summary>
  /// Closes the response. An error body that was not read is drained so the
  /// connection is released; a body handed out by GetResponseStream is owned
  /// (and cancelled) by its reader.
  /// </summary>
  @override
  void Close() {
    if (!_isStreamTaken) {
      _isStreamTaken = true;
      unawaited(_webException.Response.drain<void>().catchError((Object _) {}));
    }
  }

  @override
  String get ContentEncoding =>
      _webException
          .Response
          .headers[HttpHeaders.contentEncodingHeader]
          ?.first ??
      "";

  @override
  String get ContentType =>
      _webException.Response.headers.contentType?.value ?? "";

  /// <summary>
  /// Releases the response (same as Close).
  /// </summary>
  @override
  void Dispose() {
    Close();
  }

  @override
  Stream<List<int>> GetResponseStream() {
    _isStreamTaken = true;
    return _webException.Response;
  }

  @override
  WebHeaderCollection get Headers {
    final headerCollection = WebHeaderCollection();
    _webException.Response.headers.forEach((headerName, headerValue) {
      headerCollection[headerName] = headerValue.join(";");
    });
    return headerCollection;
  }

  @override
  Uri get ResponseUri {
    Uri uri = _webException.Request!.uri;
    for (final redirect in _webException.Response.redirects) {
      uri = uri.resolveUri(redirect.location);
    }
    return uri;
  }

  @override
  int get StatusCode => _webException.Response.statusCode;

  @override
  String get StatusDescription => _webException.Response.reasonPhrase;
}
