import 'dart:async';
import 'dart:convert';

import 'package:ews/Exceptions/ArgumentException.dart';
import 'package:ktx/strings.dart';
import 'package:xml/xml.dart'
    show
        XmlAttribute,
        XmlAttributeType,
        XmlCDATA,
        XmlComment,
        XmlDocument,
        XmlDocumentFragment,
        XmlElement,
        XmlName,
        XmlNode,
        XmlProcessing,
        XmlText;

const String xml = 'xml';
const String xmlUri = 'http://www.w3.org/XML/1998/namespace';
const String xmlns = 'xmlns';

class XmlWriter {
  final builder = XmlBuilder();
  final StreamConsumer<List<int>>? _output;

  XmlWriter(this._output) {
    builder.processing('xml', 'version="1.0" encoding="utf-8"');
  }

  Future<void> Close() {
    return _output!.close();
  }

  Future<void> Flush() async {
    for (final (node, readValue) in builder._pendingValues) {
      node.value = await readValue();
    }
    builder._pendingValues.clear();
    final xml = builder.build().toString();
    List<int> data = utf8.encode(xml);
    await _output!.addStream(Stream.fromIterable([data]));
  }

  void WriteStartElement({String? prefix, String? localName, String? ns}) {
    builder.startElement("$prefix:$localName", namespaces: {ns: prefix});
  }

  void WriteEndElement() {
    builder.endElement();
  }

  void WriteValue(String? value) {
    builder.text(value);
  }

  /// Reserves the current element's text while the SOAP tree is built
  /// synchronously. Read sources in document order when the writer flushes.
  void WriteDeferredValue(Future<String> Function() readValue) {
    builder._deferText(readValue);
  }

  void WriteAttributeString({
    String? prefix,
    String? localName,
    String? ns,
    String? value,
  }) {
    builder.attribute("$prefix:$localName", value, namespace: ns);
  }

  void WriteAttributeStringJust(String localName, String? stringValue) {
    builder.attribute(localName, stringValue);
  }
}

final NamespaceData xmlData = NamespaceData(xml, true);

/// A builder to create XML trees with code.
class XmlBuilder {
  /// If [optimizeNamespaces] is true, the builder will perform some
  /// namespace optimization.
  ///
  /// This means that
  ///  - namespaces that are defined in an element but are never used in this
  ///    element or its children will not be included in the document;
  ///  - namespaces that are defined in an element but are already defined in
  ///    one of the ancestors of the element will not be included again.
  final bool optimizeNamespaces;

  /// The current node stack of this builder.
  final List<XmlNodeBuilder> _stack = List.from([XmlDocumentBuilder()]);
  final _pendingValues = <(XmlText, Future<String> Function())>[];

  /// Construct a new [XmlBuilder].
  ///
  /// For the meaning of the [optimizeNamespaces] parameter, read the
  /// documentation of the [optimizeNamespaces] property.
  XmlBuilder({this.optimizeNamespaces = false});

  void _deferText(Future<String> Function() readValue) {
    final node = XmlText('');
    _stack.last.children.add(node);
    _pendingValues.add((node, readValue));
  }

  /// Adds a [XmlText] node with the provided [text].
  ///
  /// For example, to generate the text _Hello World_ one would write:
  ///
  ///     builder.text('Hello World');
  ///
  void text(Object? text) {
    final children = _stack.last.children;
    if (children.isNotEmpty &&
        children.last is XmlText &&
        (_pendingValues.isEmpty || children.last != _pendingValues.last.$1)) {
      // Merge consecutive text nodes into one
      final previous = children.removeLast();
      children.add(XmlText('${(previous as XmlText).value}${text.toString()}'));
    } else {
      children.add(XmlText(text.toString()));
    }
  }

  /// Adds a [XmlCDATA] node with the provided [text].
  ///
  /// For example, to generate a CDATA element with the text _Hello World_
  /// one would write:
  ///
  ///     builder.cdata('Hello World');
  ///
  void cdata(Object text) {
    _stack.last.children.add(XmlCDATA(text.toString()));
  }

  /// Adds a [XmlProcessing] node with the provided [target] and [text].
  ///
  /// For example, to generate a processing element with the _xml_ and the
  /// attribute _version="1.0"_ one would write:
  ///
  ///     builder.processing('xml', 'version="1.0"');
  ///
  void processing(String target, Object text) {
    _stack.last.children.add(XmlProcessing(target, text.toString()));
  }

  /// Adds a [XmlComment] node with the provided [text].
  ///
  /// For example, to generate a comment with the text _Hello World_ one
  /// would write:
  ///
  ///     builder.comment('Hello World');
  ///
  void comment(Object text) {
    _stack.last.children.add(XmlComment(text.toString()));
  }

  /// Adds a [XmlElement] node with the provided tag [name].
  ///
  /// If a [namespace] URI is provided, the prefix is looked up, verified and
  /// combined with the given tag [name].
  ///
  /// If a map of [namespaces] is provided the uri-prefix pairs are added to the
  /// element declaration, see also [XmlBuilder.namespace].
  ///
  /// If a map of [attributes] is provided the name-value pairs are added to the
  /// element declaration, see also [XmlBuilder.attribute].
  ///
  /// Finally, [nest] is used to further customize the element and to add its
  /// children. Typically this is a [Function] that defines elements using the
  /// same builder object. For convenience `nest` can also be a valid [XmlNode],
  /// a string or another common object that will be converted to a string and
  /// added as a text node.
  ///
  /// For example, to generate an element with the tag _message_ and the
  /// contained text _Hello World_ one would write:
  ///
  ///     builder.element('message', nest: 'Hello World');
  ///
  /// To add multiple child elements one would use:
  ///
  ///     builder.element('message', nest: () {
  ///       builder..text('Hello World')
  ///              ..element('break');
  ///     });
  ///
  void startElement(
    String name, {
    String? namespace,
    Map<String?, String?> namespaces = const {},
    Map<String, String> attributes = const {},
    bool isSelfClosing = true,
    Object? nest,
  }) {
    final element = XmlElementBuilder();
    element.name = _buildName(name, namespace);
    element.isSelfClosing = isSelfClosing;
    _stack.add(element);
    namespaces.forEach(this.namespace);
    attributes.forEach(attribute);
  }

  void endElement() {
    XmlElementBuilder element = _stack.last as XmlElementBuilder;
    if (optimizeNamespaces) {
      // Remove unused namespaces: The reason we first add them and then remove
      // them again is to keep the order in which they have been added.
      element.namespaces.forEach((uri, meta) {
        if (!meta.used) {
          final name = meta.name;
          final attribute = element.attributes.firstWhere(
            (attribute) => attribute.name == name,
          );
          element.attributes.remove(attribute);
        }
      });
    }
    _stack.removeLast();
    _stack.last.children.add(element.build());
  }

  /// Adds a [XmlAttribute] node with the provided [name] and [value].
  ///
  /// If a [namespace] URI is provided, the prefix is looked up, verified
  /// and combined with the given attribute [name].
  ///
  /// To generate an element with the tag _message_ and the
  /// attribute _lang="en"_ one would write:
  ///
  ///     builder.element('message', nest: () {
  ///        builder.attribute('lang', 'en');
  ///     });
  ///
  void attribute(
    String name,
    Object? value, {
    String? namespace,
    XmlAttributeType? attributeType,
  }) {
    if (!_stack.last.attributes.any((attr) => attr.name.qualified == name)) {
      final attribute = XmlAttribute(
        _buildName(name, namespace),
        value.toString(),
        attributeType ?? XmlAttributeType.DOUBLE_QUOTE,
      );
      _stack.last.attributes.add(attribute);
    }
  }

  /// Binds a namespace [prefix] to the provided [uri]. The [prefix] can be
  /// omitted to declare a default namespace. Throws an [ArgumentException] if
  /// the [prefix] is invalid or conflicts with an existing declaration.
  void namespace(String? uri, [String? prefix]) {
    if (prefix == xmlns || prefix == xml) {
      throw ArgumentException('The "$prefix" prefix cannot be bound.');
    }
    if (optimizeNamespaces &&
        _stack.any(
          (builder) =>
              builder.namespaces.containsKey(uri) &&
              builder.namespaces[uri]!.prefix == prefix,
        )) {
      // namespace prefix already correctly specified in an ancestor
      return;
    }
    if (_stack.last.namespaces.values.any((meta) => meta.prefix == prefix)) {
      throw ArgumentException(
        'The "$prefix" prefix conflicts with existing binding.',
      );
    }
    final meta = NamespaceData(prefix, false);
    _stack.last.attributes.add(
      XmlAttribute(meta.name, uri!, XmlAttributeType.DOUBLE_QUOTE),
    );
    _stack.last.namespaces[uri] = meta;
  }

  /// Return the resulting [XmlNode].
  XmlNode build() => _stack.last.build();

  // Internal method to build a name.
  XmlName _buildName(String name, String? uri) {
    if (uri != null && uri.isNotEmpty) {
      final meta = _lookup(uri)!;
      meta.used = true;
      return XmlName.parts(name, prefix: meta.prefix);
    } else {
      return XmlName.parse(name);
    }
  }

  // Internal method to lookup an namespace prefix.
  NamespaceData? _lookup(String uri) {
    final builder = _stack.lastWhere(
      (builder) => builder.namespaces.containsKey(uri),
      orElse:
          (() => throw ArgumentException('Undefined namespace: $uri'))
              as XmlNodeBuilder Function()?,
    );
    return builder.namespaces[uri];
  }

  // Internal method to add children to the current element.
  void _insert(Object value) {
    if (value is Function) {
      value();
    } else if (value is Iterable) {
      value.forEach(_insert as void Function(dynamic));
    } else if (value is XmlNode) {
      if (value is XmlText) {
        // Text nodes need to be unwrapped for merging.
        text(value.value);
      } else if (value is XmlAttribute) {
        // Attributes must be copied and added to the attributes list.
        _stack.last.attributes.add(value.copy());
      } else if (value is XmlDocumentFragment) {
        // Document fragments need to be unwrapped.
        value.children.forEach(_insert);
      } else if (value is XmlElement ||
          value is XmlText ||
          value is XmlCDATA ||
          value is XmlComment ||
          value is XmlProcessing) {
        // All other valid nodes must be copied and added to the children list.
        _stack.last.children.add(value.copy());
      } else {
        throw ArgumentException(
          'Unable to add element of type ${value.nodeType}',
        );
      }
    } else {
      text(value.toString());
    }
  }
}

class NamespaceData {
  final String? prefix;
  bool used;

  NamespaceData(this.prefix, [this.used = false]);

  XmlName get name => prefix.isNullOrEmpty()
      ? XmlName.parts(xmlns)
      : XmlName.parts(prefix!, prefix: xmlns);
}

abstract class XmlNodeBuilder {
  Map<String?, NamespaceData> get namespaces;

  List<XmlAttribute> get attributes;

  List<XmlNode> get children;

  XmlNode build();
}

class XmlDocumentBuilder extends XmlNodeBuilder {
  @override
  final Map<String?, NamespaceData> namespaces = {xmlUri: xmlData};

  @override
  List<XmlAttribute> get attributes {
    throw ArgumentException(
      'Unable to define attributes at the document level.',
    );
  }

  @override
  final List<XmlNode> children = [];

  @override
  XmlNode build() => XmlDocument(children);
}

class XmlElementBuilder extends XmlNodeBuilder {
  @override
  final Map<String?, NamespaceData> namespaces = {};

  @override
  final List<XmlAttribute> attributes = [];

  @override
  final List<XmlNode> children = [];

  bool isSelfClosing = true;

  late XmlName name;

  @override
  XmlNode build() => XmlElement(name, attributes, children, isSelfClosing);
}
