import 'package:bloc_test/bloc_test.dart';
import 'package:device_connect/core/errors/error_codes.dart';
import 'package:device_connect/features/pairing/presentation/bloc/pairing_bloc.dart';

import '../../helpers.dart';

void main() {
  blocTest<PairingBloc, PairingState>(
    'normalizes and accepts a valid code',
    build: () => PairingBloc(testConfig()),
    act: (bloc) => bloc.add(const PairingCodeSubmitted('abc-def 123')),
    expect: () => [const PairingState(status: PairingStatus.submitting, code: 'ABCDEF123')],
  );

  blocTest<PairingBloc, PairingState>(
    'rejects letters excluded from Crockford Base32',
    build: () => PairingBloc(testConfig()),
    act: (bloc) => bloc.add(const PairingCodeSubmitted('ABCDEFIL0')),
    expect: () => [
      const PairingState(status: PairingStatus.invalid, code: 'ABCDEFIL0', errorCode: ErrorCode.invalidPairingCode),
    ],
  );
}
