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

import 'package:ews/ComplexProperties/StringList.dart';
import 'package:ews/Core/ServiceObjects/Schemas/ItemSchema.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/ExchangeVersion.dart';
import 'package:ews/Enumerations/PropertyDefinitionFlags.dart';
import 'package:ews/Enumerations/TaskMode.dart';
import 'package:ews/Enumerations/TaskStatus.dart';
import 'package:ews/PropertyDefinitions/BoolPropertyDefinition.dart';
import 'package:ews/PropertyDefinitions/ComplexPropertyDefinition.dart';
import 'package:ews/PropertyDefinitions/DateTimePropertyDefinition.dart';
import 'package:ews/PropertyDefinitions/DoublePropertyDefinition.dart';
import 'package:ews/PropertyDefinitions/GenericPropertyDefinition.dart';
import 'package:ews/PropertyDefinitions/IntPropertyDefinition.dart';
import 'package:ews/PropertyDefinitions/PropertyDefinition.dart';
import 'package:ews/PropertyDefinitions/RecurrencePropertyDefinition.dart';
import 'package:ews/PropertyDefinitions/StringPropertyDefinition.dart';
import 'package:ews/PropertyDefinitions/TaskDelegationStatePropertyDefinition.dart';

/// <summary>
/// Field URIs for tasks.
/// </summary>
class _TaskSchemaFieldUris {
  static const String ActualWork = "task:ActualWork";
  static const String AssignedTime = "task:AssignedTime";
  static const String BillingInformation = "task:BillingInformation";
  static const String ChangeCount = "task:ChangeCount";
  static const String Companies = "task:Companies";
  static const String CompleteDate = "task:CompleteDate";
  static const String Contacts = "task:Contacts";
  static const String DelegationState = "task:DelegationState";
  static const String Delegator = "task:Delegator";
  static const String DueDate = "task:DueDate";
  static const String IsAssignmentEditable = "task:IsAssignmentEditable";
  static const String IsComplete = "task:IsComplete";
  static const String IsRecurring = "task:IsRecurring";
  static const String IsTeamTask = "task:IsTeamTask";
  static const String Mileage = "task:Mileage";
  static const String Owner = "task:Owner";
  static const String PercentComplete = "task:PercentComplete";
  static const String Recurrence = "task:Recurrence";
  static const String StartDate = "task:StartDate";
  static const String Status = "task:Status";
  static const String StatusDescription = "task:StatusDescription";
  static const String TotalWork = "task:TotalWork";
}

/// <summary>
/// Represents the schema for task items.
/// </summary>
//    [Schema]
class TaskSchema extends ItemSchema {
  /// <summary>
  /// Defines the ActualWork property.
  /// </summary>
  static PropertyDefinition ActualWork =
      IntPropertyDefinition.withFlagsAndNullable(
        XmlElementNames.ActualWork,
        _TaskSchemaFieldUris.ActualWork,
        [
          PropertyDefinitionFlags.CanSet,
          PropertyDefinitionFlags.CanUpdate,
          PropertyDefinitionFlags.CanDelete,
          PropertyDefinitionFlags.CanFind,
        ],
        ExchangeVersion.Exchange2007_SP1,
        true,
      ); // isNullable

  /// <summary>
  /// Defines the AssignedTime property.
  /// </summary>
  static PropertyDefinition AssignedTime =
      DateTimePropertyDefinition.withUriAndFlagsANdNullable(
        XmlElementNames.AssignedTime,
        _TaskSchemaFieldUris.AssignedTime,
        [PropertyDefinitionFlags.CanFind],
        ExchangeVersion.Exchange2007_SP1,
        true,
      ); // isNullable

  /// <summary>
  /// Defines the BillingInformation property.
  /// </summary>
  static PropertyDefinition BillingInformation = StringPropertyDefinition(
    XmlElementNames.BillingInformation,
    _TaskSchemaFieldUris.BillingInformation,
    [
      PropertyDefinitionFlags.CanSet,
      PropertyDefinitionFlags.CanUpdate,
      PropertyDefinitionFlags.CanDelete,
      PropertyDefinitionFlags.CanFind,
    ],
    ExchangeVersion.Exchange2007_SP1,
  );

  /// <summary>
  /// Defines the ChangeCount property.
  /// </summary>
  static PropertyDefinition ChangeCount = IntPropertyDefinition.withUriAndFlags(
    XmlElementNames.ChangeCount,
    _TaskSchemaFieldUris.ChangeCount,
    [PropertyDefinitionFlags.CanFind],
    ExchangeVersion.Exchange2007_SP1,
  );

  /// <summary>
  /// Defines the Companies property.
  /// </summary>
  static PropertyDefinition Companies =
      ComplexPropertyDefinition<StringList>.withUriAndFlags(
        XmlElementNames.Companies,
        _TaskSchemaFieldUris.Companies,
        [
          PropertyDefinitionFlags.AutoInstantiateOnRead,
          PropertyDefinitionFlags.CanSet,
          PropertyDefinitionFlags.CanUpdate,
          PropertyDefinitionFlags.CanDelete,
          PropertyDefinitionFlags.CanFind,
        ],
        ExchangeVersion.Exchange2007_SP1,
        () {
          return StringList();
        },
      );

  /// <summary>
  /// Defines the CompleteDate property.
  /// </summary>
  static PropertyDefinition CompleteDate =
      DateTimePropertyDefinition.withUriAndFlagsANdNullable(
        XmlElementNames.CompleteDate,
        _TaskSchemaFieldUris.CompleteDate,
        [
          PropertyDefinitionFlags.CanSet,
          PropertyDefinitionFlags.CanUpdate,
          PropertyDefinitionFlags.CanDelete,
          PropertyDefinitionFlags.CanFind,
        ],
        ExchangeVersion.Exchange2007_SP1,
        true,
      ); // isNullable

  /// <summary>
  /// Defines the Contacts property.
  /// </summary>
  static PropertyDefinition Contacts =
      ComplexPropertyDefinition<StringList>.withUriAndFlags(
        XmlElementNames.Contacts,
        _TaskSchemaFieldUris.Contacts,
        [
          PropertyDefinitionFlags.AutoInstantiateOnRead,
          PropertyDefinitionFlags.CanSet,
          PropertyDefinitionFlags.CanUpdate,
          PropertyDefinitionFlags.CanDelete,
          PropertyDefinitionFlags.CanFind,
        ],
        ExchangeVersion.Exchange2007_SP1,
        () {
          return StringList();
        },
      );

  /// <summary>
  /// Defines the DelegationState property.
  /// </summary>
  static PropertyDefinition DelegationState =
      TaskDelegationStatePropertyDefinition(
        XmlElementNames.DelegationState,
        _TaskSchemaFieldUris.DelegationState,
        [PropertyDefinitionFlags.CanFind],
        ExchangeVersion.Exchange2007_SP1,
      );

  /// <summary>
  /// Defines the Delegator property.
  /// </summary>
  static PropertyDefinition Delegator = StringPropertyDefinition(
    XmlElementNames.Delegator,
    _TaskSchemaFieldUris.Delegator,
    [PropertyDefinitionFlags.CanFind],
    ExchangeVersion.Exchange2007_SP1,
  );

  /// <summary>
  /// Defines the DueDate property.
  /// </summary>
  static PropertyDefinition DueDate =
      DateTimePropertyDefinition.withUriAndFlagsANdNullable(
        XmlElementNames.DueDate,
        _TaskSchemaFieldUris.DueDate,
        [
          PropertyDefinitionFlags.CanSet,
          PropertyDefinitionFlags.CanUpdate,
          PropertyDefinitionFlags.CanDelete,
          PropertyDefinitionFlags.CanFind,
        ],
        ExchangeVersion.Exchange2007_SP1,
        true,
      ); // isNullable

  // TODO : This is the worst possible name for that property

  /// <summary>
  /// Defines the Mode property.
  /// </summary>
  static PropertyDefinition Mode =
      GenericPropertyDefinition<TaskMode>.withUriAndFlags(
        XmlElementNames.IsAssignmentEditable,
        _TaskSchemaFieldUris.IsAssignmentEditable,
        [PropertyDefinitionFlags.CanFind],
        ExchangeVersion.Exchange2007_SP1,
      );

  /// <summary>
  /// Defines the IsComplete property.
  /// </summary>
  static PropertyDefinition IsComplete = BoolPropertyDefinition.withUriAndFlags(
    XmlElementNames.IsComplete,
    _TaskSchemaFieldUris.IsComplete,
    [PropertyDefinitionFlags.CanFind],
    ExchangeVersion.Exchange2007_SP1,
  );

  /// <summary>
  /// Defines the IsRecurring property.
  /// </summary>
  static PropertyDefinition IsRecurring =
      BoolPropertyDefinition.withUriAndFlags(
        XmlElementNames.IsRecurring,
        _TaskSchemaFieldUris.IsRecurring,
        [PropertyDefinitionFlags.CanFind],
        ExchangeVersion.Exchange2007_SP1,
      );

  /// <summary>
  /// Defines the IsTeamTask property.
  /// </summary>
  static PropertyDefinition IsTeamTask = BoolPropertyDefinition.withUriAndFlags(
    XmlElementNames.IsTeamTask,
    _TaskSchemaFieldUris.IsTeamTask,
    [PropertyDefinitionFlags.CanFind],
    ExchangeVersion.Exchange2007_SP1,
  );

  /// <summary>
  /// Defines the Mileage property.
  /// </summary>
  static PropertyDefinition Mileage = StringPropertyDefinition(
    XmlElementNames.Mileage,
    _TaskSchemaFieldUris.Mileage,
    [
      PropertyDefinitionFlags.CanSet,
      PropertyDefinitionFlags.CanUpdate,
      PropertyDefinitionFlags.CanDelete,
      PropertyDefinitionFlags.CanFind,
    ],
    ExchangeVersion.Exchange2007_SP1,
  );

  /// <summary>
  /// Defines the Owner property.
  /// </summary>
  static PropertyDefinition Owner = StringPropertyDefinition(
    XmlElementNames.Owner,
    _TaskSchemaFieldUris.Owner,
    [PropertyDefinitionFlags.CanFind],
    ExchangeVersion.Exchange2007_SP1,
  );

  /// <summary>
  /// Defines the PercentComplete property.
  /// </summary>
  static PropertyDefinition PercentComplete = DoublePropertyDefinition(
    XmlElementNames.PercentComplete,
    _TaskSchemaFieldUris.PercentComplete,
    [
      PropertyDefinitionFlags.CanSet,
      PropertyDefinitionFlags.CanUpdate,
      PropertyDefinitionFlags.CanFind,
    ],
    ExchangeVersion.Exchange2007_SP1,
  );

  /// <summary>
  /// Defines the Recurrence property.
  /// </summary>
  static PropertyDefinition Recurrence = RecurrencePropertyDefinition(
    XmlElementNames.Recurrence,
    _TaskSchemaFieldUris.Recurrence,
    [
      PropertyDefinitionFlags.CanSet,
      PropertyDefinitionFlags.CanUpdate,
      PropertyDefinitionFlags.CanDelete,
    ],
    ExchangeVersion.Exchange2007_SP1,
  );

  /// <summary>
  /// Defines the StartDate property.
  /// </summary>
  static PropertyDefinition StartDate =
      DateTimePropertyDefinition.withUriAndFlagsANdNullable(
        XmlElementNames.StartDate,
        _TaskSchemaFieldUris.StartDate,
        [
          PropertyDefinitionFlags.CanSet,
          PropertyDefinitionFlags.CanUpdate,
          PropertyDefinitionFlags.CanDelete,
          PropertyDefinitionFlags.CanFind,
        ],
        ExchangeVersion.Exchange2007_SP1,
        true,
      ); // isNullable

  /// <summary>
  /// Defines the Status property.
  /// </summary>
  static PropertyDefinition Status =
      GenericPropertyDefinition<TaskStatus>.withUriAndFlags(
        XmlElementNames.Status,
        _TaskSchemaFieldUris.Status,
        [
          PropertyDefinitionFlags.CanSet,
          PropertyDefinitionFlags.CanUpdate,
          PropertyDefinitionFlags.CanFind,
        ],
        ExchangeVersion.Exchange2007_SP1,
      );

  /// <summary>
  /// Defines the StatusDescription property.
  /// </summary>
  static PropertyDefinition StatusDescription = StringPropertyDefinition(
    XmlElementNames.StatusDescription,
    _TaskSchemaFieldUris.StatusDescription,
    [PropertyDefinitionFlags.CanFind],
    ExchangeVersion.Exchange2007_SP1,
  );

  /// <summary>
  /// Defines the TotalWork property.
  /// </summary>
  static PropertyDefinition TotalWork =
      IntPropertyDefinition.withFlagsAndNullable(
        XmlElementNames.TotalWork,
        _TaskSchemaFieldUris.TotalWork,
        [
          PropertyDefinitionFlags.CanSet,
          PropertyDefinitionFlags.CanUpdate,
          PropertyDefinitionFlags.CanDelete,
          PropertyDefinitionFlags.CanFind,
        ],
        ExchangeVersion.Exchange2007_SP1,
        true,
      ); // isNullable

  // This must be declared after the property definitions
  static TaskSchema Instance = TaskSchema();

  /// <summary>
  /// Registers properties.
  /// </summary>
  /// <remarks>
  /// IMPORTANT NOTE: PROPERTIES MUST BE REGISTERED IN SCHEMA ORDER (i.e. the same order as they are defined in types.xsd)
  /// </remarks>
  @override
  void RegisterProperties() {
    super.RegisterProperties();

    RegisterProperty(ActualWork);
    RegisterProperty(AssignedTime);
    RegisterProperty(BillingInformation);
    RegisterProperty(ChangeCount);
    RegisterProperty(Companies);
    RegisterProperty(CompleteDate);
    RegisterProperty(Contacts);
    RegisterProperty(DelegationState);
    RegisterProperty(Delegator);
    RegisterProperty(DueDate);
    RegisterProperty(Mode);
    RegisterProperty(IsComplete);
    RegisterProperty(IsRecurring);
    RegisterProperty(IsTeamTask);
    RegisterProperty(Mileage);
    RegisterProperty(Owner);
    RegisterProperty(PercentComplete);
    RegisterProperty(Recurrence);
    RegisterProperty(StartDate);
    RegisterProperty(Status);
    RegisterProperty(StatusDescription);
    RegisterProperty(TotalWork);
  }

  //        /// <summary>
  //        /// Initializes a new instance of the <see cref="TaskSchema"/> class.
  //        /// </summary>
  //        TaskSchema(): super()
  //        {
  //        }
}
