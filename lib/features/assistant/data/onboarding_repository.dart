abstract interface class OnboardingRepository {
  Future<bool> isDone();

  Future<void> markDone();
}
