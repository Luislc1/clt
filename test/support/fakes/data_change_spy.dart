import 'package:clt/core/events/data_changes.dart';

class DataChangeSpy implements DataChangeNotifier {
  int count = 0;

  @override
  void dataChanged() => count++;
}
