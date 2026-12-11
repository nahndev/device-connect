import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:device_connect/core/errors/app_error.dart';
import 'package:device_connect/core/errors/error_codes.dart';
import 'package:device_connect/features/pairing/presentation/bloc/pairing_bloc.dart';

import '../../fakes.dart';

void main() {
  late FakePairingRepository repository;

  setUp(() => repository = FakePairingRepository());

  blocTest<PairingBloc, PairingState>(
    'normalizes a valid code and pairs',
    build: () => PairingBloc(repository),
    act: (bloc) => bloc.add(const PairingCodeSubmitted('abc-def 123')),
    expect: () => [
      const PairingState(status: PairingStatus.submitting, code: 'ABCDEF123'),
      const PairingState(status: PairingStatus.success, code: 'ABCDEF123', credentials: testCredentials),
    ],
    verify: (_) => expect(repository.codes, ['ABCDEF123']),
  );

  blocTest<PairingBloc, PairingState>(
    'shows the error returned by the server',
    build: () => PairingBloc(repository..error = const AppError(ErrorCode.pairingRateLimited)),
    act: (bloc) => bloc.add(const PairingCodeSubmitted('ABCDEF123')),
    expect: () => [
      const PairingState(status: PairingStatus.submitting, code: 'ABCDEF123'),
      const PairingState(status: PairingStatus.failure, code: 'ABCDEF123', errorCode: ErrorCode.pairingRateLimited),
    ],
  );

  blocTest<PairingBloc, PairingState>(
    'rejects letters excluded from Crockford Base32 without calling the server',
    build: () => PairingBloc(repository),
    act: (bloc) => bloc.add(const PairingCodeSubmitted('ABCDEFIL0')),
    expect: () => [
      const PairingState(status: PairingStatus.invalid, code: 'ABCDEFIL0', errorCode: ErrorCode.invalidPairingCode),
    ],
    verify: (_) => expect(repository.codes, isEmpty),
  );

  blocTest<PairingBloc, PairingState>(
    'pairs through the browser',
    build: () => PairingBloc(repository),
    act: (bloc) => bloc.add(const PairingBrowserRequested()),
    expect: () => const [
      PairingState(status: PairingStatus.waitingForBrowser),
      PairingState(status: PairingStatus.success, credentials: testCredentials),
    ],
  );

  blocTest<PairingBloc, PairingState>(
    'cancelling the browser goes back to the start without an error',
    build: () => PairingBloc(repository..browser = Completer()),
    act: (bloc) async {
      bloc.add(const PairingBrowserRequested());
      await Future<void>.delayed(Duration.zero);
      bloc.add(const PairingBrowserCancelled());
    },
    expect: () => const [PairingState(status: PairingStatus.waitingForBrowser), PairingState()],
  );

  blocTest<PairingBloc, PairingState>(
    'shows a browser failure and ignores codes while waiting',
    build: () => PairingBloc(repository..browser = Completer()),
    act: (bloc) async {
      bloc.add(const PairingBrowserRequested());
      await Future<void>.delayed(Duration.zero);
      bloc.add(const PairingCodeSubmitted('ABCDEF123'));
      repository.browser!.completeError(const AppError(ErrorCode.browserPairingFailed));
    },
    expect: () => const [
      PairingState(status: PairingStatus.waitingForBrowser),
      PairingState(status: PairingStatus.failure, errorCode: ErrorCode.browserPairingFailed),
    ],
    verify: (_) => expect(repository.codes, isEmpty),
  );
}
