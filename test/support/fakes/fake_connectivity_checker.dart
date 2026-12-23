import 'package:clt/core/network/connectivity_checker.dart';

class FakeConnectivityChecker implements ConnectivityChecker {
  bool online = true;

  @override
  Future<bool> isOnline() async => online;
}
