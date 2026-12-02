///*
library;

import 'package:ews/Core/EwsServiceXmlReader.dart';
import 'package:ews/Core/ExchangeService.dart';
import 'package:ews/Xml/XmlReader.dart';

//    import 'package:ews/Core/EwsServiceXmlReader.dart';
//import 'package:ews/Core/ExchangeService.dart';
//import 'package:ews/Xml/XmlReader.dart';
//
///// <summary>
//    /// Represents an xml reader used by the ExchangeService to parse multi-response streams,
//    /// such as GetStreamingEvents.
//    /// </summary>
//    /// <remarks>
//    /// Necessary because the basic EwsServiceXmlReader does not
//    /// use normalization, and in order to turn normalization off, it is
//    /// necessary to use an XmlTextReader, which does not allow the ConformanceLevel.Auto that
//    /// a multi-response stream requires.
//    /// If ever there comes a time we need to deal with multi-response streams with user-generated
//    /// content, we will need to tackle that parsing problem separately.
//    /// </remarks>
class EwsServiceMultiResponseXmlReader extends EwsServiceXmlReader {
  //
  //
  //
  //
  //        /// <summary>
  //        /// Initializes a new instance of the <see cref="EwsServiceMultiResponseXmlReader"/> class.
  //        /// </summary>
  //        /// <param name="stream">The stream.</param>
  //        /// <param name="service">The service.</param>
  EwsServiceMultiResponseXmlReader(
    super.xmlReader,
    ExchangeService super.service,
  );
  //
  //        /// <summary>
  //        /// Creates a new instance of the <see cref="EwsServiceMultiResponseXmlReader"/> class.
  //        /// </summary>
  //        /// <param name="stream">The stream.</param>
  //        /// <param name="service">The service.</param>
  //        /// <returns>an instance of EwsServiceMultiResponseXmlReader wrapped around the input stream.</returns>
  //   static EwsServiceMultiResponseXmlReader Create(
  //       Stream stream, ExchangeService service) {
  //     EwsServiceMultiResponseXmlReader reader =
  //         new EwsServiceMultiResponseXmlReader(stream, service);
  //
  //     return reader;
  //   }

  static Future<EwsServiceMultiResponseXmlReader> Create(
    Stream<List<int>> stream,
    ExchangeService service,
  ) async {
    final xmlReader = await XmlReader.Create(stream);
    return EwsServiceMultiResponseXmlReader(xmlReader, service);
  }

  // C# CreateXmlReader/InitializeXmlReader build an XmlReader with
  // ConformanceLevel.Auto (several SOAP envelopes on one stream) and the same
  // ignore-comments/whitespace settings; XmlReader.Create already reads
  // multiple top-level elements and normalizes the events that way.
}
