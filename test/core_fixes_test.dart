import 'package:flutter_test/flutter_test.dart';
import 'package:mti_engineering_solution/features/auth/data/user_model.dart';
import 'package:mti_engineering_solution/features/tickets/data/ticket_model.dart';
import 'package:mti_engineering_solution/features/tickets/data/ticket_repository.dart';
import 'package:mti_engineering_solution/features/tickets/logic/tickets_cubit.dart';

class _FakeTicketRepository extends TicketRepository {
  bool shouldFail = false;
  List<TicketModel> ticketsToReturn = [];

  @override
  Future<List<TicketModel>> fetchTickets({
    String? searchTerm,
    int? status,
    int? priority,
    String? projectId,
    String? siteId,
    String? assignedToUserId,
    bool? unassignedOnly,
    String? fromDate,
    String? toDate,
    int page = 1,
    int pageSize = 20,
  }) async {
    if (shouldFail) {
      throw const TicketFetchException('تعذر الاتصال بالخادم');
    }
    return ticketsToReturn;
  }
}

void main() {
  group('UserModel role normalization & separation', () {
    test('SiteEngineer and FieldEngineer match Engineer via hasAnyRole', () {
      final siteEng = UserModel(
        id: '1',
        email: 'site@mti.com',
        fullName: 'Site Eng',
        isActive: true,
        roles: ['SiteEngineer'],
      );
      final fieldEng = UserModel(
        id: '2',
        email: 'field@mti.com',
        fullName: 'Field Eng',
        isActive: true,
        roles: ['FieldEngineer'],
      );

      expect(siteEng.isEngineer, isTrue);
      expect(siteEng.hasAnyRole(['Engineer']), isTrue);
      expect(fieldEng.hasAnyRole(['Engineer']), isTrue);
      expect(siteEng.hasAnyRole(['Accounting']), isFalse);
    });

    test('isHR is separated from isGeneralManager', () {
      final gm = UserModel(
        id: '3',
        email: 'gm@mti.com',
        fullName: 'General Manager',
        isActive: true,
        roles: ['GeneralManager'],
      );
      final hr = UserModel(
        id: '4',
        email: 'hr@mti.com',
        fullName: 'HR Specialist',
        isActive: true,
        roles: ['HR'],
      );

      expect(gm.isGeneralManager, isTrue);
      expect(gm.isHR, isFalse);
      expect(hr.isHR, isTrue);
      expect(hr.isGeneralManager, isFalse);
    });
  });

  group('TicketsCubit error handling & user cache isolation', () {
    late _FakeTicketRepository fakeRepo;
    late TicketsCubit cubit;

    setUp(() {
      fakeRepo = _FakeTicketRepository();
      cubit = TicketsCubit(repository: fakeRepo);
    });

    tearDown(() async {
      await cubit.close();
    });

    test('emits TicketsError when initial fetch fails (no fake fallback)', () async {
      fakeRepo.shouldFail = true;

      await cubit.loadTickets(userId: 'user-a');

      expect(cubit.state, isA<TicketsError>());
      expect((cubit.state as TicketsError).message, contains('تعذر الاتصال'));
    });

    test('retains stale cache on refresh failure for same user', () async {
      fakeRepo.ticketsToReturn = [
        TicketModel(
          id: 't1',
          ticketNumber: 'TCK-1',
          subject: 'Test',
          description: 'Desc',
          category: 'General',
          priority: 1,
          status: 0,
          createdAt: DateTime(2026, 1, 1),
        ),
      ];
      await cubit.loadTickets(userId: 'user-a');
      expect(cubit.state, isA<TicketsLoaded>());

      fakeRepo.shouldFail = true;
      await cubit.loadTickets(silent: true, userId: 'user-a');

      expect(cubit.state, isA<TicketsLoaded>());
      final loaded = cubit.state as TicketsLoaded;
      expect(loaded.isStale, isTrue);
      expect(loaded.tickets.length, 1);
    });

    test('does not leak cached tickets when userId changes', () async {
      fakeRepo.ticketsToReturn = [
        TicketModel(
          id: 't1',
          ticketNumber: 'TCK-1',
          subject: 'User A Ticket',
          description: 'Desc',
          category: 'General',
          priority: 1,
          status: 0,
          createdAt: DateTime(2026, 1, 1),
        ),
      ];
      await cubit.loadTickets(userId: 'user-a');
      expect(cubit.state, isA<TicketsLoaded>());

      fakeRepo.shouldFail = true;
      await cubit.loadTickets(userId: 'user-b');

      expect(cubit.state, isA<TicketsError>());
    });
  });
}
