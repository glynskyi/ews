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

import 'package:ews/ComplexProperties/Rule.dart' as complex_properties;
import 'package:ews/ComplexProperties/RuleOperation.dart';
import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/EwsServiceXmlWriter.dart';
import 'package:ews/Core/EwsUtilities.dart';
import 'package:ews/Core/XmlElementNames.dart';

/// <summary>
/// Represents an operation to update an existing rule.
/// </summary>
class SetRuleOperation extends RuleOperation {
  /// <summary>
  /// Inbox rule to be updated.
  /// </summary>
  /* private */
  complex_properties.Rule? rule;

  /// <summary>
  /// Initializes a new instance of the <see cref="SetRuleOperation"/> class.
  /// </summary>
  SetRuleOperation() : super();

  /// <summary>
  /// Initializes a new instance of the <see cref="SetRuleOperation"/> class.
  /// </summary>
  /// <param name="rule">The inbox rule to update.</param>
  SetRuleOperation.withRule(complex_properties.Rule this.rule) : super();

  /// <summary>
  /// Gets or sets the rule to be updated.
  /// </summary>
  complex_properties.Rule? get Rule => rule;

  set Rule(complex_properties.Rule? value) {
    if (CanSetFieldValue(rule, value)) {
      rule = value;
      Changed();
    }
  }

  /// <summary>
  /// Tries to read element from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <returns>True if element was read.</returns>
  @override
  Future<bool> TryReadElementFromXml(EwsServiceXmlReader reader) async {
    switch (reader.LocalName) {
      case XmlElementNames.Rule:
        rule = complex_properties.Rule();
        await rule!.LoadFromXml(reader, reader.LocalName);
        return true;
      default:
        return false;
    }
  }

  /// <summary>
  /// Writes elements to XML.
  /// </summary>
  /// <param name="writer">The writer.</param>
  @override
  void WriteElementsToXml(EwsServiceXmlWriter writer) {
    Rule!.WriteToXml(writer, XmlElementNames.Rule);
  }

  /// <summary>
  ///  Validates this instance.
  /// </summary>
  @override
  void InternalValidate() {
    EwsUtilities.ValidateParam(rule, "Rule");
  }

  /// <summary>
  /// Gets the Xml element name of the SetRuleOperation object.
  /// </summary>
  @override
  String get XmlElementName => XmlElementNames.SetRuleOperation;
}
