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

import 'package:ews/ComplexProperties/ItemAttachment.dart';
import 'package:ews/Core/ServiceObjects/Items/Item.dart' as items;

/// <summary>
/// Represents a strongly typed item attachment.
/// </summary>
/// <remarks>
/// This is the C# ItemAttachment&lt;TItem&gt; class. Dart does not allow a
/// generic and a non-generic class to share a name, so it is named
/// GenericItemAttachment (after its C# source file).
/// </remarks>
/// <typeparam name="TItem">Item type.</typeparam>
class GenericItemAttachment<TItem extends items.Item> extends ItemAttachment {
  /// <summary>
  /// Initializes a new instance of the <see cref="ItemAttachment&lt;TItem&gt;"/> class.
  /// </summary>
  /// <param name="owner">The owner of the attachment.</param>
  GenericItemAttachment(super.owner) : super.withOwner();

  /// <summary>
  /// Gets the item associated with the attachment.
  /// </summary>
  @override
  TItem? get Item => super.Item as TItem?;

  set Item(TItem? value) => set(value!);
}
