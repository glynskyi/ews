import 'dart:async';
import 'dart:io';

import 'package:ews/Http/EwsHttpWebRequest.dart';
import 'package:ews/Http/WebHeaderCollection.dart';
import 'package:ews/Interfaces/IEwsHttpWebResponse.dart';

class EwsHttpWebResponse implements IEwsHttpWebResponse {
  EwsHttpWebRequest request;
  HttpClientResponse httpClientResponse;

  /// Forwards the response body; lets Close() stop a body that is being read.
  StreamController<List<int>>? _bodyController;
  StreamSubscription<List<int>>? _bodySubscription;
  bool _isClosed = false;
  bool _isBodyListened = false;

  EwsHttpWebResponse(this.request, this.httpClientResponse);

  /// <summary>
  /// Closes the response stream. A body that was not read is discarded, and
  /// a body that is still being read (e.g. a hanging request) ends.
  /// </summary>
  @override
  void Close() {
    if (_isClosed) {
      return;
    }
    _isClosed = true;
    final controller = _bodyController;
    if (!_isBodyListened) {
      // The body was never read: drain it so the connection is released.
      _isBodyListened = true;
      unawaited(httpClientResponse.drain<void>().catchError((Object _) {}));
    }
    if (controller != null) {
      final subscription = _bodySubscription;
      _bodySubscription = null;
      if (subscription != null) {
        unawaited(subscription.cancel());
      }
      if (!controller.isClosed) {
        unawaited(controller.close());
      }
    }
  }

  @override
  String get ContentEncoding =>
      httpClientResponse.headers[HttpHeaders.contentEncodingHeader]?.first ??
      "";

  @override
  String get ContentType => httpClientResponse.headers.contentType?.value ?? "";

  /// <summary>
  /// Releases the response (same as Close).
  /// </summary>
  @override
  void Dispose() {
    Close();
  }

  @override
  Stream<List<int>> GetResponseStream() {
    final existing = _bodyController;
    if (existing != null) {
      return existing.stream;
    }
    late final StreamController<List<int>> controller;
    controller = StreamController<List<int>>(
      onListen: () {
        if (_isClosed) {
          unawaited(controller.close());
          return;
        }
        _isBodyListened = true;
        _bodySubscription = httpClientResponse.listen(
          controller.add,
          onError: controller.addError,
          onDone: () {
            _bodySubscription = null;
            unawaited(controller.close());
          },
        );
      },
      onPause: () => _bodySubscription?.pause(),
      onResume: () => _bodySubscription?.resume(),
      onCancel: () {
        final subscription = _bodySubscription;
        _bodySubscription = null;
        return subscription?.cancel();
      },
    );
    _bodyController = controller;
    return controller.stream;
  }

  @override
  WebHeaderCollection get Headers {
    final headers = WebHeaderCollection();
    httpClientResponse.headers.forEach((header, values) {
      headers[header] = values.join(",");
    });
    return headers;
  }

  /// <summary>
  /// Gets the URI of the Internet resource that responded to the request,
  /// i.e. the request URI after any followed redirects.
  /// </summary>
  @override
  Uri get ResponseUri {
    Uri uri = request.RequestUri!;
    for (final redirect in httpClientResponse.redirects) {
      uri = uri.resolveUri(redirect.location);
    }
    return uri;
  }

  @override
  int get StatusCode => httpClientResponse.statusCode;

  @override
  String get StatusDescription => httpClientResponse.reasonPhrase;
}
