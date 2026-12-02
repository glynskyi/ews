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

import 'dart:collection';

import 'package:ews/ComplexProperties/ComplexProperty.dart';
import 'package:ews/ComplexProperties/RuleError.dart';
import 'package:ews/ComplexProperties/RuleErrorCollection.dart';
import 'package:ews/ComplexProperties/RuleOperation.dart';
import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/XmlElementNames.dart';

/// <summary>
/// Represents an error that occurred while processing a rule operation.
/// </summary>
class RuleOperationError extends ComplexProperty with IterableMixin<RuleError> {
  /// <summary>
  /// Index of the operation mapping to the error.
  /// </summary>
  /* private */
  int operationIndex = 0;

  /// <summary>
  /// RuleOperation object mapping to the error.
  /// </summary>
  /* private */
  RuleOperation? operation;

  /// <summary>
  /// RuleError Collection.
  /// </summary>
  /* private */
  RuleErrorCollection ruleErrors = RuleErrorCollection();

  /// <summary>
  /// Initializes a new instance of the <see cref="RuleOperationError"/> class.
  /// </summary>
  RuleOperationError() : super();

  /// <summary>
  /// Gets the operation that resulted in an error.
  /// </summary>
  RuleOperation? get Operation => operation;

  /// <summary>
  /// Gets the number of rule errors in the list.
  /// </summary>
  int get Count => ruleErrors.Count;

  /// <summary>
  /// Gets the rule error at the specified index.
  /// </summary>
  /// <param name="index">The index of the rule error to get.</param>
  /// <returns>The rule error at the specified index.</returns>
  RuleError operator [](int index) {
    if (index < 0 || index >= Count) {
      throw RangeError.range(index, 0, Count - 1, "index");
    }
    return ruleErrors[index];
  }

  /// <summary>
  /// Tries to read element from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <returns>True if element was read.</returns>
  @override
  Future<bool> TryReadElementFromXml(EwsServiceXmlReader reader) async {
    switch (reader.LocalName) {
      case XmlElementNames.OperationIndex:
        operationIndex = (await reader.ReadElementValue<int>())!;
        return true;
      case XmlElementNames.ValidationErrors:
        ruleErrors = RuleErrorCollection();
        await ruleErrors.LoadFromXml(reader, reader.LocalName);
        return true;
      default:
        return false;
    }
  }

  /// <summary>
  /// Set operation property by the index of a given opeation enumerator.
  /// </summary>
  /// <param name="operations">Operation enumerator.</param>
  void SetOperationByIndex(Iterable<RuleOperation> operations) {
    operation = operations.elementAt(operationIndex);
  }

  /// <summary>
  /// Gets an enumerator that iterates through the elements of the collection.
  /// </summary>
  /// <returns>An IEnumerator for the collection.</returns>
  @override
  Iterator<RuleError> get iterator => ruleErrors.iterator;
}
