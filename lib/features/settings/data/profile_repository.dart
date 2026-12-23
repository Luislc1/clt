abstract interface class ProfileRepository {
  Future<String?> userName();

  Future<void> setUserName(String name);
}
