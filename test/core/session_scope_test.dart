import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giftbox/core/location/location_service.dart';
import 'package:giftbox/core/session/session_scope.dart';
import 'package:giftbox/features/auth/domain/app_user.dart';
import 'package:giftbox/features/auth/presentation/auth_controller.dart';
import 'package:giftbox/features/giftbox/data/giftbox_repository.dart';
import 'package:giftbox/features/auth/domain/gender.dart';
import 'package:giftbox/features/giftbox/domain/giftbox.dart';

/// Counts how many times the map was actually asked.
class _CountingGiftboxRepository extends MockGiftboxRepository {
  int nearbyCalls = 0;

  @override
  Future<List<Giftbox>> nearby({
    required double latitude,
    required double longitude,
    Gender? creatorGender,
  }) {
    nearbyCalls++;
    return super.nearby(
      latitude: latitude,
      longitude: longitude,
      creatorGender: creatorGender,
    );
  }
}

/// A fix that always lands, so the test is about the session and nothing else.
class _StubLocationService extends LocationService {
  @override
  Future<UserLocation> currentLocation() async => const UserLocation(
    latitude: 41,
    longitude: 29,
    status: LocationStatus.granted,
  );
}

AppUser _user(String id) => AppUser(
  id: id,
  username: 'u$id',
  displayName: 'User $id',
  email: '$id@example.test',
  phoneNumber: '+900000000$id',
  friendCode: 'CODE$id',
);

/// Stands in for the auth controller: who is signed in, and nothing else.
final _signedIn = StateProvider<AppUser?>((ref) => _user('1'));

void main() {
  late _CountingGiftboxRepository repository;
  late ProviderContainer container;

  void signIn(AppUser? user) {
    container.read(_signedIn.notifier).state = user;
  }

  setUp(() {
    repository = _CountingGiftboxRepository();

    container = ProviderContainer(
      overrides: [
        giftboxRepositoryProvider.overrideWithValue(repository),
        locationServiceProvider.overrideWithValue(_StubLocationService()),
        currentUserProvider.overrideWith((ref) => ref.watch(_signedIn)),
      ],
    );

    // Alive for the whole test, the way it is alive for the whole app.
    container.listen(sessionScopeProvider, (_, __) {}, fireImmediately: true);
  });

  tearDown(() => container.dispose());

  test('the map is read once while the same person stays signed in', () async {
    await container.read(nearbyGiftboxesProvider.future);
    await container.read(nearbyGiftboxesProvider.future);

    expect(repository.nearbyCalls, 1);
  });

  test('signing in as someone else throws the cached map away', () async {
    await container.read(nearbyGiftboxesProvider.future);
    expect(repository.nearbyCalls, 1);

    // Delete the account, register again: a different id on the same device.
    signIn(_user('2'));
    await Future<void>.delayed(Duration.zero);

    await container.read(nearbyGiftboxesProvider.future);

    // Without this the new account is shown the old one's answer — which had
    // every nearby Giftbox filtered out as already-opened or its own, so the
    // map looks empty until something forces a refresh.
    expect(repository.nearbyCalls, 2);
  });

  test('signing out clears it too', () async {
    await container.read(nearbyGiftboxesProvider.future);

    signIn(null);
    await Future<void>.delayed(Duration.zero);
    signIn(_user('1'));
    await Future<void>.delayed(Duration.zero);

    await container.read(nearbyGiftboxesProvider.future);

    // Two changes of identity, so two fresh reads on top of the first.
    expect(repository.nearbyCalls, greaterThan(1));
  });

  test('a rebuild that does not change the person changes nothing', () async {
    await container.read(nearbyGiftboxesProvider.future);
    signIn(_user('1'));
    await Future<void>.delayed(Duration.zero);

    await container.read(nearbyGiftboxesProvider.future);

    expect(repository.nearbyCalls, 1);
  });
}
