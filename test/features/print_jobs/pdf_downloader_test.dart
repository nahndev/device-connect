import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:device_connect/core/errors/app_error.dart';
import 'package:device_connect/core/errors/error_codes.dart';
import 'package:device_connect/features/print_jobs/data/pdf_downloader.dart';

import '../../fake_http_adapter.dart';

final _pdf = utf8.encode('%PDF-1.4 test');
final _sha = sha256.convert(_pdf).toString();

Matcher _throwsCode(String code) => throwsA(isA<AppError>().having((e) => e.code, 'code', code));

void main() {
  late Directory directory;
  late String path;

  setUp(() {
    directory = Directory.systemTemp.createTempSync('pdf_downloader_test');
    path = '${directory.path}/document.pdf';
  });

  tearDown(() => directory.deleteSync(recursive: true));

  FakeHttpAdapter serving(List<int> bytes) => FakeHttpAdapter((_) => ResponseBody.fromBytes(bytes, 200));

  test('saves the PDF from the signed link without a Bearer token and checks its SHA-256', () async {
    final adapter = serving(_pdf);

    await PdfDownloader(
      httpClientAdapter: adapter,
    ).download('https://files.test/a.pdf?sig=x', path, sha256Hex: _sha.toUpperCase());

    expect(File(path).readAsBytesSync(), _pdf);
    expect(adapter.requests.single.uri.toString(), 'https://files.test/a.pdf?sig=x');
    expect(adapter.requests.single.headers['Authorization'], isNull);
  });

  test('a different file is rejected', () {
    expect(
      PdfDownloader(
        httpClientAdapter: serving(utf8.encode('tampered')),
      ).download('https://files.test/a.pdf', path, sha256Hex: _sha),
      _throwsCode(ErrorCode.checksumMismatch),
    );
  });

  test('download errors are reported as such', () {
    final adapter = FakeHttpAdapter(
      (options) => throw DioException.connectionError(requestOptions: options, reason: 'x'),
    );
    expect(
      PdfDownloader(httpClientAdapter: adapter).download('https://files.test/a.pdf', path, sha256Hex: _sha),
      _throwsCode(ErrorCode.downloadFailed),
    );
  });
}
