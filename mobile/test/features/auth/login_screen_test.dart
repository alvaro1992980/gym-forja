import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/auth/session_controller.dart';
import 'package:gym_app/core/auth/token_storage.dart';
import 'package:gym_app/core/models/enums.dart';
import 'package:gym_app/features/admin/presentation/admin_home_screen.dart';
import 'package:gym_app/features/auth/presentation/login_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fakes.dart';

void main() {
  late MockAuthRepository repo;
  late MemoryTokenStorage storage;

  setUp(() {
    repo = MockAuthRepository();
    storage = MemoryTokenStorage();
  });

  Future<void> openLogin(WidgetTester tester) async {
    await pumpGymApp(tester, repo: repo, storage: storage);
    expect(find.byType(LoginScreen), findsOneWidget);
  }

  /// Staff sign in on the "Personal" tab; members use the code (default).
  Future<void> openStaffLogin(WidgetTester tester) async {
    await openLogin(tester);
    await tester.tap(find.byKey(const Key('login.mode.staff')));
    await tester.pumpAndSettle();
  }

  Future<void> submit(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('login.submit')));
    await tester.pumpAndSettle();
  }

  testWidgets('empty form shows required errors and does not call the API', (
    tester,
  ) async {
    await openStaffLogin(tester);
    await submit(tester);
    expect(find.text(en.validationRequired), findsNWidgets(2));
    verifyNever(
      () => repo.login(
        phone: any(named: 'phone'),
        password: any(named: 'password'),
      ),
    );
  });

  testWidgets('[R-40] an invalid phone is rejected on the client', (
    tester,
  ) async {
    await openStaffLogin(tester);
    await tester.enterText(find.byKey(const Key('login.phone')), '123');
    await tester.enterText(find.byKey(const Key('login.password')), 'x');
    await submit(tester);
    expect(find.text(en.validationPhoneInvalid), findsOneWidget);
  });

  testWidgets('the password field has a show/hide toggle', (tester) async {
    await openStaffLogin(tester);
    TextField field() => tester.widget<TextField>(
      find.descendant(
        of: find.byKey(const Key('login.password')),
        matching: find.byType(TextField),
      ),
    );
    expect(field().obscureText, isTrue);
    await tester.tap(find.byTooltip(en.loginShowPassword));
    await tester.pump();
    expect(field().obscureText, isFalse);
  });

  testWidgets('[R-40] valid input logs in with the normalized phone', (
    tester,
  ) async {
    when(
      () => repo.login(
        phone: any(named: 'phone'),
        password: any(named: 'password'),
      ),
    ).thenAnswer((_) async => storedTokens);
    when(() => repo.me()).thenAnswer((_) async => fakeUser());

    await openStaffLogin(tester);
    await tester.enterText(find.byKey(const Key('login.phone')), '7000 0000');
    await tester.enterText(
      find.byKey(const Key('login.password')),
      'Secret123',
    );
    await submit(tester);

    verify(() => repo.login(phone: '+59170000000', password: 'Secret123'))
        .called(1);
    expect(storage.tokens, storedTokens);
    expect(find.byType(AdminHomeScreen), findsOneWidget);
  });

  testWidgets('a backend error code is shown as a localized message', (
    tester,
  ) async {
    when(
      () => repo.login(
        phone: any(named: 'phone'),
        password: any(named: 'password'),
      ),
    ).thenThrow(apiError(401, 'INVALID_CREDENTIALS'));

    await openStaffLogin(tester);
    await tester.enterText(find.byKey(const Key('login.phone')), '70000000');
    await tester.enterText(find.byKey(const Key('login.password')), 'wrong');
    await submit(tester);

    expect(find.text(en.errorInvalidCredentials), findsOneWidget);
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(storage.tokens, isNull);
  });

  group('[R-47] members sign in with an activation code', () {
    testWidgets('the code tab is the default; the code is normalized', (
      tester,
    ) async {
      when(() => repo.activate(any())).thenAnswer((_) async => storedTokens);
      when(() => repo.me())
          .thenAnswer((_) async => fakeUser(role: Role.member));
      await openLogin(tester);
      expect(find.byKey(const Key('login.phone')), findsNothing);
      await tester.enterText(find.byKey(const Key('login.code')), 'k7-mp');
      await submit(tester);
      verify(() => repo.activate('K7MP')).called(1);
      expect(storage.tokens, storedTokens);
      expect(find.byType(LoginScreen), findsNothing);
    });

    testWidgets('a code that cannot be valid is rejected on the client', (
      tester,
    ) async {
      await openLogin(tester);
      await tester.enterText(find.byKey(const Key('login.code')), 'K0');
      await submit(tester);
      expect(find.text(en.loginCodeInvalid), findsOneWidget);
      verifyNever(() => repo.activate(any()));
    });

    testWidgets('an unknown or expired code shows the server message', (
      tester,
    ) async {
      when(() => repo.activate(any()))
          .thenThrow(apiError(401, 'INVALID_ACTIVATION_CODE'));
      await openLogin(tester);
      await tester.enterText(find.byKey(const Key('login.code')), 'ZZZZ');
      await submit(tester);
      expect(find.text(en.errorInvalidActivationCode), findsOneWidget);
      expect(storage.tokens, isNull);
    });

    testWidgets('a member trying a password is sent to the code tab', (
      tester,
    ) async {
      when(
        () => repo.login(
          phone: any(named: 'phone'),
          password: any(named: 'password'),
        ),
      ).thenThrow(apiError(403, 'MEMBER_USE_ACTIVATION_CODE'));
      await openStaffLogin(tester);
      await tester.enterText(find.byKey(const Key('login.phone')), '71234567');
      await tester.enterText(
        find.byKey(const Key('login.password')),
        'Old12345',
      );
      await submit(tester);
      expect(find.byKey(const Key('login.code')), findsOneWidget);
      expect(find.text(en.loginUseCodeHint), findsOneWidget);
    });
  });

  testWidgets(
    '[R-48] signed out because another phone activated: the reason is shown',
    (tester) async {
      when(() => repo.me())
          .thenAnswer((_) async => fakeUser(role: Role.member));
      await pumpGymApp(
        tester,
        repo: repo,
        storage: MemoryTokenStorage(storedTokens),
      );
      // The HTTP client was told SESSION_REPLACED by the refresh endpoint.
      final container = ProviderScope.containerOf(
        tester.element(find.byType(MaterialApp)),
      );
      container
          .read(sessionControllerProvider.notifier)
          .expire('SESSION_REPLACED');
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.text(en.loginSessionReplaced), findsOneWidget);
    },
  );
}
