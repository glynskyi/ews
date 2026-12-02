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

/// <summary>
/// Identifies the user configuration properties to retrieve.
/// </summary>
/// <remarks>
/// [Flags] in C#: a combination of values is represented as a
/// Set&lt;UserConfigurationProperties&gt; (see <see cref="All"/>).
/// </remarks>
enum UserConfigurationProperties {
  /// <summary>
  /// Retrieve the Id property.
  /// </summary>
  Id,

  /// <summary>
  /// Retrieve the Dictionary property.
  /// </summary>
  Dictionary,

  /// <summary>
  /// Retrieve the XmlData property.
  /// </summary>
  XmlData,

  /// <summary>
  /// Retrieve the BinaryData property.
  /// </summary>
  BinaryData;

  /// <summary>
  /// Retrieve all properties.
  /// </summary>
  static const Set<UserConfigurationProperties> All = {
    UserConfigurationProperties.Id,
    UserConfigurationProperties.Dictionary,
    UserConfigurationProperties.XmlData,
    UserConfigurationProperties.BinaryData,
  };

  /// <summary>
  /// Converts a combination of properties to its wire representation
  /// (the space separated xs:list used by the UserConfigurationProperties element).
  /// Mirrors C# [Flags] Enum.ToString() with the "," delimiter removed: the full
  /// combination is written as "All".
  /// </summary>
  /// <param name="properties">The properties.</param>
  /// <returns>The wire representation.</returns>
  static String ToXmlString(Set<UserConfigurationProperties> properties) {
    if (properties.isEmpty) {
      return "0";
    }

    if (properties.containsAll(All)) {
      return "All";
    }

    return UserConfigurationProperties.values
        .where(properties.contains)
        .map((property) => property.name)
        .join(" ");
  }
}
