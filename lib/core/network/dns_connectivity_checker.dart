import 'dart:async';
import 'dart:io';

import 'package:clt/core/network/connectivity_checker.dart';

class DnsConnectivityChecker implements ConnectivityChecker {
  const DnsConnectivityChecker({
    this.host = 'generativelanguage.googleapis.com',
    this.timeout = const Duration(seconds: 3),
  });

  final String host;
  final Duration timeout;

  @override
  Future<bool> isOnline() async {
    try {
      final result = await InternetAddress.lookup(host).timeout(timeout);
      return result.isNotEmpty && result.first.rawAddress.isNotEmpty;
    } on SocketException {
      return false;
    } on TimeoutException {
      return false;
    }
  }
}
