import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:device_connect/core/storage/credentials.dart';
import 'package:device_connect/core/storage/file_credentials_store.dart';

import '../../fakes.dart';

const _credentials = Credentials(
  connectId: 'c-1',
  connectName: 'Quầy lễ tân',
  siteName: 'Hà Nội',
  customerName: 'Acme',
);

void main() {
  late Directory directory;
  late FileCredentialsStore store;

  setUp(() {
    directory = Directory.systemTemp.createTempSync('credentials_test');
    store = FileCredentialsStore(FakeDataProtector(), directory: () async => directory);
  });

  tearDown(() => directory.deleteSync(recursive: true));

  File storedFile() => directory.listSync().whereType<File>().single;

  test('loads nothing before pairing', () async {
    expect(await store.load(), isNull);
  });

  test('saves and loads credentials', () async {
    await store.save(_credentials);

    expect(await store.load(), _credentials);
  });

  test('stores only protected data', () async {
    await store.save(_credentials);

    expect(storedFile().readAsStringSync(), isNot(contains('c-1')));
  });

  test('clear removes the credentials', () async {
    await store.save(_credentials);
    await store.clear();

    expect(await store.load(), isNull);
    expect(directory.listSync(), isEmpty);
  });

  test('an unreadable file counts as not paired', () async {
    await store.save(_credentials);
    storedFile().writeAsStringSync('garbage');

    expect(await store.load(), isNull);
  });
}
