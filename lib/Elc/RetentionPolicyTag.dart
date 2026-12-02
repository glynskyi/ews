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

import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/XmlElementNames.dart';
import 'package:ews/Enumerations/ElcFolderType.dart';
import 'package:ews/Enumerations/RetentionActionType.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/misc/Uuid.dart';

/// <summary>
/// Represents retention policy tag object.
/// </summary>
class RetentionPolicyTag {
  /// <summary>
  /// Constructor
  /// </summary>
  RetentionPolicyTag();

  /// <summary>
  /// Constructor for retention policy tag.
  /// </summary>
  /// <param name="displayName">Display name.</param>
  /// <param name="retentionId">Retention id.</param>
  /// <param name="retentionPeriod">Retention period.</param>
  /// <param name="type">Retention folder type.</param>
  /// <param name="retentionAction">Retention action.</param>
  /// <param name="isVisible">Is visible.</param>
  /// <param name="optedInto">Opted into.</param>
  /// <param name="isArchive">Is archive tag.</param>
  RetentionPolicyTag.withValues(
    this.DisplayName,
    this.RetentionId,
    this.RetentionPeriod,
    this.Type,
    this.RetentionAction,
    this.IsVisible,
    this.OptedInto,
    this.IsArchive,
  );

  /// <summary>
  /// Load from xml.
  /// </summary>
  /// <param name="reader">The reader.</param>
  /// <returns>Retention policy tag object.</returns>
  static Future<RetentionPolicyTag> LoadFromXml(
    EwsServiceXmlReader reader,
  ) async {
    reader.EnsureCurrentNodeIsStartElementWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.RetentionPolicyTag,
    );

    RetentionPolicyTag retentionPolicyTag = RetentionPolicyTag();
    retentionPolicyTag.DisplayName =
        await reader.ReadElementValueWithNamespace<String>(
          XmlNamespace.Types,
          XmlElementNames.DisplayName,
        );
    retentionPolicyTag.RetentionId = Uuid(
      await reader.ReadElementValueWithNamespace<String>(
        XmlNamespace.Types,
        XmlElementNames.RetentionId,
      ),
    );
    retentionPolicyTag.RetentionPeriod =
        (await reader.ReadElementValueWithNamespace<int>(
          XmlNamespace.Types,
          XmlElementNames.RetentionPeriod,
        ))!;
    retentionPolicyTag.Type =
        (await reader.ReadElementValueWithNamespace<ElcFolderType>(
          XmlNamespace.Types,
          XmlElementNames.Type,
        ))!;
    retentionPolicyTag.RetentionAction =
        (await reader.ReadElementValueWithNamespace<RetentionActionType>(
          XmlNamespace.Types,
          XmlElementNames.RetentionAction,
        ))!;

    // Description is not a required property.
    await reader.Read();
    if (reader.IsStartElementWithNamespace(
      XmlNamespace.Types,
      XmlElementNames.Description,
    )) {
      retentionPolicyTag.Description =
          await reader.ReadElementValueWithNamespace<String>(
            XmlNamespace.Types,
            XmlElementNames.Description,
          );
    }

    retentionPolicyTag.IsVisible =
        (await reader.ReadElementValueWithNamespace<bool>(
          XmlNamespace.Types,
          XmlElementNames.IsVisible,
        ))!;
    retentionPolicyTag.OptedInto =
        (await reader.ReadElementValueWithNamespace<bool>(
          XmlNamespace.Types,
          XmlElementNames.OptedInto,
        ))!;
    retentionPolicyTag.IsArchive =
        (await reader.ReadElementValueWithNamespace<bool>(
          XmlNamespace.Types,
          XmlElementNames.IsArchive,
        ))!;

    return retentionPolicyTag;
  }

  /// <summary>
  /// Retention policy tag display name.
  /// </summary>
  String? DisplayName;

  /// <summary>
  /// Retention Id.
  /// </summary>
  Uuid? RetentionId;

  /// <summary>
  /// Retention period in time span.
  /// </summary>
  int RetentionPeriod = 0;

  /// <summary>
  /// Retention type.
  /// </summary>
  ElcFolderType Type = ElcFolderType.Calendar;

  /// <summary>
  /// Retention action.
  /// </summary>
  RetentionActionType RetentionAction = RetentionActionType.None;

  /// <summary>
  /// Retention policy tag description.
  /// </summary>
  String? Description;

  /// <summary>
  /// Is this a visible tag?
  /// </summary>
  bool IsVisible = false;

  /// <summary>
  /// Is this a opted into tag?
  /// </summary>
  bool OptedInto = false;

  /// <summary>
  /// Is this an archive tag?
  /// </summary>
  bool IsArchive = false;
}
