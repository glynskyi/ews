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

import 'package:ews/ComplexProperties/ConversationId.dart' as complex;
import 'package:ews/ComplexProperties/Flag.dart' as complex;
import 'package:ews/ComplexProperties/StringList.dart';
import 'package:ews/Core/EwsServiceXmlWriter.dart';
import 'package:ews/Core/EwsUtilities.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/ConversationAction.dart';
import 'package:ews/Enumerations/DeleteMode.dart';
import 'package:ews/Enumerations/RetentionType.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/Exceptions/ArgumentException.dart';
import 'package:ews/misc/FolderIdWrapper.dart';
import 'package:ews/misc/Uuid.dart';

/// <summary>
/// ConversationAction class that represents ConversationActionType in the request XML.
/// This class really is meant for representing single ConversationAction that needs to
/// be taken on a conversation.
/// </summary>
class ConversationAction {
  /// <summary>
  /// Gets or sets conversation action
  /// </summary>
  ConversationActionType? Action;

  /// <summary>
  /// Gets or sets conversation id
  /// </summary>
  complex.ConversationId? ConversationId;

  /// <summary>
  /// Gets or sets ProcessRightAway
  /// </summary>
  bool ProcessRightAway = false;

  /// <summary>
  /// Gets or set conversation categories for Always Categorize action
  /// </summary>
  StringList? Categories;

  /// <summary>
  /// Gets or sets Enable Always Delete value for Always Delete action
  /// </summary>
  bool EnableAlwaysDelete = false;

  /// <summary>
  /// Gets or sets the IsRead state.
  /// </summary>
  bool? IsRead;

  /// <summary>
  /// Gets or sets the SuppressReadReceipts flag.
  /// </summary>
  bool? SuppressReadReceipts;

  /// <summary>
  /// Gets or sets the Deletion mode.
  /// </summary>
  DeleteMode? DeleteType;

  /// <summary>
  /// Gets or sets the flag.
  /// </summary>
  complex.Flag? Flag;

  /// <summary>
  /// ConversationLastSyncTime is used in one time action to determine the items
  /// on which to take the action.
  /// </summary>
  DateTime? ConversationLastSyncTime;

  /// <summary>
  /// Gets or sets folder id ContextFolder
  /// </summary>
  FolderIdWrapper? ContextFolderId;

  /// <summary>
  /// Gets or sets folder id for Move action
  /// </summary>
  FolderIdWrapper? DestinationFolderId;

  /// <summary>
  /// Gets or sets the retention policy type.
  /// </summary>
  RetentionType? RetentionPolicyType;

  /// <summary>
  /// Gets or sets the retention policy tag id.
  /// </summary>
  Uuid? RetentionPolicyTagId;

  /// <summary>
  /// Gets the name of the XML element.
  /// </summary>
  /// <returns>XML element name.</returns>
  String GetXmlElementName() {
    return XmlElementNames.ApplyConversationAction;
  }

  /// <summary>
  /// Validate request.
  /// </summary>
  void Validate() {
    EwsUtilities.ValidateParam(ConversationId, "conversationId");
  }

  /// <summary>
  /// Writes XML elements.
  /// </summary>
  /// <param name="writer">The writer.</param>
  void WriteElementsToXml(EwsServiceXmlWriter writer) {
    writer.WriteStartElement(
      XmlNamespace.Types,
      XmlElementNames.ConversationAction,
    );
    try {
      String actionValue;
      switch (Action) {
        case ConversationActionType.AlwaysCategorize:
          actionValue = XmlElementNames.AlwaysCategorize;
          break;
        case ConversationActionType.AlwaysDelete:
          actionValue = XmlElementNames.AlwaysDelete;
          break;
        case ConversationActionType.AlwaysMove:
          actionValue = XmlElementNames.AlwaysMove;
          break;
        case ConversationActionType.Delete:
          actionValue = XmlElementNames.Delete;
          break;
        case ConversationActionType.Copy:
          actionValue = XmlElementNames.Copy;
          break;
        case ConversationActionType.Move:
          actionValue = XmlElementNames.Move;
          break;
        case ConversationActionType.SetReadState:
          actionValue = XmlElementNames.SetReadState;
          break;
        case ConversationActionType.SetRetentionPolicy:
          actionValue = XmlElementNames.SetRetentionPolicy;
          break;
        case ConversationActionType.Flag:
          actionValue = XmlElementNames.Flag;
          break;
        default:
          throw ArgumentException("ConversationAction");
      }

      // Emit the action element
      writer.WriteElementValueWithNamespace(
        XmlNamespace.Types,
        XmlElementNames.Action,
        actionValue,
      );

      // Emit the conversation id element
      ConversationId!.WriteToXmlWithNamespace(
        writer,
        XmlNamespace.Types,
        XmlElementNames.ConversationId,
      );

      if (Action == ConversationActionType.AlwaysCategorize ||
          Action == ConversationActionType.AlwaysDelete ||
          Action == ConversationActionType.AlwaysMove) {
        // Emit the ProcessRightAway element
        writer.WriteElementValueWithNamespace(
          XmlNamespace.Types,
          XmlElementNames.ProcessRightAway,
          EwsUtilities.BoolToXSBool(ProcessRightAway),
        );
      }

      if (Action == ConversationActionType.AlwaysCategorize) {
        // Emit the categories element
        if (Categories != null && Categories!.Count > 0) {
          Categories!.WriteToXmlWithNamespace(
            writer,
            XmlNamespace.Types,
            XmlElementNames.Categories,
          );
        }
      } else if (Action == ConversationActionType.AlwaysDelete) {
        // Emit the EnableAlwaysDelete element
        writer.WriteElementValueWithNamespace(
          XmlNamespace.Types,
          XmlElementNames.EnableAlwaysDelete,
          EwsUtilities.BoolToXSBool(EnableAlwaysDelete),
        );
      } else if (Action == ConversationActionType.AlwaysMove) {
        // Emit the Move Folder Id
        if (DestinationFolderId != null) {
          writer.WriteStartElement(
            XmlNamespace.Types,
            XmlElementNames.DestinationFolderId,
          );
          DestinationFolderId!.WriteToXml(writer);
          writer.WriteEndElement();
        }
      } else {
        if (ContextFolderId != null) {
          writer.WriteStartElement(
            XmlNamespace.Types,
            XmlElementNames.ContextFolderId,
          );

          ContextFolderId!.WriteToXml(writer);

          writer.WriteEndElement();
        }

        if (ConversationLastSyncTime != null) {
          writer.WriteElementValueWithNamespace(
            XmlNamespace.Types,
            XmlElementNames.ConversationLastSyncTime,
            ConversationLastSyncTime,
          );
        }

        if (Action == ConversationActionType.Copy) {
          EwsUtilities.Assert(
            DestinationFolderId != null,
            "ApplyconversationActionRequest",
            "DestinationFolderId should be set when performing copy action",
          );

          writer.WriteStartElement(
            XmlNamespace.Types,
            XmlElementNames.DestinationFolderId,
          );
          DestinationFolderId!.WriteToXml(writer);
          writer.WriteEndElement();
        } else if (Action == ConversationActionType.Move) {
          EwsUtilities.Assert(
            DestinationFolderId != null,
            "ApplyconversationActionRequest",
            "DestinationFolderId should be set when performing move action",
          );

          writer.WriteStartElement(
            XmlNamespace.Types,
            XmlElementNames.DestinationFolderId,
          );
          DestinationFolderId!.WriteToXml(writer);
          writer.WriteEndElement();
        } else if (Action == ConversationActionType.Delete) {
          EwsUtilities.Assert(
            DeleteType != null,
            "ApplyconversationActionRequest",
            "DeleteType should be specified when deleting a conversation.",
          );

          writer.WriteElementValueWithNamespace(
            XmlNamespace.Types,
            XmlElementNames.DeleteType,
            DeleteType,
          );
        } else if (Action == ConversationActionType.SetReadState) {
          EwsUtilities.Assert(
            IsRead != null,
            "ApplyconversationActionRequest",
            "IsRead should be specified when marking/unmarking a conversation as read.",
          );

          writer.WriteElementValueWithNamespace(
            XmlNamespace.Types,
            XmlElementNames.IsRead,
            IsRead,
          );

          if (SuppressReadReceipts != null) {
            writer.WriteElementValueWithNamespace(
              XmlNamespace.Types,
              XmlElementNames.SuppressReadReceipts,
              SuppressReadReceipts,
            );
          }
        } else if (Action == ConversationActionType.SetRetentionPolicy) {
          EwsUtilities.Assert(
            RetentionPolicyType != null,
            "ApplyconversationActionRequest",
            "RetentionPolicyType should be specified when setting a retention policy on a conversation.",
          );

          writer.WriteElementValueWithNamespace(
            XmlNamespace.Types,
            XmlElementNames.RetentionPolicyType,
            RetentionPolicyType,
          );

          if (RetentionPolicyTagId != null) {
            writer.WriteElementValueWithNamespace(
              XmlNamespace.Types,
              XmlElementNames.RetentionPolicyTagId,
              RetentionPolicyTagId!.value,
            );
          }
        } else if (Action == ConversationActionType.Flag) {
          EwsUtilities.Assert(
            Flag != null,
            "ApplyconversationActionRequest",
            "Flag should be specified when flagging conversation items.",
          );

          writer.WriteStartElement(XmlNamespace.Types, XmlElementNames.Flag);
          Flag!.WriteElementsToXml(writer);
          writer.WriteEndElement();
        }
      }
    } finally {
      writer.WriteEndElement();
    }
  }
}
