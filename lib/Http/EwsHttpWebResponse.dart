import 'dart:io';

import 'package:ews/Exceptions/NotImplementedException.dart';
import 'package:ews/Http/EwsHttpWebRequest.dart';
import 'package:ews/Http/WebHeaderCollection.dart';
import 'package:ews/Interfaces/IEwsHttpWebResponse.dart';

class EwsHttpWebResponse implements IEwsHttpWebResponse {
  EwsHttpWebRequest request;
  HttpClientResponse httpClientResponse;

  EwsHttpWebResponse(this.request, this.httpClientResponse);

  @override
  void Close() {
    //    throw NotImplementedException("Close");
  }

  @override
  String get ContentEncoding =>
      httpClientResponse.headers[HttpHeaders.contentEncodingHeader]?.first ??
      "";

  @override
  String get ContentType => httpClientResponse.headers.contentType?.value ?? "";

  @override
  Dispose() {
    throw NotImplementedException("Dispose");
  }

  @override
  Stream<List<int>> GetResponseStream() {
    return httpClientResponse;
  }

  @override
  WebHeaderCollection get Headers {
    final headers = WebHeaderCollection();
    httpClientResponse.headers.forEach((header, values) {
      headers[header] = values.join(",");
    });
    return headers;
  }

  @override
  Uri get ResponseUri => throw NotImplementedException("ResponseUri");

  @override
  int get StatusCode => httpClientResponse.statusCode;

  @override
  String get StatusDescription => httpClientResponse.reasonPhrase;
}
