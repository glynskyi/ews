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

import 'package:ews/ComplexProperties/RuleOperation.dart';
import 'package:ews/ComplexProperties/RuleOperationError.dart';
import 'package:ews/ComplexProperties/RuleOperationErrorCollection.dart';
import 'package:ews/Core/Responses/ServiceResponse.dart' as responses;
import 'package:ews/Core/Responses/UpdateInboxRulesResponse.dart';
import 'package:ews/Enumerations/ServiceError.dart';
import 'package:ews/Exceptions/ServiceRemoteException.dart';

/// <summary>
/// Represents an exception thrown when an error occurs as a result of calling
/// the UpdateInboxRules operation.
/// </summary>
//    [Serializable]
class UpdateInboxRulesException extends ServiceRemoteException {
  /// <summary>
  /// ServiceResponse when service operation failed remotely.
  /// </summary>
  /* private */
  final responses.ServiceResponse serviceResponse;

  /// <summary>
  /// Rule operation error collection.
  /// </summary>
  /* private */
  final RuleOperationErrorCollection errors;

  /// <summary>
  /// Initializes a new instance of the <see cref="UpdateInboxRulesException"/> class.
  /// </summary>
  /// <param name="serviceResponse">The rule operation service response.</param>
  /// <param name="ruleOperations">The original operations.</param>
  UpdateInboxRulesException(
    UpdateInboxRulesResponse serviceResponse,
    Iterable<RuleOperation> ruleOperations,
  ) : serviceResponse = serviceResponse,
      errors = serviceResponse.Errors,
      super() {
    for (RuleOperationError error in errors) {
      error.SetOperationByIndex(ruleOperations);
    }
  }

  /// <summary>
  /// Initializes a new instance of the <see cref="T:Microsoft.Exchange.WebServices.Data.UpdateInboxRulesException"/> class with serialized data.
  /// </summary>
  /// <param name="info">The object that holds the serialized object data.</param>
  /// <param name="context">The contextual information about the source or destination.</param>
  //		/* private */ UpdateInboxRulesException(SerializationInfo info, StreamingContext context)
  //			: super(info, context)
  //		{
  //			this.serviceResponse = (ServiceResponse)info.GetValue("ServiceResponse", typeof(ServiceResponse));
  //			this.errors = (RuleOperationErrorCollection)info.GetValue("Errors", typeof(RuleOperationErrorCollection));
  //		}

  /// <summary>
  /// Gets the ServiceResponse for the exception.
  /// </summary>
  responses.ServiceResponse get ServiceResponse => serviceResponse;

  /// <summary>
  /// Gets the rule operation error collection.
  /// </summary>
  RuleOperationErrorCollection get Errors => errors;

  /// <summary>
  /// Gets the rule operation error code.
  /// </summary>
  ServiceError? get ErrorCode => serviceResponse.ErrorCode;

  /// <summary>
  /// Gets the rule operation error message.
  /// </summary>
  String? get ErrorMessage => serviceResponse.ErrorMessage;

  @override
  String toString() {
    return 'UpdateInboxRulesException{errorCode: $ErrorCode, errorMessage: $ErrorMessage, errors: ${errors.Count}}';
  }
}
