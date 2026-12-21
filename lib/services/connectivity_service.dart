import 'dart:async';
import 'dart:io';

/// Verifica se há internet antes de gravar (RF-11), sem pacote extra:
/// uma resolução de DNS do endpoint do Gemini com tempo curto.
class ConnectivityService {
  const ConnectivityService({this.host = 'generativelanguage.googleapis.com'});

  final String host;

  Future<bool> isOnline({Duration timeout = const Duration(seconds: 3)}) async {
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
