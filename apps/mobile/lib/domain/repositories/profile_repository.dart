import '../models/profile.dart';

abstract interface class ProfileRepository {
  Future<Profile?> loadProfile();
  Future<void> saveProfile(Profile profile);
}
