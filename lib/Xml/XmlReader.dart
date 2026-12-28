import 'dart:convert';

import 'package:async/async.dart';
import 'package:ews/Exceptions/ArgumentException.dart';
import 'package:ews/Exceptions/NotImplementedException.dart';
import 'package:ews/Xml/XmlNodeType.dart' as xml;
import 'package:html_unescape/html_unescape.dart';
import 'package:ktx/collections.dart';
import 'package:ktx/strings.dart';
import 'package:xml/xml.dart';
import 'package:xml/xml_events.dart';

class XmlReader {
  late StreamQueue<List<XmlEvent>> _queue;
  final _htmlUnescape = HtmlUnescape();
  final _namespaces = <Map<String, String>>[];
  var _isStarted = false;
  var _isFinished = false;
  Iterator<XmlEvent>? _events;
  XmlEvent? _previous;
  XmlEvent? _current;

  XmlReader(Stream<String> inputStream, {String? chunkedTextElement}) {
    _queue = StreamQueue(
      inputStream
          // Entities are left undecoded (text and attribute values keep their
          // escaped source form) and are decoded once when a value is read.
          .toXmlEvents(entityMapping: const XmlNullEntityMapping())
          .transform(
            XmlNormalizeEvents(chunkedTextElement: chunkedTextElement),
          ),
    );
  }

  /// Creates a reader over already parsed (normalized) [events], resolving
  /// prefixes that are not declared inside them through [inheritedNamespaces].
  XmlReader._fromEvents(
    List<XmlEvent> events,
    Map<String, String> inheritedNamespaces,
  ) {
    _queue = StreamQueue(Stream.value(events));
    _namespaces.add(inheritedNamespaces);
  }

  /// The text value of the current node (empty for non-text nodes), like
  /// .NET XmlReader.Value.
  String get Value {
    final current = _current;
    return current is XmlTextEvent ? _htmlUnescape.convert(current.value) : "";
  }

  xml.XmlNodeType? get NodeType {
    if (!_isStarted || _isFinished) {
      return null;
    }
    switch (_current!.nodeType) {
      case XmlNodeType.TEXT:
        return xml.XmlNodeType.Text;
      case XmlNodeType.ELEMENT:
        if (_current is XmlStartElementEvent) {
          return xml.XmlNodeType.Element;
        } else if (_current is XmlEndElementEvent) {
          return xml.XmlNodeType.EndElement;
        } else {
          throw ArgumentException("Unexpected $_current element");
        }
        break;
      case XmlNodeType.ATTRIBUTE:
        break;
      case XmlNodeType.CDATA:
        // TODO: Handle this case.
        break;
      case XmlNodeType.PROCESSING:
        return xml.XmlNodeType.XmlDeclaration;
      case XmlNodeType.COMMENT:
        // TODO: Handle this case.
        break;
      case XmlNodeType.DOCUMENT:
        // TODO: Handle this case.
        break;
      case XmlNodeType.DOCUMENT_FRAGMENT:
        // TODO: Handle this case.
        break;
      case XmlNodeType.DOCUMENT_TYPE:
        // TODO: Handle this case.
        break;
      case XmlNodeType.DECLARATION:
        return xml.XmlNodeType.XmlDeclaration;
      case XmlNodeType.ENTITY:
      case XmlNodeType.NAMESPACE:
      case XmlNodeType.NOTATION:
        break;
    }
    throw NotImplementedException("Can't convert NodeType of $_current");
  }

  String get Name {
    XmlEvent event = _current!;
    if (event is XmlStartElementEvent) {
      return event.name;
    } else if (event is XmlEndElementEvent) {
      return event.name;
    } else {
      throw ArgumentException("Can't retrieve Name for $event");
    }
  }

  String? _resolvePrefix(String prefix) =>
      _namespaces.reversed.firstNotNullOfOrNull((scope) => scope[prefix]);

  String? get NamespaceURI {
    if (_namespaces.isEmpty) return null;
    final prefix = Prefix;
    if (prefix == null) return _resolvePrefix("xmlns");
    return _resolvePrefix(prefix) ?? _resolvePrefix("xmlns");
  }

  String? get Prefix {
    XmlEvent event = _current!;
    if (event is XmlStartElementEvent) {
      return event.namespacePrefix;
    } else if (event is XmlEndElementEvent) {
      return event.namespacePrefix;
    } else {
      throw ArgumentException("Can't retrieve Prefix for $event");
    }
  }

  String get LocalName {
    XmlEvent event = _current!;
    if (event is XmlStartElementEvent) {
      return event.localName;
    } else if (event is XmlEndElementEvent) {
      return event.localName;
    } else if (event is XmlTextEvent) {
      return "#text";
    } else {
      throw ArgumentException("Can't retrieve LocalName for $event");
    }
  }

  bool get IsEmptyElement {
    final event = (_current as XmlStartElementEvent);
    return event.isSelfClosing;
  }

  int get AttributeCount {
    final event = (_current as XmlStartElementEvent);
    return event.attributes.length;
  }

  Future<bool> Read() async {
    if (_isFinished) return false;
    _isStarted = true;
    // Walk each chunk without copying it or shifting the remaining events.
    while (_events?.moveNext() != true) {
      _events = null;
      if (!await _queue.hasNext) {
        _isFinished = true;
        return false;
      }
      _events = (await _queue.next).iterator;
    }
    _current = _events!.current;
    _parseAttributesAndNamespaces();
    return true;
  }

  void _parseAttributesAndNamespaces() {
    final previous = _previous;
    // A self-closing start element has no end event, so its scope ends with it.
    if (previous is XmlEndElementEvent ||
        (previous is XmlStartElementEvent && previous.isSelfClosing)) {
      _namespaces.removeLast();
    }
    if (_current case XmlStartElementEvent(:final attributes)) {
      Map<String, String>? declarations;
      for (final attr in attributes) {
        if (attr.namespacePrefix == "xmlns" || attr.name == "xmlns") {
          (declarations ??= {})[attr.localName] = attr.value;
        }
      }
      _namespaces.add(declarations ?? const {});
    }
    _previous = _current;
  }

  String? GetAttribute(String attributeName) {
    return _unescapeAttribute(
      (_current as XmlStartElementEvent).attributes
          .find((attr) => attr.localName == attributeName)
          ?.value,
    );
  }

  // The event decoder runs without an entity mapping, so attribute values
  // still contain entity references (e.g. `&amp;`); decode them like text.
  String? _unescapeAttribute(String? value) =>
      value == null || !value.contains('&')
      ? value
      : _htmlUnescape.convert(value);

  String? GetAttributeWithNamespace(String attributeName, String namespace) {
    final attributes = (_current as XmlStartElementEvent).attributes;
    final match = attributes.find((attr) {
      if (attr.localName != attributeName) return false;
      // Only the prefix on this attribute matters. The default namespace
      // applies to elements, never to unprefixed attributes.
      final prefix = attr.namespacePrefix;
      return prefix == null
          ? namespace.isEmpty
          : _resolvePrefix(prefix) == namespace;
    });
    return _unescapeAttribute(match?.value);
  }

  Future<String> ReadString() async {
    if (_current is XmlStartElementEvent &&
        (_current as XmlStartElementEvent).isSelfClosing) {
      return "";
    } else {
      if (_current is XmlStartElementEvent) {
        await Read();
      }
      // An element written as <a></a> has no text node: like .NET
      // XmlReader.ReadString, return "" and stay on the end element.
      if (_current is XmlEndElementEvent) {
        return "";
      }
      final buffer = StringBuffer();
      do {
        buffer.write((_current as XmlTextEvent).value);
      } while (await Read() && _current is XmlTextEvent);
      return _htmlUnescape.convert(buffer.toString());
    }
  }

  /// Reads all the content of the current element, including markup, as a
  /// string, like .NET XmlReader.ReadInnerXml. The reader is left on the node
  /// after the element's end tag. Returns "" when not positioned on an element.
  Future<String> ReadInnerXml() async {
    if (_current is! XmlStartElementEvent) {
      return "";
    }
    final inherited = _inScopeNamespaces();
    final events = await _readElementEvents();
    await Read();
    final inner = events.length > 2
        ? events.sublist(1, events.length - 1)
        : <XmlEvent>[];
    return _serialize(inner, inherited);
  }

  /// Reads the current element, including its own markup, as a string, like
  /// .NET XmlReader.ReadOuterXml. The reader is left on the node after the
  /// element's end tag. Returns "" when not positioned on an element.
  Future<String> ReadOuterXml() async {
    if (_current is! XmlStartElementEvent) {
      return "";
    }
    final inherited = _inScopeNamespaces(excludeCurrent: true);
    final events = await _readElementEvents();
    await Read();
    return _serialize(events, inherited);
  }

  /// Returns a new reader over the current element and all its descendants,
  /// like .NET XmlReader.ReadSubtree. This reader is left on the element's end
  /// tag (or on the element itself when it is empty). The returned reader
  /// starts before the element: its first Read() moves to it.
  Future<XmlReader> ReadSubtree() async {
    if (_current is! XmlStartElementEvent) {
      throw ArgumentException("ReadSubtree requires an element node");
    }
    final inherited = _inScopeNamespaces(excludeCurrent: true);
    final events = await _readElementEvents();
    return XmlReader._fromEvents(events, inherited);
  }

  /// Advances to the next descendant element with the given local name and
  /// namespace URI, like .NET XmlReader.ReadToDescendant. Returns false (and
  /// leaves the reader on the current element's end tag) when there is none.
  Future<bool> ReadToDescendant(String localName, String namespaceUri) async {
    bool matches() =>
        _current is XmlStartElementEvent &&
        LocalName == localName &&
        (NamespaceURI ?? "") == namespaceUri;

    if (!_isStarted) {
      while (await Read()) {
        if (matches()) {
          return true;
        }
      }
      return false;
    }
    final current = _current;
    if (current is! XmlStartElementEvent || current.isSelfClosing) {
      return false;
    }
    var depth = 0;
    while (await Read()) {
      final event = _current;
      if (event is XmlStartElementEvent) {
        if (matches()) {
          return true;
        }
        if (!event.isSelfClosing) {
          depth++;
        }
      } else if (event is XmlEndElementEvent) {
        if (depth == 0) {
          return false;
        }
        depth--;
      }
    }
    return false;
  }

  /// Consumes the current element and returns its events, from the start tag
  /// to the matching end tag (just the start tag for an empty element). The
  /// reader is left on the last returned event.
  Future<List<XmlEvent>> _readElementEvents() async {
    final start = _current as XmlStartElementEvent;
    final events = <XmlEvent>[start];
    if (start.isSelfClosing) {
      return events;
    }
    var depth = 1;
    while (depth > 0) {
      if (!await Read()) {
        throw XmlParserException("Unexpected end of XML document");
      }
      final event = _current!;
      events.add(event);
      if (event is XmlStartElementEvent && !event.isSelfClosing) {
        depth++;
      } else if (event is XmlEndElementEvent) {
        depth--;
      }
    }
    return events;
  }

  /// Merge the scopes from outermost to innermost so inner declarations win.
  Map<String, String> _inScopeNamespaces({bool excludeCurrent = false}) {
    final result = <String, String>{};
    final count = _namespaces.length - (excludeCurrent ? 1 : 0);
    for (var i = 0; i < count; i++) {
      result.addAll(_namespaces[i]);
    }
    return result;
  }

  /// Serializes [events] back to markup. Text and attribute values are kept
  /// in their escaped source form. Namespace prefixes used in the fragment but
  /// declared outside of it are declared on its top-level elements (as .NET
  /// does), so the result is a well-formed, self-contained fragment.
  static String _serialize(
    List<XmlEvent> events,
    Map<String, String> inheritedNamespaces,
  ) {
    final declared = <String>{};
    final used = <String>{};
    for (final event in events) {
      if (event is XmlStartElementEvent) {
        used.add(event.namespacePrefix ?? "xmlns");
        for (final attribute in event.attributes) {
          final prefix = attribute.namespacePrefix;
          if (attribute.name == "xmlns") {
            declared.add("xmlns");
          } else if (prefix == "xmlns") {
            declared.add(attribute.localName);
          } else if (prefix != null && prefix != "xml") {
            used.add(prefix);
          }
        }
      }
    }
    final missing = <String, String>{
      for (final prefix in used)
        if (!declared.contains(prefix) &&
            inheritedNamespaces.containsKey(prefix))
          prefix: inheritedNamespaces[prefix]!,
    };

    final buffer = StringBuffer();
    var depth = 0;
    for (final event in events) {
      if (event is XmlStartElementEvent) {
        buffer.write("<${event.name}");
        if (depth == 0) {
          missing.forEach((prefix, uri) {
            final name = prefix == "xmlns" ? "xmlns" : "xmlns:$prefix";
            buffer.write(' $name="${_escapeAttribute(uri)}"');
          });
        }
        for (final attribute in event.attributes) {
          final quote = attribute.attributeType.token;
          buffer.write(" ${attribute.name}=$quote${attribute.value}$quote");
        }
        if (event.isSelfClosing) {
          buffer.write(" />");
        } else {
          buffer.write(">");
          depth++;
        }
      } else if (event is XmlEndElementEvent) {
        buffer.write("</${event.name}>");
        depth--;
      } else if (event is XmlTextEvent) {
        buffer.write(event.value);
      }
    }
    return buffer.toString();
  }

  static String _escapeAttribute(String value) => value
      .replaceAll("&", "&amp;")
      .replaceAll("<", "&lt;")
      .replaceAll('"', "&quot;");

  static Future<XmlReader> Create(
    Stream<List<int>> inputStream, {
    String? chunkedTextElement,
  }) async {
    return XmlReader(
      inputStream.transform(utf8.decoder),
      chunkedTextElement: chunkedTextElement,
    );
  }
}

/// A converter that normalizes sequences of [XmlEvent] objects, like the
/// .NET XmlReaderSettings EWS uses (IgnoreWhitespace, IgnoreComments,
/// IgnoreProcessingInstructions):
/// - adjacent text (and CDATA) events are merged, also across chunks, into a
///   single [XmlTextEvent] whose value is the escaped source text;
/// - whitespace-only text (e.g. the indentation of pretty-printed responses)
///   and text outside the root element are dropped;
/// - comments, processing instructions and doctype declarations are dropped.
class XmlNormalizeEvents extends XmlListConverter<XmlEvent, XmlEvent> {
  /// Emit text inside this element as it arrives, for large binary fields.
  /// As with other text, whitespace-only events are ignored.
  final String? chunkedTextElement;

  const XmlNormalizeEvents({this.chunkedTextElement});

  @override
  ChunkedConversionSink<List<XmlEvent>> startChunkedConversion(
    Sink<List<XmlEvent>> sink,
  ) => _XmlNormalizeEventsSink(sink, chunkedTextElement);
}

class _XmlNormalizeEventsSink implements ChunkedConversionSink<List<XmlEvent>> {
  _XmlNormalizeEventsSink(this.sink, this._chunkedTextElement);

  int _nestingLevel = 0;
  final String? _chunkedTextElement;
  bool _chunked = false;

  final Sink<List<XmlEvent>> sink;
  final List<XmlEvent> buffer = <XmlEvent>[];

  /// Text seen since the last non-text event (escaped source form).
  final StringBuffer _pendingText = StringBuffer();
  bool _hasPendingText = false;

  @override
  void add(List<XmlEvent> chunk) {
    for (final xmlEvent in chunk) {
      if (xmlEvent is XmlTextEvent) {
        _addText(xmlEvent.value);
      } else if (xmlEvent is XmlCDATAEvent) {
        _addText(_escapeText(xmlEvent.value));
      } else if (xmlEvent is XmlCommentEvent ||
          xmlEvent is XmlProcessingEvent ||
          xmlEvent is XmlDoctypeEvent) {
        // Ignored, like .NET IgnoreComments/IgnoreProcessingInstructions.
      } else {
        _flushText();
        _chunked =
            _chunkedTextElement != null &&
            xmlEvent is XmlStartElementEvent &&
            !xmlEvent.isSelfClosing &&
            xmlEvent.localName == _chunkedTextElement;
        if (xmlEvent is XmlStartElementEvent && !xmlEvent.isSelfClosing) {
          _nestingLevel++;
        } else if (xmlEvent is XmlEndElementEvent) {
          _nestingLevel--;
        }
        buffer.add(xmlEvent);
      }
    }
    // Keep ordinary text together, but let binary decoders start immediately.
    if (_chunked) _flushText(partial: true);
    if (buffer.isNotEmpty) {
      sink.add(buffer.toList(growable: false));
      buffer.clear();
    }
  }

  void _addText(String text) {
    if (_nestingLevel > 0) {
      _pendingText.write(text);
      _hasPendingText = true;
    }
  }

  void _flushText({bool partial = false}) {
    if (!_hasPendingText) {
      return;
    }
    var text = _pendingText.toString();
    _pendingText.clear();
    _hasPendingText = false;
    if (partial) {
      // The decoder leaves entities escaped. Keep a split reference such as
      // "&#1" + "0;" together so the reader can unescape it exactly once.
      final start = text.lastIndexOf('&');
      // Bound the carry so an unclosed reference cannot buffer the whole file.
      if (start >= 0 &&
          text.length - start <= 32 &&
          !text.contains(';', start)) {
        _addText(text.substring(start));
        text = text.substring(0, start);
      }
    }
    if (text.isNotBlank()) {
      buffer.add(XmlTextEvent(text));
    }
  }

  static String _escapeText(String value) => value
      .replaceAll("&", "&amp;")
      .replaceAll("<", "&lt;")
      .replaceAll(">", "&gt;");

  @override
  void close() {
    _flushText();
    if (buffer.isNotEmpty) {
      sink.add(buffer.toList(growable: false));
      buffer.clear();
    }
    sink.close();
  }
}

abstract class XmlListConverter<S, T> extends Converter<List<S>, List<T>> {
  const XmlListConverter();

  @override
  List<T> convert(List<S> input) {
    final list = <T>[];
    final sink = ConversionSink<List<T>>(list.addAll);
    startChunkedConversion(sink)
      ..add(input)
      ..close();
    return list;
  }
}

/// A sink that executes [callback] for each addition.
class ConversionSink<T> implements Sink<T> {
  void Function(T data) callback;

  ConversionSink(this.callback);

  @override
  void add(T data) => callback(data);

  @override
  void close() {}
}
