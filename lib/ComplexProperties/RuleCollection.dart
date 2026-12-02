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
import 'package:ews/ComplexProperties/Rule.dart';
import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';

/// <summary>
/// Represents a collection of rules.
/// </summary>
class RuleCollection extends ComplexProperty with IterableMixin<Rule> {
  /// <summary>
  /// The OutlookRuleBlobExists flag.
  /// </summary>
  /* private */
  bool outlookRuleBlobExists = false;

  /// <summary>
  /// The rules in the rule collection.
  /// </summary>
  /* private */
  final List<Rule> rules = <Rule>[];

  /// <summary>
  /// Initializes a new instance of the <see cref="RuleCollection"/> class.
  /// </summary>
  RuleCollection() : super();

  /// <summary>
  /// Gets a value indicating whether an Outlook rule blob exists in the user's
  /// mailbox. To update rules with EWS when the Outlook rule blob exists, call
  /// SetInboxRules passing true as the value of the removeOutlookBlob parameter.
  /// </summary>
  bool get OutlookRuleBlobExists => outlookRuleBlobExists;

  set OutlookRuleBlobExists(bool value) => outlookRuleBlobExists = value;

  /// <summary>
  /// Gets the number of rules in this collection.
  /// </summary>
  int get Count => rules.length;

  /// <summary>
  /// Gets the rule at the specified index in the collection.
  /// </summary>
  /// <param name="index">The index of the rule to get.</param>
  /// <returns>The rule at the specified index.</returns>
  Rule operator [](int index) {
    if (index < 0 || index >= rules.length) {
      throw RangeError.range(index, 0, rules.length - 1, "Index");
    }
    return rules[index];
  }

  /// <summary>
  /// Tries to read element from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <returns>True if element was read.</returns>
  @override
  Future<bool> TryReadElementFromXml(EwsServiceXmlReader reader) async {
    if (reader.IsStartElementWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.Rule,
    )) {
      Rule rule = Rule();
      await rule.LoadFromXml(reader, XmlElementNames.Rule);
      rules.add(rule);
      return true;
    } else {
      return false;
    }
  }

  /// <summary>
  /// Get an enumerator for the collection
  /// </summary>
  /// <returns>Enumerator</returns>
  @override
  Iterator<Rule> get iterator => rules.iterator;
}
