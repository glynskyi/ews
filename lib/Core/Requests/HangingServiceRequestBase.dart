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
import 'dart:core';
import 'dart:io' show IOException;

import 'package:ews/Core/EwsServiceMultiResponseXmlReader.dart';
import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/Requests/ServiceRequestBase.dart';
import 'package:ews/Enumerations/TraceFlags.dart';
import 'package:ews/Exceptions/ObjectDisposedException.dart';
import 'package:ews/Exceptions/ServiceLocalException.dart';
import 'package:ews/Http/WebException.dart';
import 'package:ews/Interfaces/IEwsHttpWebRequest.dart';
import 'package:ews/Interfaces/IEwsHttpWebResponse.dart';
import 'package:ews/misc/HangingTraceStream.dart';
import 'package:ews/misc/OutParam.dart';
import 'package:ews/misc/Std/MemoryStream.dart';
import 'package:ews/Xml/XmlException.dart';
import 'package:synchronized/synchronized.dart';
import 'package:xml/xml.dart' as xml_parser show XmlException;

/// <summary>
/// Enumeration of reasons that a hanging request may disconnect.
/// </summary>
enum HangingRequestDisconnectReason {
  /// <summary>The server cleanly closed the connection.</summary>
  Clean,

  /// <summary>The client closed the connection.</summary>
  UserInitiated,

  /// <summary>The connection timed out do to a lack of a heartbeat received.</summary>
  Timeout,

  /// <summary>An exception occurred on the connection</summary>
  Exception,
}

/// <summary>
/// Represents a collection of arguments for the HangingServiceRequestBase.HangingRequestDisconnectHandler
/// delegate method.
/// </summary>
class HangingRequestDisconnectEventArgs // : EventArgs
{
  /// <summary>
  /// Initializes a new instance of the <see cref="HangingRequestDisconnectEventArgs"/> class.
  /// </summary>
  /// <param name="reason">The reason.</param>
  /// <param name="exception">The exception.</param>
  HangingRequestDisconnectEventArgs.withException(
    HangingRequestDisconnectReason reason,
    Object? exception,
  ) {
    Reason = reason;
    Exception = exception;
  }

  /// <summary>
  /// Gets the reason that the user was disconnected.
  /// </summary>
  HangingRequestDisconnectReason? Reason;

  /// <summary>
  /// Gets the exception that caused the disconnection. Can be null.
  /// </summary>
  Object? Exception;
}

/// <summary>
/// Callback delegate to handle asynchronous responses.
/// </summary>
/// <param name="response">Response received from the server</param>
typedef HandleResponseObject = Future<void> Function(Object response);

/// <summary>
/// Delegate method to handle a hanging request disconnection.
/// </summary>
/// <param name="sender">The object invoking the delegate.</param>
/// <param name="args">Event data.</param>
typedef HangingRequestDisconnectHandler = Future<void> Function(
  Object sender,
  HangingRequestDisconnectEventArgs args,
);

/// <summary>
/// Represents an abstract, hanging service request.
/// </summary>
abstract class HangingServiceRequestBase extends ServiceRequestBase {
  static const _BufferSize = 4096;

  /// <summary>
  /// Test switch to log all bytes that come across the wire.
  /// Helpful when parsing fails before certain bytes hit the trace logs.
  /// </summary>
  static bool LogAllWireBytes = false;

  /// <summary>
  /// Callback delegate to handle response objects
  /// </summary>
  late HandleResponseObject _responseHandler;

  /// <summary>
  /// Response from the server.
  /// </summary>
  late IEwsHttpWebResponse _response;

  /// <summary>
  /// Request to the server.
  /// </summary>
  IEwsHttpWebRequest? _request;

  /// <summary>
  /// Expected minimum frequency in responses, in milliseconds.
  /// </summary>
  late int heartbeatFrequencyMilliseconds;

  /// <summary>
  /// lock object
  /// </summary>
  final _lockObject = Lock();

  /// <summary>
  /// Occurs when the hanging request is disconnected.
  /// </summary>
  // todo : restore events
  //        event HangingRequestDisconnectHandler OnDisconnect;
  List<HangingRequestDisconnectHandler> OnDisconnect = [];

  /// <summary>
  /// Initializes a new instance of the <see cref="HangingServiceRequestBase"/> class.
  /// </summary>
  /// <param name="service">The service.</param>
  /// <param name="handler">Callback delegate to handle response objects</param>
  /// <param name="heartbeatFrequency">Frequency at which we expect heartbeats, in milliseconds.</param>
  HangingServiceRequestBase(
    super.service,
    HandleResponseObject handler,
    int heartbeatFrequency,
  ) {
    _responseHandler = handler;
    heartbeatFrequencyMilliseconds = heartbeatFrequency;
  }

  /// <summary>
  /// Exectures the request.
  /// </summary>
  Future<void> InternalExecute() {
    return _lockObject.synchronized(() async {
      final requestOut = OutParam<IEwsHttpWebRequest>();
      _response = await ValidateAndEmitRequest(requestOut);
      _request = requestOut.param;

      _InternalOnConnect();
    });
    // lock (this.lockObject)
    // {
    //     this.response = this.ValidateAndEmitRequest(out this.request);
    //
    //     this.InternalOnConnect();
    // }
  }

  /// <summary>
  /// Parses the responses.
  /// </summary>
  Future<void> _ParseResponses() async {
    try {
      HangingTraceStream? tracingStream;
      MemoryStream? responseCopy;

      try {
        bool traceEwsResponse = Service.IsTraceEnabledFor(
          TraceFlags.EwsResponse,
        );

        // C# sets responseStream.ReadTimeout = 2 * heartbeatFrequency: when no
        // data (not even a heartbeat) arrives within that time, the read fails
        // with a TimeoutException and the request disconnects with Timeout.
        Stream<List<int>> responseStream =
            ServiceRequestBase.GetResponseStreamWithTimeout(
              _response,
              2 * heartbeatFrequencyMilliseconds,
            );
        try {
          tracingStream = HangingTraceStream(responseStream, Service);

          // EwsServiceMultiResponseXmlReader.Create causes a read.
          if (traceEwsResponse) {
            responseCopy = MemoryStream();
            tracingStream.SetResponseCopy(responseCopy);
          }

          EwsServiceMultiResponseXmlReader ewsXmlReader =
              await EwsServiceMultiResponseXmlReader.Create(
                tracingStream,
                Service,
              );

          while (IsConnected) {
            Object responseObject;
            if (traceEwsResponse) {
              try {
                responseObject = await ReadResponseWithHeaders(
                  ewsXmlReader,
                  _response.Headers,
                );
              } finally {
                Service.TraceXml(TraceFlags.EwsResponse, responseCopy!);
              }

              // reset the stream collector.
              await responseCopy.close();
              responseCopy = MemoryStream();
              tracingStream.SetResponseCopy(responseCopy);
            } else {
              responseObject = await ReadResponseWithHeaders(
                ewsXmlReader,
                _response.Headers,
              );
            }

            await _responseHandler(responseObject);
          }
        } finally {
          // using (Stream responseStream = ...): release the connection.
          _response.Close();
        }
      } on TimeoutException catch (ex) {
        // The connection timed out.
        await DisconnectWithReason(HangingRequestDisconnectReason.Timeout, ex);
        return;
      } on IOException catch (ex) {
        // Stream is closed, so disconnect. (Also covers HttpException and
        // SocketException.)
        await DisconnectWithReason(
          HangingRequestDisconnectReason.Exception,
          ex,
        );
        return;
      } on WebException catch (ex) {
        // Stream is closed, so disconnect.
        await DisconnectWithReason(
          HangingRequestDisconnectReason.Exception,
          ex,
        );
        return;
      } on ObjectDisposedException catch (ex) {
        // Stream is closed, so disconnect.
        await DisconnectWithReason(
          HangingRequestDisconnectReason.Exception,
          ex,
        );
        return;
      } on xml_parser.XmlException catch (ex) {
        // Thrown if server returned no XML document.
        await DisconnectWithReason(
          HangingRequestDisconnectReason.UserInitiated,
          ex,
        );
        return;
      } on XmlException catch (ex) {
        // Thrown if server returned no XML document.
        await DisconnectWithReason(
          HangingRequestDisconnectReason.UserInitiated,
          ex,
        );
        return;
      } finally {
        if (responseCopy != null) {
          await responseCopy.close();
          responseCopy = null;
        }
      }
    } on ServiceLocalException catch (exception) {
      await DisconnectWithReason(
        HangingRequestDisconnectReason.Exception,
        exception,
      );
    }
  }

  /// <summary>
  /// Gets a value indicating whether this instance is connected.
  /// </summary>
  /// <value><c>true</c> if this instance is connected; otherwise, <c>false</c>.</value>
  bool IsConnected = false;

  /// <summary>
  /// Disconnects the request.
  /// </summary>
  Future<void> Disconnect() async {
    await _lockObject.synchronized(() async {
      _request?.Abort();
      _response.Close();
      await DisconnectWithReason(
        HangingRequestDisconnectReason.UserInitiated,
        null,
      );
    });
  }

  /// <summary>
  /// Disconnects the request with the specified reason and exception.
  /// </summary>
  /// <param name="reason">The reason.</param>
  /// <param name="exception">The exception.</param>
  Future<void> DisconnectWithReason(
    HangingRequestDisconnectReason reason,
    Exception? exception,
  ) async {
    if (IsConnected) {
      _response.Close();
      await _InternalOnDisconnect(reason, exception);
    }
  }

  /// <summary>
  /// Perform any bookkeeping needed when we connect
  /// </summary>
  void _InternalOnConnect() {
    if (!IsConnected) {
      IsConnected = true;

      // Trace Http headers
      Service.ProcessHttpResponseHeaders(
        TraceFlags.EwsResponseHttpHeaders,
        _response,
      );

      // C# runs ParseResponses on a thread-pool thread; here it runs as a
      // detached asynchronous task.
      unawaited(_ParseResponses());
    }
  }

  /// <summary>
  /// Perform any bookkeeping needed when we disconnect (cleanly or forcefully)
  /// </summary>
  /// <param name="reason"></param>
  /// <param name="exception"></param>
  Future<void> _InternalOnDisconnect(
    HangingRequestDisconnectReason reason,
    Exception? exception,
  ) async {
    if (IsConnected) {
      IsConnected = false;

      for (final delegate in OnDisconnect) {
        await delegate(
          this,
          HangingRequestDisconnectEventArgs.withException(reason, exception),
        );
      }
    }
  }

  /// <summary>
  /// Reads any preamble data not part of the core response.
  /// </summary>
  /// <param name="ewsXmlReader">The EwsServiceXmlReader.</param>
  @override
  Future<void> ReadPreamble(EwsServiceXmlReader ewsXmlReader) async {
    // Do nothing.
  }
}
