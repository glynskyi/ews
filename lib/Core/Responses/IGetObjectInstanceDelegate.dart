import 'package:ews/Core/ServiceObjects/ServiceObject.dart';

import '../ExchangeService.dart';

typedef IGetObjectInstanceDelegate<T extends ServiceObject> = T Function(
  ExchangeService? service,
  String xmlElementName,
);
