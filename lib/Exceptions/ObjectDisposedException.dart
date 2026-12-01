import 'package:ews/Exceptions/InvalidOperationException.dart';

class ObjectDisposedException extends InvalidOperationException {
  ObjectDisposedException(super.errorMessage);
}
