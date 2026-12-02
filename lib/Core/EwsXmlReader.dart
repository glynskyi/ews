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

import 'dart:convert';
import 'dart:typed_data';

import 'package:ews/Core/EwsUtilities.dart';
import 'package:ews/Enumerations/XmlNamespace.dart';
import 'package:ews/Exceptions/ServiceXmlDeserializationException.dart';
import 'package:ews/Xml/XmlNodeType.dart';
import 'package:ews/Xml/XmlReader.dart';
import 'package:ews/misc/OutParam.dart';

/// <summary>
/// XML reader.
/// </summary>
class EwsXmlReader {
  static const int _ReadWriteBufferSize = 4096;

  XmlNodeType? _prevNodeType;
  final XmlReader _xmlReader;

  /// <summary>
  /// Initializes a new instance of the <see cref="EwsXmlReader"/> class.
  /// </summary>
  /// <param name="stream">The stream.</param>
  EwsXmlReader(this._xmlReader);

  /// <summary>
  /// Initializes the XML reader.
  /// </summary>
  /// <param name="stream">The stream.</param>
  /// <returns>An XML reader to use.</returns>
  static Future<XmlReader> InitializeXmlReader(Stream stream) async {
    // The ProhibitDtd property is used to indicate whether XmlReader should process DTDs or not. By default,
    // it will do so. EWS doesn't use DTD references so we want to turn this off. Also, the XmlResolver property is
    // set to an instance of XmlUrlResolver by default. We don't want XmlTextReader to try to resolve this DTD reference
    // so we disable the XmlResolver as well.
    // The C# XmlReaderSettings (IgnoreComments, IgnoreProcessingInstructions,
    // IgnoreWhitespace, no DTD processing) are applied by XmlReader's event
    // normalizer (XmlNormalizeEvents); entities are never resolved.
    return await XmlReader.Create(stream as Stream<List<int>>);
  }

  /// <summary>
  /// Formats the name of the element.
  /// </summary>
  /// <param name="namespacePrefix">The namespace prefix.</param>
  /// <param name="localElementName">Name of the local element.</param>
  /// <returns>Element name.</returns>
  /* private */
  static String FormatElementName(
    String namespacePrefix,
    String localElementName,
  ) {
    return namespacePrefix.isEmpty
        ? localElementName
        : "$namespacePrefix:$localElementName";
  }

  /// <summary>
  /// Read XML element.
  /// </summary>
  /// <param name="xmlNamespace">The XML namespace.</param>
  /// <param name="localName">Name of the local.</param>
  /// <param name="nodeType">Type of the node.</param>
  /* private */
  Future<void> InternalReadElementWithNamespace(
    XmlNamespace xmlNamespace,
    String? localName,
    XmlNodeType nodeType,
  ) async {
    if (xmlNamespace == XmlNamespace.NotSpecified) {
      await _InternalReadElement("", localName, nodeType);
    } else {
      await Read(nodeType: nodeType);

      if ((LocalName != localName) ||
          (NamespaceUri != EwsUtilities.GetNamespaceUri(xmlNamespace))) {
        throw ServiceXmlDeserializationException("""string.Format(
                            Strings.UnexpectedElement,
                            ${EwsUtilities.GetNamespacePrefix(xmlNamespace)},
                            $localName,
                            $nodeType,
                            ${_xmlReader.Name},
                            $NodeType)""");
      }
    }
  }

  /// <summary>
  /// Read XML element.
  /// </summary>
  /// <param name="namespacePrefix">The namespace prefix.</param>
  /// <param name="localName">Name of the local.</param>
  /// <param name="nodeType">Type of the node.</param>
  Future<void> _InternalReadElement(
    String namespacePrefix,
    String? localName,
    XmlNodeType nodeType,
  ) async {
    await Read(nodeType: nodeType);

    if ((LocalName != localName) || (NamespacePrefix != namespacePrefix)) {
      throw ServiceXmlDeserializationException("""string.Format(
                                    Strings.UnexpectedElement,
                                    namespacePrefix,
                                    localName,
                                    nodeType,
                                    this.xmlReader.Name,
                                    this.NodeType)""");
    }
  }

  /// <summary>
  /// Reads the next node.
  /// </summary>
  Future<void> Read({XmlNodeType? nodeType}) async {
    if (nodeType != XmlNodeType.XmlDeclaration) {
      _prevNodeType = _xmlReader.NodeType;
    }

    // XmlReader.Read returns true if the next node was read successfully; false if there
    // are no more nodes to read. The caller to EwsXmlReader.Read expects that there's another node to
    // read. Throw an exception if not true.
    bool nodeRead = await _xmlReader.Read();
    // A hanging (streaming notifications) response is a sequence of SOAP
    // documents read without a preamble. Exchange sends no XML declarations
    // there, but other servers such as grommunio start every document with
    // one, so skip a declaration unless the caller asked for it.
    while (nodeRead &&
        nodeType != XmlNodeType.XmlDeclaration &&
        NodeType == XmlNodeType.XmlDeclaration) {
      nodeRead = await _xmlReader.Read();
    }
    if (!nodeRead) {
      throw ServiceXmlDeserializationException(
        "Strings.UnexpectedEndOfXmlDocument",
      );
    }
    if (nodeType != null && NodeType != nodeType) {
      throw ServiceXmlDeserializationException("""string.Format(
                        Strings.UnexpectedElementType,
                        $nodeType,
                        $NodeType)""");
    }
  }

  /// <summary>
  /// Reads the attribute value.
  /// </summary>
  /// <param name="xmlNamespace">The XML namespace.</param>
  /// <param name="attributeName">Name of the attribute.</param>
  /// <returns>Attribute value.</returns>
  String? ReadAttributeValueWithNamespace(
    XmlNamespace xmlNamespace,
    String attributeName,
  ) {
    if (xmlNamespace == XmlNamespace.NotSpecified) {
      return ReadAttributeValue(attributeName);
    } else {
      return _xmlReader.GetAttributeWithNamespace(
        attributeName,
        EwsUtilities.GetNamespaceUri(xmlNamespace),
      );
    }
  }

  /// <summary>
  /// Reads the attribute value.
  /// </summary>
  /// <param name="attributeName">Name of the attribute.</param>
  /// <returns>Attribute value.</returns>
  String? ReadAttributeStringValue(String attributeName) {
    return _xmlReader.GetAttribute(attributeName);
  }

  /// <summary>
  /// Reads the attribute value.
  /// </summary>
  /// <typeparam name="T">Type of attribute value.</typeparam>
  /// <param name="attributeName">Name of the attribute.</param>
  /// <returns>Attribute value.</returns>
  T? ReadAttributeValue<T>(String attributeName) {
    return EwsUtilities.Parse<T>(ReadAttributeStringValue(attributeName));
  }

  /// <summary>
  /// Reads a nullable attribute value.
  /// </summary>
  /// <typeparam name="T">Type of attribute value.</typeparam>
  /// <param name="attributeName">Name of the attribute.</param>
  /// <returns>Attribute value.</returns>
  T? ReadNullableAttributeValue<T>(String attributeName) {
    String? attributeValue = ReadAttributeValue(attributeName);
    if (attributeValue == null) {
      return null;
    } else {
      return EwsUtilities.Parse<T>(attributeValue);
    }
  }

  /// <summary>
  /// Reads the element value.
  /// </summary>
  /// <param name="namespacePrefix">The namespace prefix.</param>
  /// <param name="localName">Name of the local.</param>
  /// <returns>Element value.</returns>
  Future<String?> ReadElementStringValueWithPrefix(
    String namespacePrefix,
    String localName,
  ) async {
    if (!IsStartElementWithPrefix(namespacePrefix, localName)) {
      await ReadStartElement(namespacePrefix, localName);
    }

    String? value;

    if (!IsEmptyElement) {
      value = await ReadValue();
    }

    return value;
  }

  /// <summary>
  /// Reads the element value.
  /// </summary>
  /// <param name="xmlNamespace">The XML namespace.</param>
  /// <param name="localName">Name of the local.</param>
  /// <returns>Element value.</returns>
  Future<String?> ReadElementStringValueWithNamespace(
    XmlNamespace xmlNamespace,
    String localName,
  ) async {
    if (!IsStartElementWithNamespace(xmlNamespace, localName)) {
      await ReadStartElementWithNamespace(xmlNamespace, localName);
    }

    String? value;

    if (!IsEmptyElement) {
      value = await ReadValue();
    }

    return value;
  }

  /// <summary>
  /// Reads the element value.
  /// </summary>
  /// <returns>Element value.</returns>
  Future<String?> ReadElementStringValue() async {
    EnsureCurrentNodeIsStartElement();

    return ReadElementStringValueWithPrefix(NamespacePrefix, LocalName);
  }

  /// <summary>
  /// Reads the element value.
  /// </summary>
  /// <typeparam name="T">Type of element value.</typeparam>
  /// <param name="xmlNamespace">The XML namespace.</param>
  /// <param name="localName">Name of the local.</param>
  /// <returns>Element value.</returns>
  Future<T?> ReadElementValueWithNamespace<T>(
    XmlNamespace xmlNamespace,
    String? localName,
  ) async {
    if (!IsStartElementWithNamespace(xmlNamespace, localName)) {
      await ReadStartElementWithNamespace(xmlNamespace, localName);
    }

    T? value;

    if (!IsEmptyElement) {
      value = await ReadValue<T>();
    }

    return value;
  }

  /// <summary>
  /// Reads the element value.
  /// </summary>
  /// <typeparam name="T">Type of element value.</typeparam>
  /// <returns>Element value.</returns>
  Future<T?> ReadElementValue<T>() async {
    EnsureCurrentNodeIsStartElement();

    String namespacePrefix = NamespacePrefix;
    String localName = LocalName;

    T? value;

    if (!IsEmptyElement) {
      value = await ReadValue<T>();
    }

    return value;
  }

  /// <summary>
  /// Reads the value.
  /// </summary>
  /// <returns>Value</returns>
  Future<String> ReadStringValue() async {
    return _xmlReader.ReadString();
  }

  /// <summary>
  /// Tries to read value.
  /// </summary>
  /// <param name="value">The value.</param>
  /// <returns>True if value was read.</returns>
  Future<bool> TryReadValue(OutParam<String> value) async {
    if (!IsEmptyElement) {
      await Read();

      if (NodeType == XmlNodeType.Text) {
        value.param = _xmlReader.Value;
        return true;
      } else {
        return false;
      }
    } else {
      return false;
    }
  }

  /// <summary>
  /// Reads the value.
  /// </summary>
  /// <typeparam name="T">Type of value.</typeparam>
  /// <returns>Value.</returns>
  Future<T?> ReadValue<T>() async {
    return EwsUtilities.Parse<T>(await ReadStringValue());
  }

  /// <summary>
  /// Reads the base64 element value.
  /// </summary>
  /// <returns>Byte array.</returns>
  Future<Uint8List> ReadBase64ElementValue() async {
    EnsureCurrentNodeIsStartElement();

    final content = await _xmlReader.ReadString();
    // Like .NET ReadElementContentAsBase64, tolerate line-wrapped content.
    return base64.decode(content.replaceAll(RegExp(r"\s"), ""));

    // todo : check base64 reading

    //          // Can use MemoryStream.GetBuffer() if the buffer's capacity and the number of bytes read
    //          // are identical. Otherwise need to convert to byte array that's the size of the number of bytes read.
    //          return (memoryStream.Length == memoryStream.Capacity) ? memoryStream.GetBuffer() : memoryStream.ToArray();

    //          memoryStream.Close();
  }

  /// <summary>
  /// Reads the base64 element value.
  /// </summary>
  /// <param name="outputStream">The output stream.</param>
  void ReadBase64ElementValueWithStream(Stream? outputStream) {
    throw UnimplementedError("ReadBase64ElementValueWithStream");
    //            this.EnsureCurrentNodeIsStartElement();
    //
    //            Uint8List buffer = new byte[ReadWriteBufferSize];
    //            int bytesRead;
    //
    //            do
    //            {
    //                bytesRead = this.xmlReader.ReadElementContentAsBase64(buffer, 0, ReadWriteBufferSize);
    //
    //                if (bytesRead > 0)
    //                {
    //                    outputStream.Write(buffer, 0, bytesRead);
    //                }
    //            }
    //            while (bytesRead > 0);
    //
    //            outputStream.Flush();
  }

  /// <summary>
  /// Reads the start element.
  /// </summary>
  /// <param name="namespacePrefix">The namespace prefix.</param>
  /// <param name="localName">Name of the local.</param>
  Future<void> ReadStartElement(
    String namespacePrefix,
    String localName,
  ) async {
    await _InternalReadElement(namespacePrefix, localName, XmlNodeType.Element);
  }

  /// <summary>
  /// Reads the start element.
  /// </summary>
  /// <param name="xmlNamespace">The XML namespace.</param>
  /// <param name="localName">Name of the local.</param>
  Future<void> ReadStartElementWithNamespace(
    XmlNamespace xmlNamespace,
    String? localName,
  ) async {
    await InternalReadElementWithNamespace(
      xmlNamespace,
      localName,
      XmlNodeType.Element,
    );
  }

  /// <summary>
  /// Reads the end element.
  /// </summary>
  /// <param name="namespacePrefix">The namespace prefix.</param>
  /// <param name="elementName">Name of the element.</param>
  Future<void> ReadEndElementWithPrefix(
    String namespacePrefix,
    String elementName,
  ) async {
    await _InternalReadElement(
      namespacePrefix,
      elementName,
      XmlNodeType.EndElement,
    );
  }

  /// <summary>
  /// Reads the end element.
  /// </summary>
  /// <param name="xmlNamespace">The XML namespace.</param>
  /// <param name="localName">Name of the local.</param>
  Future<void> ReadEndElementWithNamespace(
    XmlNamespace xmlNamespace,
    String? localName,
  ) async {
    await InternalReadElementWithNamespace(
      xmlNamespace,
      localName,
      XmlNodeType.EndElement,
    );
  }

  /// <summary>
  /// Reads the end element if necessary.
  /// </summary>
  /// <param name="xmlNamespace">The XML namespace.</param>
  /// <param name="localName">Name of the local.</param>
  Future<void> ReadEndElementIfNecessary(
    XmlNamespace xmlNamespace,
    String? localName,
  ) async {
    if (!(IsStartElementWithNamespace(xmlNamespace, localName) &&
        IsEmptyElement)) {
      if (!IsEndElementWithNamespace(xmlNamespace, localName)) {
        await ReadEndElementWithNamespace(xmlNamespace, localName);
      }
    }
  }

  /// <summary>
  /// Determines whether current element is a start element.
  /// </summary>
  /// <param name="namespacePrefix">The namespace prefix.</param>
  /// <param name="localName">Name of the local.</param>
  /// <returns>
  ///     <c>true</c> if current element is a start element; otherwise, <c>false</c>.
  /// </returns>
  bool IsStartElementWithPrefix(String namespacePrefix, String localName) {
    String fullyQualifiedName = FormatElementName(namespacePrefix, localName);

    return NodeType == XmlNodeType.Element &&
        _xmlReader.Name == fullyQualifiedName;
  }

  /// <summary>
  /// Determines whether current element is a start element.
  /// </summary>
  /// <param name="xmlNamespace">The XML namespace.</param>
  /// <param name="localName">Name of the local.</param>
  /// <returns>
  ///     <c>true</c> if current element is a start element; otherwise, <c>false</c>.
  /// </returns>
  bool IsStartElementWithNamespace(
    XmlNamespace xmlNamespace,
    String? localName,
  ) {
    return (LocalName == localName) &&
        IsStartElement() &&
        ((NamespacePrefix == EwsUtilities.GetNamespacePrefix(xmlNamespace)) ||
            (NamespaceUri == EwsUtilities.GetNamespaceUri(xmlNamespace)));
  }

  /// <summary>
  /// Determines whether current element is a start element.
  /// </summary>
  /// <returns>
  ///     <c>true</c> if current element is a start element; otherwise, <c>false</c>.
  /// </returns>
  bool IsStartElement() {
    return NodeType == XmlNodeType.Element;
  }

  /// <summary>
  /// Determines whether current element is a end element.
  /// </summary>
  /// <param name="namespacePrefix">The namespace prefix.</param>
  /// <param name="localName">Name of the local.</param>
  /// <returns>
  ///     <c>true</c> if current element is an end element; otherwise, <c>false</c>.
  /// </returns>
  bool IsEndElement(String namespacePrefix, String localName) {
    String fullyQualifiedName = FormatElementName(namespacePrefix, localName);

    return NodeType == XmlNodeType.EndElement &&
        _xmlReader.Name == fullyQualifiedName;
  }

  /// <summary>
  /// Determines whether current element is a end element.
  /// </summary>
  /// <param name="xmlNamespace">The XML namespace.</param>
  /// <param name="localName">Name of the local.</param>
  /// <returns>
  ///     <c>true</c> if current element is an end element; otherwise, <c>false</c>.
  /// </returns>
  bool IsEndElementWithNamespace(XmlNamespace xmlNamespace, String? localName) {
    return (LocalName == localName) &&
        (NodeType == XmlNodeType.EndElement) &&
        ((NamespacePrefix == EwsUtilities.GetNamespacePrefix(xmlNamespace)) ||
            (NamespaceUri == EwsUtilities.GetNamespaceUri(xmlNamespace)));
  }

  /// <summary>
  /// Skips the element.
  /// </summary>
  /// <param name="namespacePrefix">The namespace prefix.</param>
  /// <param name="localName">Name of the local.</param>
  Future<void> SkipElement(String namespacePrefix, String localName) async {
    if (!IsEndElement(namespacePrefix, localName)) {
      if (!IsStartElementWithPrefix(namespacePrefix, localName)) {
        await ReadStartElement(namespacePrefix, localName);
      }

      if (!IsEmptyElement) {
        do {
          await Read();
        } while (!IsEndElement(namespacePrefix, localName));
      }
    }
  }

  /// <summary>
  /// Skips the element.
  /// </summary>
  /// <param name="xmlNamespace">The XML namespace.</param>
  /// <param name="localName">Name of the local.</param>
  Future<void> SkipElementWithNamspace(
    XmlNamespace xmlNamespace,
    String localName,
  ) async {
    if (!IsEndElementWithNamespace(xmlNamespace, localName)) {
      if (!IsStartElementWithNamespace(xmlNamespace, localName)) {
        await ReadStartElementWithNamespace(xmlNamespace, localName);
      }

      if (!IsEmptyElement) {
        do {
          await Read();
        } while (!IsEndElementWithNamespace(xmlNamespace, localName));
      }
    }
  }

  /// <summary>
  /// Skips the current element.
  /// </summary>
  Future<void> SkipCurrentElement() async {
    await SkipElement(NamespacePrefix, LocalName);
  }

  /// <summary>
  /// Ensures the current node is start element.
  /// </summary>
  /// <param name="xmlNamespace">The XML namespace.</param>
  /// <param name="localName">Name of the local.</param>
  void EnsureCurrentNodeIsStartElementWithNamespace(
    XmlNamespace xmlNamespace,
    String? localName,
  ) {
    if (!IsStartElementWithNamespace(xmlNamespace, localName)) {
      throw ServiceXmlDeserializationException("""string.Format(
                        Strings.ElementNotFound,
                        localName,
                        xmlNamespace)""");
    }
  }

  /// <summary>
  /// Ensures the current node is start element.
  /// </summary>
  void EnsureCurrentNodeIsStartElement() {
    if (NodeType != XmlNodeType.Element) {
      throw ServiceXmlDeserializationException("""string.Format(
                        Strings.ExpectedStartElement,
                        this.xmlReader.Name,
                        this.NodeType)""");
    }
  }

  /// <summary>
  /// Ensures the current node is end element.
  /// </summary>
  /// <param name="xmlNamespace">The XML namespace.</param>
  /// <param name="localName">Name of the local.</param>
  void EnsureCurrentNodeIsEndElement(
    XmlNamespace xmlNamespace,
    String localName,
  ) {
    if (!IsEndElementWithNamespace(xmlNamespace, localName)) {
      if (!(IsStartElementWithNamespace(xmlNamespace, localName) &&
          IsEmptyElement)) {
        throw ServiceXmlDeserializationException("""string.Format(
                            Strings.ElementNotFound,
                            localName,
                            xmlNamespace)""");
      }
    }
  }

  /// <summary>
  /// Reads the Outer XML at the given location.
  /// </summary>
  /// <returns>
  /// Outer XML as string.
  /// </returns>
  Future<String> ReadOuterXml() async {
    if (!IsStartElement()) {
      throw ServiceXmlDeserializationException(
        "Strings.CurrentPositionNotElementStart",
      );
    }

    return _xmlReader.ReadOuterXml();
  }

  /// <summary>
  /// Reads the Inner XML at the given location.
  /// </summary>
  /// <returns>
  /// Inner XML as string.
  /// </returns>
  Future<String> ReadInnerXml() async {
    if (!IsStartElement()) {
      throw ServiceXmlDeserializationException(
        "Strings.CurrentPositionNotElementStart",
      );
    }

    return _xmlReader.ReadInnerXml();
  }

  /// <summary>
  /// Gets the XML reader for node.
  /// </summary>
  /// <returns></returns>
  Future<XmlReader> GetXmlReaderForNode() async {
    return _xmlReader.ReadSubtree();
  }

  /// <summary>
  /// Reads to the next descendant element with the specified local name and namespace.
  /// </summary>
  /// <param name="xmlNamespace">The namespace of the element you with to move to.</param>
  /// <param name="localName">The local name of the element you wish to move to.</param>
  Future<void> ReadToDescendant(
    XmlNamespace xmlNamespace,
    String localName,
  ) async {
    await _xmlReader.ReadToDescendant(
      localName,
      EwsUtilities.GetNamespaceUri(xmlNamespace),
    );
  }

  /// <summary>
  /// Gets a value indicating whether this instance has attributes.
  /// </summary>
  /// <value>
  ///     <c>true</c> if this instance has attributes; otherwise, <c>false</c>.
  /// </value>
  bool get HasAttributes => _xmlReader.AttributeCount > 0;

  /// <summary>
  /// Gets a value indicating whether current element is empty.
  /// </summary>
  /// <value>
  ///     <c>true</c> if current element is empty element; otherwise, <c>false</c>.
  /// </value>
  bool get IsEmptyElement => _xmlReader.IsEmptyElement;

  /// <summary>
  /// Gets the local name of the current element.
  /// </summary>
  /// <value>The local name of the current element.</value>
  String get LocalName => _xmlReader.LocalName;

  /// <summary>
  /// Gets the namespace prefix.
  /// </summary>
  /// <value>The namespace prefix.</value>
  String get NamespacePrefix => _xmlReader.Prefix ?? "";

  /// <summary>
  /// Gets the namespace URI.
  /// </summary>
  /// <value>The namespace URI.</value>
  String get NamespaceUri => _xmlReader.NamespaceURI ?? "";

  /// <summary>
  /// Gets the type of the node.
  /// </summary>
  /// <value>The type of the node.</value>
  XmlNodeType? get NodeType => _xmlReader.NodeType;

  /// <summary>
  /// Gets the type of the prev node.
  /// </summary>
  /// <value>The type of the prev node.</value>
  XmlNodeType? get PrevNodeType => _prevNodeType;
}
