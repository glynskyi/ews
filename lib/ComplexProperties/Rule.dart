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

import 'package:ews/ComplexProperties/ComplexProperty.dart';
import 'package:ews/ComplexProperties/RuleActions.dart';
import 'package:ews/ComplexProperties/RulePredicates.dart';
import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/EwsServiceXmlWriter.dart';
import 'package:ews/Core/EwsUtilities.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/misc/StringUtils.dart';

/// <summary>
/// Represents a rule that automatically handles incoming messages.
/// A rule consists of a set of conditions and exceptions that determine whether or
/// not a set of actions should be executed on incoming messages.
/// </summary>
class Rule extends ComplexProperty {
  /// <summary>
  /// The rule ID.
  /// </summary>
  /* private */
  String? ruleId;

  /// <summary>
  /// The rule display name.
  /// </summary>
  /* private */
  String? displayName;

  /// <summary>
  /// The rule priority.
  /// </summary>
  /* private */
  int priority;

  /// <summary>
  /// The rule status of enabled or not.
  /// </summary>
  /* private */
  bool isEnabled;

  /// <summary>
  /// The rule status of is supported or not.
  /// </summary>
  /* private */
  bool isNotSupported = false;

  /// <summary>
  /// The rule status of in error or not.
  /// </summary>
  /* private */
  bool isInError = false;

  /// <summary>
  /// The rule conditions.
  /// </summary>
  /* private */
  final RulePredicates conditions;

  /// <summary>
  /// The rule actions.
  /// </summary>
  /* private */
  final RuleActions actions;

  /// <summary>
  /// The rule exceptions.
  /// </summary>
  /* private */
  final RulePredicates exceptions;

  /// <summary>
  /// Initializes a new instance of the <see cref="Rule"/> class.
  /// </summary>
  Rule()
    //// New rule has priority as 0 by default
    : priority = 1,
      //// New rule is enabled by default
      isEnabled = true,
      conditions = RulePredicates(),
      actions = RuleActions(),
      exceptions = RulePredicates(),
      super();

  /// <summary>
  /// Gets or sets the Id of this rule.
  /// </summary>
  String? get Id => ruleId;

  set Id(String? value) {
    if (CanSetFieldValue(ruleId, value)) {
      ruleId = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets the name of this rule as it should be displayed to the user.
  /// </summary>
  String? get DisplayName => displayName;

  set DisplayName(String? value) {
    if (CanSetFieldValue(displayName, value)) {
      displayName = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets the priority of this rule, which determines its execution order.
  /// </summary>
  int get Priority => priority;

  set Priority(int value) {
    if (CanSetFieldValue(priority, value)) {
      priority = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets or sets a value indicating whether this rule is enabled.
  /// </summary>
  bool get IsEnabled => isEnabled;

  set IsEnabled(bool value) {
    if (CanSetFieldValue(isEnabled, value)) {
      isEnabled = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets a value indicating whether this rule can be modified via EWS.
  /// If IsNotSupported is true, the rule cannot be modified via EWS.
  /// </summary>
  bool get IsNotSupported => isNotSupported;

  /// <summary>
  /// Gets or sets a value indicating whether this rule has errors. A rule that is in error
  /// cannot be processed unless it is updated and the error is corrected.
  /// </summary>
  bool get IsInError => isInError;

  set IsInError(bool value) {
    if (CanSetFieldValue(isInError, value)) {
      isInError = value;
      Changed();
    }
  }

  /// <summary>
  /// Gets the conditions that determine whether or not this rule should be
  /// executed against incoming messages.
  /// </summary>
  RulePredicates get Conditions => conditions;

  /// <summary>
  /// Gets the actions that should be executed against incoming messages if the
  /// conditions evaluate as true.
  /// </summary>
  RuleActions get Actions => actions;

  /// <summary>
  /// Gets the exceptions that determine if this rule should be skipped even if
  /// its conditions evaluate to true.
  /// </summary>
  RulePredicates get Exceptions => exceptions;

  /// <summary>
  /// Tries to read element from XML.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <returns>True if element was read.</returns>
  @override
  Future<bool> TryReadElementFromXml(EwsServiceXmlReader reader) async {
    switch (reader.LocalName) {
      case XmlElementNames.DisplayName:
        displayName = await reader.ReadElementValue<String>();
        return true;
      case XmlElementNames.RuleId:
        ruleId = await reader.ReadElementValue<String>();
        return true;
      case XmlElementNames.Priority:
        priority = await reader.ReadElementValue<int>() ?? priority;
        return true;
      case XmlElementNames.IsEnabled:
        isEnabled = await reader.ReadElementValue<bool>() ?? false;
        return true;
      case XmlElementNames.IsNotSupported:
        isNotSupported = await reader.ReadElementValue<bool>() ?? false;
        return true;
      case XmlElementNames.IsInError:
        isInError = await reader.ReadElementValue<bool>() ?? false;
        return true;
      case XmlElementNames.Conditions:
        await conditions.LoadFromXml(reader, reader.LocalName);
        return true;
      case XmlElementNames.Actions:
        await actions.LoadFromXml(reader, reader.LocalName);
        return true;
      case XmlElementNames.Exceptions:
        await exceptions.LoadFromXml(reader, reader.LocalName);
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
    if (!StringUtils.IsNullOrEmpty(Id)) {
      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.RuleId,
        Id,
      );
    }
    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.DisplayName,
      DisplayName,
    );
    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.Priority,
      Priority,
    );
    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.IsEnabled,
      IsEnabled,
    );
    writer.WriteElementValueWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.IsInError,
      IsInError,
    );
    Conditions.WriteToXml(writer, XmlElementNames.Conditions);
    Exceptions.WriteToXml(writer, XmlElementNames.Exceptions);
    Actions.WriteToXml(writer, XmlElementNames.Actions);
  }

  /// <summary>
  /// Validates this instance.
  /// </summary>
  @override
  void InternalValidate() {
    super.InternalValidate();
    EwsUtilities.ValidateParam(displayName, "DisplayName");
    EwsUtilities.ValidateParam(conditions, "Conditions");
    EwsUtilities.ValidateParam(exceptions, "Exceptions");
    EwsUtilities.ValidateParam(actions, "Actions");
  }
}
