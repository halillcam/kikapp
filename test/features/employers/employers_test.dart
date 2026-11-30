import 'package:flutter_test/flutter_test.dart';
import 'package:kikapp/features/auth/data/models/app_user.dart';
import 'package:kikapp/features/auth/data/models/listing_consent.dart';
import 'package:kikapp/features/auth/data/models/user_role.dart';
import 'package:kikapp/features/cv/data/models/user_cv.dart';
import 'package:kikapp/features/employers/cubit/employers_cubit.dart';
import 'package:kikapp/features/employers/cubit/employers_state.dart';
import 'package:kikapp/features/employers/data/repositories/employers_repository.dart';

class _FakeEmployersRepository implements EmployersRepository {
  final List<AppUser> users = [];
  final Map<String, UserCv> cvs = {};
  int fetchCalls = 0;
  int getCvCalls = 0;

  @override
  Future<ConsentedJobSeekersPage> fetchConsentedJobSeekers({
    Object? lastDoc,
    int limit = EmployersRepository.defaultPageSize,
    String? professionFilter,
  }) async {
    fetchCalls += 1;
    final filtered = users.where((user) {
      if (!user.isJobSeeker || !user.hasListingConsent) return false;
      if (professionFilter != null && professionFilter.isNotEmpty) {
        return user.professions.contains(professionFilter);
      }
      return true;
    }).toList(growable: false);

    final start = lastDoc is int ? lastDoc : 0;
    final pageItems = filtered.skip(start).take(limit).toList(growable: false);
    final nextCursor = start + pageItems.length;
    return (
      items: pageItems,
      lastDoc: nextCursor,
      hasMore: pageItems.length == limit && nextCursor < filtered.length,
    );
  }

  @override
  Future<UserCv?> getJobSeekerCv(String uid) async {
    getCvCalls += 1;
    return cvs[uid];
  }
}

void main() {
  group('EmployersCubit', () {
    late _FakeEmployersRepository repo;
    late EmployersCubit cubit;

    setUp(() {
      repo = _FakeEmployersRepository();
      cubit = EmployersCubit(employersRepository: repo);
    });

    tearDown(() => cubit.close());

    test('never queries repository when employer subscription is inactive or expired',
        () async {
      const unsubscribedEmployer = AppUser(
        uid: 'emp1',
        role: UserRole.employer,
        fullName: 'Ahmet İşveren',
        isSubscribed: false,
      );

      await cubit.loadJobSeekers(currentUser: unsubscribedEmployer);
      expect(cubit.state, isA<EmployersSubscriptionLocked>());
      expect(repo.fetchCalls, 0);

      final expiredEmployer = AppUser(
        uid: 'emp2',
        role: UserRole.employer,
        fullName: 'Süresi Dolmuş',
        isSubscribed: true,
        subscriptionEnd: DateTime.now().subtract(const Duration(days: 1)),
      );
      await cubit.loadJobSeekers(currentUser: expiredEmployer);
      expect(cubit.state, isA<EmployersSubscriptionLocked>());
      expect(repo.fetchCalls, 0);

      await cubit.loadJobSeekerCv(
        currentUser: unsubscribedEmployer,
        uid: 'js1',
      );
      expect(cubit.state, isA<EmployersSubscriptionLocked>());
      expect(repo.getCvCalls, 0);
    });

    test('paginates consented job seekers, filters by profession and loads CV detail',
        () async {
      for (var i = 1; i <= 18; i++) {
        repo.users.add(
          AppUser(
            uid: 'js$i',
            role: UserRole.jobSeeker,
            fullName: 'Aday $i',
            professions: i.isEven
                ? const ['yazilim_gelistirici']
                : const ['boyaci'],
            consentListing: ListingConsent(
              accepted: i != 18,
              acceptedAt: DateTime.utc(2026, 11, 1),
            ),
          ),
        );
      }
      repo.cvs['js1'] = const UserCv(
        uid: 'js1',
        ad: 'Aday',
        soyad: '1',
        telefon: '05321112233',
        mail: 'aday1@example.com',
      );

      final subscribedEmployer = AppUser(
        uid: 'emp1',
        role: UserRole.employer,
        fullName: 'Abone İşveren',
        isSubscribed: true,
        subscriptionEnd: DateTime.now().add(const Duration(days: 20)),
      );

      await cubit.loadJobSeekers(currentUser: subscribedEmployer);
      var loaded = cubit.state as EmployersLoaded;
      expect(loaded.jobSeekers, hasLength(15));
      expect(loaded.hasMore, isTrue);

      await cubit.loadMoreJobSeekers(currentUser: subscribedEmployer);
      loaded = cubit.state as EmployersLoaded;
      // js18 açık rıza vermediği için 17 kişi dönmeli.
      expect(loaded.jobSeekers, hasLength(17));
      expect(loaded.hasMore, isFalse);

      await cubit.loadJobSeekerCv(
        currentUser: subscribedEmployer,
        uid: 'js1',
        seeker: repo.users.first,
      );
      loaded = cubit.state as EmployersLoaded;
      expect(loaded.selectedCv?.fullName, 'Aday 1');
      expect(loaded.cvNotFound, isFalse);

      await cubit.loadJobSeekerCv(
        currentUser: subscribedEmployer,
        uid: 'js2',
        seeker: repo.users[1],
      );
      loaded = cubit.state as EmployersLoaded;
      expect(loaded.selectedCv, isNull);
      expect(loaded.cvNotFound, isTrue);

      await cubit.loadJobSeekers(
        currentUser: subscribedEmployer,
        professionFilter: 'yazilim_gelistirici',
      );
      loaded = cubit.state as EmployersLoaded;
      expect(
        loaded.jobSeekers.every(
          (u) => u.professions.contains('yazilim_gelistirici'),
        ),
        isTrue,
      );
      expect(loaded.jobSeekers.any((u) => u.uid == 'js18'), isFalse);
    });
  });
}
