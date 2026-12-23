import 'package:flutter/foundation.dart';

import 'package:clt/features/settings/data/profile_repository.dart';

class ProfileController extends ChangeNotifier {
  ProfileController(this._repository);

  final ProfileRepository _repository;

  String? userName;

  Future<void> load() async {
    userName = await _repository.userName();
    notifyListeners();
  }

  Future<void> setUserName(String name) async {
    await _repository.setUserName(name);
    final value = name.trim();
    userName = value.isEmpty ? null : value;
    notifyListeners();
  }
}
