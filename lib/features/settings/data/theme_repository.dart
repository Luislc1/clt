abstract interface class ThemeRepository {
  Future<bool> isDark();

  Future<void> setDark(bool dark);
}
