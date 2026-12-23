import 'package:flutter/foundation.dart';

abstract interface class DataChangeNotifier {
  void dataChanged();
}

abstract interface class DataChangeSource {
  void addListener(VoidCallback listener);

  void removeListener(VoidCallback listener);
}

class DataChanges implements DataChangeNotifier, DataChangeSource {
  final _listeners = <VoidCallback>[];

  @override
  void addListener(VoidCallback listener) => _listeners.add(listener);

  @override
  void removeListener(VoidCallback listener) => _listeners.remove(listener);

  @override
  void dataChanged() {
    for (final listener in List.of(_listeners)) {
      listener();
    }
  }
}
