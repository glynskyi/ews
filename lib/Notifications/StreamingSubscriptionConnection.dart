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

import 'package:ews/Core/EwsUtilities.dart';
import 'package:ews/Core/ExchangeService.dart';
import 'package:ews/Core/Requests/GetStreamingEventsRequest.dart';
import 'package:ews/Core/Requests/HangingServiceRequestBase.dart';
import 'package:ews/Core/Responses/GetStreamingEventsResponse.dart';
import 'package:ews/Enumerations/ExchangeVersion.dart';
import 'package:ews/Enumerations/ServiceError.dart';
import 'package:ews/Enumerations/ServiceResult.dart';
import 'package:ews/Exceptions/ObjectDisposedException.dart';
import 'package:ews/Exceptions/ServiceLocalException.dart';
import 'package:ews/Exceptions/ServiceResponseException.dart';
import 'package:ews/Notifications/GetStreamingEventsResults.dart';
import 'package:ews/Notifications/NotificationEventArgs.dart';
import 'package:ews/Notifications/StreamingSubscription.dart';
import 'package:ews/Notifications/SubscriptionErrorEventArgs.dart';
import 'package:synchronized/synchronized.dart';

/// <summary>
/// Represents a delegate that is invoked when an error occurs within a streaming subscription connection.
/// </summary>
/// <param name="sender">The StreamingSubscriptionConnection instance within which the error occurred.</param>
/// <param name="args">The event data.</param>
typedef SubscriptionErrorDelegate = void Function(
  Object sender,
  SubscriptionErrorEventArgs args,
);

/// <summary>
/// Represents a delegate that is invoked when notifications are received from the server
/// </summary>
/// <param name="sender">The StreamingSubscriptionConnection instance that received the events.</param>
/// <param name="args">The event data.</param>
typedef NotificationEventDelegate = void Function(
  Object sender,
  NotificationEventArgs args,
);

/// <summary>
/// Represents a connection to an ongoing stream of events.
/// </summary>
class StreamingSubscriptionConnection // extends IDisposable
{
  /// <summary>
  /// Mapping of streaming id to subscriptions currently on the connection.
  /// </summary>
  final Map<String, StreamingSubscription> _subscriptions = {};

  /// <summary>
  /// connection lifetime, in minutes
  /// </summary>
  late int _connectionTimeout;

  /// <summary>
  /// ExchangeService instance used to make the EWS call.
  /// </summary>
  late ExchangeService _session;

  /// <summary>
  /// Value indicating whether the class is disposed.
  /// </summary>
  bool _isDisposed = false;

  /// <summary>
  /// Currently used instance of a GetStreamingEventsRequest connected to EWS.
  /// </summary>
  GetStreamingEventsRequest? _currentHangingRequest;

  /// <summary>
  /// Lock object
  /// </summary>
  final Lock _lockObject = Lock();

  /// <summary>
  /// Occurs when notifications are received from the server.
  /// </summary>
  List<NotificationEventDelegate> OnNotificationEvent = [];

  /// <summary>
  /// Occurs when a subscription encounters an error.
  /// </summary>
  List<SubscriptionErrorDelegate> OnSubscriptionError = [];

  /// <summary>
  /// Occurs when a streaming subscription connection is disconnected from the server.
  /// </summary>
  List<SubscriptionErrorDelegate> OnDisconnect = [];

  /// <summary>
  /// Initializes a new instance of the <see cref="StreamingSubscriptionConnection"/> class.
  /// </summary>
  /// <param name="service">The ExchangeService instance this connection uses to connect to the server.</param>
  /// <param name="lifetime">The maximum time, in minutes, the connection will remain open. Lifetime must be between 1 and 30.</param>
  StreamingSubscriptionConnection(ExchangeService service, int lifetime) {
    EwsUtilities.ValidateParam(service, "service");

    EwsUtilities.ValidateClassVersion(
      service,
      ExchangeVersion.Exchange2010_SP1,
      runtimeType.toString(),
    );

    if (lifetime < 1 || lifetime > 30) {
      throw RangeError.range(lifetime, 1, 30, "lifetime");
    }

    _session = service;
    _connectionTimeout = lifetime;
  }

  /// <summary>
  /// Initializes a new instance of the <see cref="StreamingSubscriptionConnection"/> class.
  /// </summary>
  /// <param name="service">The ExchangeService instance this connection uses to connect to the server.</param>
  /// <param name="subscriptions">The streaming subscriptions this connection is receiving events for.</param>
  /// <param name="lifetime">The maximum time, in minutes, the connection will remain open. Lifetime must be between 1 and 30.</param>
  factory StreamingSubscriptionConnection.withSubscriptions(
    ExchangeService service,
    Iterable<StreamingSubscription> subscriptions,
    int lifetime,
  ) {
    final connection = StreamingSubscriptionConnection(service, lifetime);
    EwsUtilities.ValidateParamCollection(subscriptions, "subscriptions");

    for (StreamingSubscription subscription in subscriptions) {
      if (connection._subscriptions.containsKey(subscription.Id)) {
        // Dictionary.Add in C# rejects duplicate keys.
        throw ArgumentError.value(
          subscription.Id,
          "subscriptions",
          "An item with the same key has already been added.",
        );
      }
      connection._subscriptions[subscription.Id!] = subscription;
    }
    return connection;
  }

  /// <summary>
  /// Getting the current subscriptions in this connection.
  /// </summary>
  Iterable<StreamingSubscription> get CurrentSubscriptions {
    List<StreamingSubscription> result = <StreamingSubscription>[];

    result.addAll(_subscriptions.values);

    return result;
  }

  /// <summary>
  /// Adds a subscription to this connection.
  /// </summary>
  /// <param name="subscription">The subscription to add.</param>
  /// <exception cref="InvalidOperationException">Thrown when AddSubscription is called while connected.</exception>
  void AddSubscription(StreamingSubscription subscription) {
    ThrowIfDisposed();

    EwsUtilities.ValidateParam(subscription, "subscription");

    ValidateConnectionState(
      false,
      "Strings.CannotAddSubscriptionToLiveConnection",
    );

    if (_subscriptions.containsKey(subscription.Id)) {
      return;
    }
    _subscriptions[subscription.Id!] = subscription;
  }

  /// <summary>
  /// Removes the specified streaming subscription from the connection.
  /// </summary>
  /// <param name="subscription">The subscription to remove.</param>
  /// <exception cref="InvalidOperationException">Thrown when RemoveSubscription is called while connected.</exception>
  void RemoveSubscription(StreamingSubscription subscription) {
    ThrowIfDisposed();

    EwsUtilities.ValidateParam(subscription, "subscription");

    ValidateConnectionState(
      false,
      "Strings.CannotRemoveSubscriptionFromLiveConnection",
    );

    _subscriptions.remove(subscription.Id);
  }

  /// <summary>
  /// Opens this connection so it starts receiving events from the server.
  /// This results in a long-standing call to EWS.
  /// </summary>
  /// <exception cref="InvalidOperationException">Thrown when Open is called while connected.</exception>
  Future<void> Open() async {
    await _lockObject.synchronized(() async {
      ThrowIfDisposed();

      ValidateConnectionState(
        false,
        "Strings.CannotCallConnectDuringLiveConnection",
      );

      if (_subscriptions.isEmpty) {
        throw ServiceLocalException("Strings.NoSubscriptionsOnConnection");
      }

      _currentHangingRequest = GetStreamingEventsRequest(
        _session,
        HandleServiceResponseObject,
        _subscriptions.keys,
        _connectionTimeout,
      );

      _currentHangingRequest!.OnDisconnect.add(_OnRequestDisconnect);

      await _currentHangingRequest!.InternalExecute();
    });
  }

  /// <summary>
  /// Called when the request is disconnected.
  /// </summary>
  /// <param name="sender">The sender.</param>
  /// <param name="args">The <see cref="Microsoft.Exchange.WebServices.Data.HangingRequestDisconnectEventArgs"/> instance containing the event data.</param>
  Future<void> _OnRequestDisconnect(
    Object sender,
    HangingRequestDisconnectEventArgs args,
  ) async {
    InternalOnDisconnect(args.Exception);
  }

  /// <summary>
  /// Closes this connection so it stops receiving events from the server.
  /// This terminates a long-standing call to EWS.
  /// </summary>
  /// <exception cref="InvalidOperationException">Thrown when Close is called while not connected.</exception>
  Future<void> Close() async {
    await _lockObject.synchronized(() async {
      ThrowIfDisposed();

      ValidateConnectionState(
        true,
        "Strings.CannotCallDisconnectWithNoLiveConnection",
      );

      // Further down in the stack, this will result in a call to our OnRequestDisconnect event handler,
      // doing the necessary cleanup.
      await _currentHangingRequest?.Disconnect();
    });
  }

  /// <summary>
  /// helper method called when the request disconnects.
  /// </summary>
  /// <param name="ex">The exception that caused the disconnection. May be null.</param>
  /* private */
  void InternalOnDisconnect(Object? ex) {
    _currentHangingRequest = null;
    for (final delegate in OnDisconnect) {
      delegate(this, SubscriptionErrorEventArgs(null, ex));
    }
  }

  /// <summary>
  /// Gets a value indicating whether this connection is opened
  /// </summary>
  bool get IsOpen {
    ThrowIfDisposed();
    if (_currentHangingRequest == null) {
      return false;
    } else {
      return _currentHangingRequest!.IsConnected;
    }
  }

  /// <summary>
  /// Validates the state of the connection.
  /// </summary>
  /// <param name="isConnectedExpected">Value indicating whether we expect to be currently connected.</param>
  /// <param name="errorMessage">The error message.</param>
  /* private */
  void ValidateConnectionState(bool isConnectedExpected, String errorMessage) {
    if ((isConnectedExpected && !IsOpen) || (!isConnectedExpected && IsOpen)) {
      throw ServiceLocalException(errorMessage);
    }
  }

  /// <summary>
  /// Handles the service response object.
  /// </summary>
  /// <param name="response">The response.</param>
  /* private */
  Future<void> HandleServiceResponseObject(Object response) async {
    GetStreamingEventsResponse gseResponse =
        response as GetStreamingEventsResponse;

    // if (gseResponse == null)
    // {
    //     throw new ArgumentException("gseResponse == null");
    // }
    // else
    // {
    if (gseResponse.Result == ServiceResult.Success ||
        gseResponse.Result == ServiceResult.Warning) {
      if (gseResponse.Results.Notifications.isNotEmpty) {
        // We got notifications; dole them out.
        await IssueNotificationEvents(gseResponse);
      } else {
        //// This was just a heartbeat, nothing to do here.
      }
    } else if (gseResponse.Result == ServiceResult.Error) {
      if (gseResponse.ErrorSubscriptionIds.isEmpty) {
        // General error
        await IssueGeneralFailure(gseResponse);
      } else {
        // subscription-specific errors
        await IssueSubscriptionFailures(gseResponse);
      }
    }
    // }
  }

  /// <summary>
  /// Issues the subscription failures.
  /// </summary>
  /// <param name="gseResponse">The GetStreamingEvents response.</param>
  /* private */
  Future<void> IssueSubscriptionFailures(
    GetStreamingEventsResponse gseResponse,
  ) async {
    ServiceResponseException exception = ServiceResponseException(gseResponse);

    for (String? id in gseResponse.ErrorSubscriptionIds) {
      StreamingSubscription? subscription;

      await _lockObject.synchronized(() {
        // Client can do any good or bad things in the below event handler
        if (id != null && _subscriptions.containsKey(id)) {
          subscription = _subscriptions[id];
        }
      });

      if (subscription != null) {
        SubscriptionErrorEventArgs eventArgs = SubscriptionErrorEventArgs(
          subscription,
          exception,
        );

        for (final delegate in OnSubscriptionError) {
          delegate(this, eventArgs);
        }
      }

      if (gseResponse.ErrorCode != ServiceError.ErrorMissedNotificationEvents) {
        // Client can do any good or bad things in the above event handler
        await _lockObject.synchronized(() {
          if (_subscriptions.containsKey(id)) {
            // We are no longer servicing the subscription.
            _subscriptions.remove(id);
          }
        });
      }
    }
  }

  /// <summary>
  /// Issues the general failure.
  /// </summary>
  /// <param name="gseResponse">The GetStreamingEvents response.</param>
  /* private */
  Future<void> IssueGeneralFailure(
    GetStreamingEventsResponse gseResponse,
  ) async {
    SubscriptionErrorEventArgs eventArgs = SubscriptionErrorEventArgs(
      null,
      ServiceResponseException(gseResponse),
    );

    for (final delegate in OnSubscriptionError) {
      delegate(this, eventArgs);
    }
  }

  /// <summary>
  /// Issues the notification events.
  /// </summary>
  /// <param name="gseResponse">The GetStreamingEvents response.</param>
  /* private */
  Future<void> IssueNotificationEvents(
    GetStreamingEventsResponse gseResponse,
  ) async {
    for (NotificationGroup events in gseResponse.Results.Notifications) {
      StreamingSubscription? subscription;

      await _lockObject.synchronized(() async {
        // Client can do any good or bad things in the below event handler
        if (_subscriptions.containsKey(events.SubscriptionId)) {
          subscription = _subscriptions[events.SubscriptionId];
        }
      });

      if (subscription != null) {
        NotificationEventArgs eventArgs = NotificationEventArgs(
          subscription!,
          events.Events,
        );

        for (final delegate in OnNotificationEvent) {
          delegate(this, eventArgs);
        }
      }
    }
  }

  /// <summary>
  /// Finalizes an instance of the StreamingSubscriptionConnection class.
  /// </summary>
  //        ~StreamingSubscriptionConnection()
  //        {
  //            this.Dispose(false);
  //        }

  /// <summary>
  /// Frees resources associated with this StreamingSubscriptionConnection.
  /// </summary>
  void Dispose() {
    DisposeWithFinalizer(true);
  }

  /// <summary>
  /// Performs application-defined tasks associated with freeing, releasing, or resetting unmanaged resources.
  /// </summary>
  /// <param name="suppressFinalizer">Value indicating whether to suppress the garbage collector's finalizer..</param>
  /* private */
  void DisposeWithFinalizer(bool suppressFinalizer) {
    // GC.SuppressFinalize has no Dart equivalent (there is no finalizer).
    // C# takes lockObject here; Dispose is synchronous and Dart runs it
    // without interleaving, so the state is updated atomically anyway.
    if (!_isDisposed) {
      if (_currentHangingRequest != null) {
        _currentHangingRequest = null;
      }

      // C# sets subscriptions and session to null.
      _subscriptions.clear();

      _isDisposed = true;
    }
  }

  /// <summary>
  /// Throws if disposed.
  /// </summary>
  /* private */
  void ThrowIfDisposed() {
    if (_isDisposed) {
      throw ObjectDisposedException(runtimeType.toString());
    }
  }
}
