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

import 'package:ews/ComplexProperties/ConversationId.dart';
import 'package:ews/ComplexProperties/ItemIdCollection.dart';
import 'package:ews/ComplexProperties/StringList.dart';
import 'package:ews/Core/ServiceObjects/Schemas/ServiceObjectSchema.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/ConversationFlagStatus.dart';
import 'package:ews/Enumerations/ExchangeVersion.dart';
import 'package:ews/Enumerations/IconIndex.dart' as enumerations;
import 'package:ews/Enumerations/Importance.dart' as enumerations;
import 'package:ews/Enumerations/PropertyDefinitionFlags.dart';
import 'package:ews/PropertyDefinitions/BoolPropertyDefinition.dart';
import 'package:ews/PropertyDefinitions/ByteArrayPropertyDefinition.dart';
import 'package:ews/PropertyDefinitions/ComplexPropertyDefinition.dart';
import 'package:ews/PropertyDefinitions/DateTimePropertyDefinition.dart';
import 'package:ews/PropertyDefinitions/GenericPropertyDefinition.dart';
import 'package:ews/PropertyDefinitions/IntPropertyDefinition.dart';
import 'package:ews/PropertyDefinitions/PropertyDefinition.dart';
import 'package:ews/PropertyDefinitions/StringPropertyDefinition.dart';

/// <summary>
/// Field URIs for Item.
/// </summary>
class _ConversationSchemaFieldUris {
  static const String ConversationId = "conversation:ConversationId";
  static const String ConversationTopic = "conversation:ConversationTopic";
  static const String UniqueRecipients = "conversation:UniqueRecipients";
  static const String GlobalUniqueRecipients =
      "conversation:GlobalUniqueRecipients";
  static const String UniqueUnreadSenders = "conversation:UniqueUnreadSenders";
  static const String GlobalUniqueUnreadSenders =
      "conversation:GlobalUniqueUnreadSenders";
  static const String UniqueSenders = "conversation:UniqueSenders";
  static const String GlobalUniqueSenders = "conversation:GlobalUniqueSenders";
  static const String LastDeliveryTime = "conversation:LastDeliveryTime";
  static const String GlobalLastDeliveryTime =
      "conversation:GlobalLastDeliveryTime";
  static const String Categories = "conversation:Categories";
  static const String GlobalCategories = "conversation:GlobalCategories";
  static const String FlagStatus = "conversation:FlagStatus";
  static const String GlobalFlagStatus = "conversation:GlobalFlagStatus";
  static const String HasAttachments = "conversation:HasAttachments";
  static const String GlobalHasAttachments =
      "conversation:GlobalHasAttachments";
  static const String MessageCount = "conversation:MessageCount";
  static const String GlobalMessageCount = "conversation:GlobalMessageCount";
  static const String UnreadCount = "conversation:UnreadCount";
  static const String GlobalUnreadCount = "conversation:GlobalUnreadCount";
  static const String Size = "conversation:Size";
  static const String GlobalSize = "conversation:GlobalSize";
  static const String ItemClasses = "conversation:ItemClasses";
  static const String GlobalItemClasses = "conversation:GlobalItemClasses";
  static const String Importance = "conversation:Importance";
  static const String GlobalImportance = "conversation:GlobalImportance";
  static const String ItemIds = "conversation:ItemIds";
  static const String GlobalItemIds = "conversation:GlobalItemIds";
  static const String LastModifiedTime = "conversation:LastModifiedTime";
  static const String InstanceKey = "conversation:InstanceKey";
  static const String Preview = "conversation:Preview";
  static const String IconIndex = "conversation:IconIndex";
  static const String GlobalIconIndex = "conversation:GlobalIconIndex";
  static const String DraftItemIds = "conversation:DraftItemIds";
  static const String HasIrm = "conversation:HasIrm";
  static const String GlobalHasIrm = "conversation:GlobalHasIrm";
}

/// <summary>
/// Represents the schema for Conversation.
/// </summary>
//    [Schema]
class ConversationSchema extends ServiceObjectSchema {
  /// <summary>
  /// Defines the Id property.
  /// </summary>
  static PropertyDefinition Id =
      ComplexPropertyDefinition<ConversationId>.withUriAndFlags(
        XmlElementNames.ConversationId,
        _ConversationSchemaFieldUris.ConversationId,
        [PropertyDefinitionFlags.CanFind],
        ExchangeVersion.Exchange2010_SP1,
        () {
          return ConversationId();
        },
      );

  /// <summary>
  /// Defines the Topic property.
  /// </summary>
  static PropertyDefinition Topic = StringPropertyDefinition(
    XmlElementNames.ConversationTopic,
    _ConversationSchemaFieldUris.ConversationTopic,
    [PropertyDefinitionFlags.CanFind],
    ExchangeVersion.Exchange2010_SP1,
  );

  /// <summary>
  /// Defines the UniqueRecipients property.
  /// </summary>
  static PropertyDefinition UniqueRecipients =
      ComplexPropertyDefinition<StringList>.withUriAndFlags(
        XmlElementNames.UniqueRecipients,
        _ConversationSchemaFieldUris.UniqueRecipients,
        [PropertyDefinitionFlags.CanFind],
        ExchangeVersion.Exchange2010_SP1,
        () {
          return StringList();
        },
      );

  /// <summary>
  /// Defines the GlobalUniqueRecipients property.
  /// </summary>
  static PropertyDefinition GlobalUniqueRecipients =
      ComplexPropertyDefinition<StringList>.withUriAndFlags(
        XmlElementNames.GlobalUniqueRecipients,
        _ConversationSchemaFieldUris.GlobalUniqueRecipients,
        [PropertyDefinitionFlags.CanFind],
        ExchangeVersion.Exchange2010_SP1,
        () {
          return StringList();
        },
      );

  /// <summary>
  /// Defines the UniqueUnreadSenders property.
  /// </summary>
  static PropertyDefinition UniqueUnreadSenders =
      ComplexPropertyDefinition<StringList>.withUriAndFlags(
        XmlElementNames.UniqueUnreadSenders,
        _ConversationSchemaFieldUris.UniqueUnreadSenders,
        [PropertyDefinitionFlags.CanFind],
        ExchangeVersion.Exchange2010_SP1,
        () {
          return StringList();
        },
      );

  /// <summary>
  /// Defines the GlobalUniqueUnreadSenders property.
  /// </summary>
  static PropertyDefinition GlobalUniqueUnreadSenders =
      ComplexPropertyDefinition<StringList>.withUriAndFlags(
        XmlElementNames.GlobalUniqueUnreadSenders,
        _ConversationSchemaFieldUris.GlobalUniqueUnreadSenders,
        [PropertyDefinitionFlags.CanFind],
        ExchangeVersion.Exchange2010_SP1,
        () {
          return StringList();
        },
      );

  /// <summary>
  /// Defines the UniqueSenders property.
  /// </summary>
  static PropertyDefinition UniqueSenders =
      ComplexPropertyDefinition<StringList>.withUriAndFlags(
        XmlElementNames.UniqueSenders,
        _ConversationSchemaFieldUris.UniqueSenders,
        [PropertyDefinitionFlags.CanFind],
        ExchangeVersion.Exchange2010_SP1,
        () {
          return StringList();
        },
      );

  /// <summary>
  /// Defines the GlobalUniqueSenders property.
  /// </summary>
  static PropertyDefinition GlobalUniqueSenders =
      ComplexPropertyDefinition<StringList>.withUriAndFlags(
        XmlElementNames.GlobalUniqueSenders,
        _ConversationSchemaFieldUris.GlobalUniqueSenders,
        [PropertyDefinitionFlags.CanFind],
        ExchangeVersion.Exchange2010_SP1,
        () {
          return StringList();
        },
      );

  /// <summary>
  /// Defines the LastDeliveryTime property.
  /// </summary>
  static PropertyDefinition LastDeliveryTime =
      DateTimePropertyDefinition.withUriAndFlags(
        XmlElementNames.LastDeliveryTime,
        _ConversationSchemaFieldUris.LastDeliveryTime,
        [PropertyDefinitionFlags.CanFind],
        ExchangeVersion.Exchange2010_SP1,
      );

  /// <summary>
  /// Defines the GlobalLastDeliveryTime property.
  /// </summary>
  static PropertyDefinition GlobalLastDeliveryTime =
      DateTimePropertyDefinition.withUriAndFlags(
        XmlElementNames.GlobalLastDeliveryTime,
        _ConversationSchemaFieldUris.GlobalLastDeliveryTime,
        [PropertyDefinitionFlags.CanFind],
        ExchangeVersion.Exchange2010_SP1,
      );

  /// <summary>
  /// Defines the Categories property.
  /// </summary>
  static PropertyDefinition Categories =
      ComplexPropertyDefinition<StringList>.withUriAndFlags(
        XmlElementNames.Categories,
        _ConversationSchemaFieldUris.Categories,
        [PropertyDefinitionFlags.CanFind],
        ExchangeVersion.Exchange2010_SP1,
        () {
          return StringList();
        },
      );

  /// <summary>
  /// Defines the GlobalCategories property.
  /// </summary>
  static PropertyDefinition GlobalCategories =
      ComplexPropertyDefinition<StringList>.withUriAndFlags(
        XmlElementNames.GlobalCategories,
        _ConversationSchemaFieldUris.GlobalCategories,
        [PropertyDefinitionFlags.CanFind],
        ExchangeVersion.Exchange2010_SP1,
        () {
          return StringList();
        },
      );

  /// <summary>
  /// Defines the FlagStatus property.
  /// </summary>
  static PropertyDefinition FlagStatus =
      GenericPropertyDefinition<ConversationFlagStatus>.withUriAndFlags(
        XmlElementNames.FlagStatus,
        _ConversationSchemaFieldUris.FlagStatus,
        [PropertyDefinitionFlags.CanFind],
        ExchangeVersion.Exchange2010_SP1,
      );

  /// <summary>
  /// Defines the GlobalFlagStatus property.
  /// </summary>
  static PropertyDefinition GlobalFlagStatus =
      GenericPropertyDefinition<ConversationFlagStatus>.withUriAndFlags(
        XmlElementNames.GlobalFlagStatus,
        _ConversationSchemaFieldUris.GlobalFlagStatus,
        [PropertyDefinitionFlags.CanFind],
        ExchangeVersion.Exchange2010_SP1,
      );

  /// <summary>
  /// Defines the HasAttachments property.
  /// </summary>
  static PropertyDefinition HasAttachments =
      BoolPropertyDefinition.withUriAndFlags(
        XmlElementNames.HasAttachments,
        _ConversationSchemaFieldUris.HasAttachments,
        [PropertyDefinitionFlags.CanFind],
        ExchangeVersion.Exchange2010_SP1,
      );

  /// <summary>
  /// Defines the GlobalHasAttachments property.
  /// </summary>
  static PropertyDefinition GlobalHasAttachments =
      BoolPropertyDefinition.withUriAndFlags(
        XmlElementNames.GlobalHasAttachments,
        _ConversationSchemaFieldUris.GlobalHasAttachments,
        [PropertyDefinitionFlags.CanFind],
        ExchangeVersion.Exchange2010_SP1,
      );

  /// <summary>
  /// Defines the MessageCount property.
  /// </summary>
  static PropertyDefinition MessageCount =
      IntPropertyDefinition.withUriAndFlags(
        XmlElementNames.MessageCount,
        _ConversationSchemaFieldUris.MessageCount,
        [PropertyDefinitionFlags.CanFind],
        ExchangeVersion.Exchange2010_SP1,
      );

  /// <summary>
  /// Defines the GlobalMessageCount property.
  /// </summary>
  static PropertyDefinition GlobalMessageCount =
      IntPropertyDefinition.withUriAndFlags(
        XmlElementNames.GlobalMessageCount,
        _ConversationSchemaFieldUris.GlobalMessageCount,
        [PropertyDefinitionFlags.CanFind],
        ExchangeVersion.Exchange2010_SP1,
      );

  /// <summary>
  /// Defines the UnreadCount property.
  /// </summary>
  static PropertyDefinition UnreadCount = IntPropertyDefinition.withUriAndFlags(
    XmlElementNames.UnreadCount,
    _ConversationSchemaFieldUris.UnreadCount,
    [PropertyDefinitionFlags.CanFind],
    ExchangeVersion.Exchange2010_SP1,
  );

  /// <summary>
  /// Defines the GlobalUnreadCount property.
  /// </summary>
  static PropertyDefinition GlobalUnreadCount =
      IntPropertyDefinition.withUriAndFlags(
        XmlElementNames.GlobalUnreadCount,
        _ConversationSchemaFieldUris.GlobalUnreadCount,
        [PropertyDefinitionFlags.CanFind],
        ExchangeVersion.Exchange2010_SP1,
      );

  /// <summary>
  /// Defines the Size property.
  /// </summary>
  static PropertyDefinition Size = IntPropertyDefinition.withUriAndFlags(
    XmlElementNames.Size,
    _ConversationSchemaFieldUris.Size,
    [PropertyDefinitionFlags.CanFind],
    ExchangeVersion.Exchange2010_SP1,
  );

  /// <summary>
  /// Defines the GlobalSize property.
  /// </summary>
  static PropertyDefinition GlobalSize = IntPropertyDefinition.withUriAndFlags(
    XmlElementNames.GlobalSize,
    _ConversationSchemaFieldUris.GlobalSize,
    [PropertyDefinitionFlags.CanFind],
    ExchangeVersion.Exchange2010_SP1,
  );

  /// <summary>
  /// Defines the ItemClasses property.
  /// </summary>
  static PropertyDefinition ItemClasses =
      ComplexPropertyDefinition<StringList>.withUriAndFlags(
        XmlElementNames.ItemClasses,
        _ConversationSchemaFieldUris.ItemClasses,
        [PropertyDefinitionFlags.CanFind],
        ExchangeVersion.Exchange2010_SP1,
        () {
          return StringList.fromElementName(XmlElementNames.ItemClass);
        },
      );

  /// <summary>
  /// Defines the GlobalItemClasses property.
  /// </summary>
  static PropertyDefinition GlobalItemClasses =
      ComplexPropertyDefinition<StringList>.withUriAndFlags(
        XmlElementNames.GlobalItemClasses,
        _ConversationSchemaFieldUris.GlobalItemClasses,
        [PropertyDefinitionFlags.CanFind],
        ExchangeVersion.Exchange2010_SP1,
        () {
          return StringList.fromElementName(XmlElementNames.ItemClass);
        },
      );

  /// <summary>
  /// Defines the Importance property.
  /// </summary>
  static PropertyDefinition Importance =
      GenericPropertyDefinition<enumerations.Importance>.withUriAndFlags(
        XmlElementNames.Importance,
        _ConversationSchemaFieldUris.Importance,
        [PropertyDefinitionFlags.CanFind],
        ExchangeVersion.Exchange2010_SP1,
      );

  /// <summary>
  /// Defines the GlobalImportance property.
  /// </summary>
  static PropertyDefinition GlobalImportance =
      GenericPropertyDefinition<enumerations.Importance>.withUriAndFlags(
        XmlElementNames.GlobalImportance,
        _ConversationSchemaFieldUris.GlobalImportance,
        [PropertyDefinitionFlags.CanFind],
        ExchangeVersion.Exchange2010_SP1,
      );

  /// <summary>
  /// Defines the ItemIds property.
  /// </summary>
  static PropertyDefinition ItemIds =
      ComplexPropertyDefinition<ItemIdCollection>.withUriAndFlags(
        XmlElementNames.ItemIds,
        _ConversationSchemaFieldUris.ItemIds,
        [PropertyDefinitionFlags.CanFind],
        ExchangeVersion.Exchange2010_SP1,
        () {
          return ItemIdCollection();
        },
      );

  /// <summary>
  /// Defines the GlobalItemIds property.
  /// </summary>
  static PropertyDefinition GlobalItemIds =
      ComplexPropertyDefinition<ItemIdCollection>.withUriAndFlags(
        XmlElementNames.GlobalItemIds,
        _ConversationSchemaFieldUris.GlobalItemIds,
        [PropertyDefinitionFlags.CanFind],
        ExchangeVersion.Exchange2010_SP1,
        () {
          return ItemIdCollection();
        },
      );

  /// <summary>
  /// Defines the LastModifiedTime property.
  /// </summary>
  static PropertyDefinition LastModifiedTime =
      DateTimePropertyDefinition.withUriAndFlags(
        XmlElementNames.LastModifiedTime,
        _ConversationSchemaFieldUris.LastModifiedTime,
        [PropertyDefinitionFlags.CanFind],
        ExchangeVersion.Exchange2013,
      );

  /// <summary>
  /// Defines the InstanceKey property.
  /// </summary>
  static PropertyDefinition InstanceKey = ByteArrayPropertyDefinition(
    XmlElementNames.InstanceKey,
    _ConversationSchemaFieldUris.InstanceKey,
    [PropertyDefinitionFlags.CanFind],
    ExchangeVersion.Exchange2013,
  );

  /// <summary>
  /// Defines the Preview property.
  /// </summary>
  static PropertyDefinition Preview = StringPropertyDefinition(
    XmlElementNames.Preview,
    _ConversationSchemaFieldUris.Preview,
    [PropertyDefinitionFlags.CanFind],
    ExchangeVersion.Exchange2013,
  );

  /// <summary>
  /// Defines the IconIndex property.
  /// </summary>
  static PropertyDefinition IconIndex =
      GenericPropertyDefinition<enumerations.IconIndex>.withUriAndFlags(
        XmlElementNames.IconIndex,
        _ConversationSchemaFieldUris.IconIndex,
        [PropertyDefinitionFlags.CanFind],
        ExchangeVersion.Exchange2013,
      );

  /// <summary>
  /// Defines the GlobalIconIndex property.
  /// </summary>
  static PropertyDefinition GlobalIconIndex =
      GenericPropertyDefinition<enumerations.IconIndex>.withUriAndFlags(
        XmlElementNames.GlobalIconIndex,
        _ConversationSchemaFieldUris.GlobalIconIndex,
        [PropertyDefinitionFlags.CanFind],
        ExchangeVersion.Exchange2013,
      );

  /// <summary>
  /// Defines the DraftItemIds property.
  /// </summary>
  static PropertyDefinition DraftItemIds =
      ComplexPropertyDefinition<ItemIdCollection>.withUriAndFlags(
        XmlElementNames.DraftItemIds,
        _ConversationSchemaFieldUris.DraftItemIds,
        [PropertyDefinitionFlags.CanFind],
        ExchangeVersion.Exchange2013,
        () {
          return ItemIdCollection();
        },
      );

  /// <summary>
  /// Defines the HasIrm property.
  /// </summary>
  static PropertyDefinition HasIrm = BoolPropertyDefinition.withUriAndFlags(
    XmlElementNames.HasIrm,
    _ConversationSchemaFieldUris.HasIrm,
    [PropertyDefinitionFlags.CanFind],
    ExchangeVersion.Exchange2013,
  );

  /// <summary>
  /// Defines the GlobalHasIrm property.
  /// </summary>
  static PropertyDefinition GlobalHasIrm =
      BoolPropertyDefinition.withUriAndFlags(
        XmlElementNames.GlobalHasIrm,
        _ConversationSchemaFieldUris.GlobalHasIrm,
        [PropertyDefinitionFlags.CanFind],
        ExchangeVersion.Exchange2013,
      );

  // This must be declared after the property definitions
  static ConversationSchema Instance = ConversationSchema();

  /// <summary>
  /// Registers properties.
  /// </summary>
  /// <remarks>
  /// IMPORTANT NOTE: PROPERTIES MUST BE REGISTERED IN SCHEMA ORDER (i.e. the same order as they are defined in types.xsd)
  /// </remarks>
  @override
  void RegisterProperties() {
    super.RegisterProperties();

    RegisterProperty(Id);
    RegisterProperty(Topic);
    RegisterProperty(UniqueRecipients);
    RegisterProperty(GlobalUniqueRecipients);
    RegisterProperty(UniqueUnreadSenders);
    RegisterProperty(GlobalUniqueUnreadSenders);
    RegisterProperty(UniqueSenders);
    RegisterProperty(GlobalUniqueSenders);
    RegisterProperty(LastDeliveryTime);
    RegisterProperty(GlobalLastDeliveryTime);
    RegisterProperty(Categories);
    RegisterProperty(GlobalCategories);
    RegisterProperty(FlagStatus);
    RegisterProperty(GlobalFlagStatus);
    RegisterProperty(HasAttachments);
    RegisterProperty(GlobalHasAttachments);
    RegisterProperty(MessageCount);
    RegisterProperty(GlobalMessageCount);
    RegisterProperty(UnreadCount);
    RegisterProperty(GlobalUnreadCount);
    RegisterProperty(Size);
    RegisterProperty(GlobalSize);
    RegisterProperty(ItemClasses);
    RegisterProperty(GlobalItemClasses);
    RegisterProperty(Importance);
    RegisterProperty(GlobalImportance);
    RegisterProperty(ItemIds);
    RegisterProperty(GlobalItemIds);
    RegisterProperty(LastModifiedTime);
    RegisterProperty(InstanceKey);
    RegisterProperty(Preview);
    RegisterProperty(IconIndex);
    RegisterProperty(GlobalIconIndex);
    RegisterProperty(DraftItemIds);
    RegisterProperty(HasIrm);
    RegisterProperty(GlobalHasIrm);
  }

  /// <summary>
  /// Initializes a new instance of the <see cref="ConversationSchema"/> class.
  /// </summary>
  ConversationSchema() : super();
}
