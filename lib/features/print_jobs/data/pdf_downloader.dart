import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/errors/error_codes.dart';

const _timeout = Duration(seconds: 60);

/// Downloads a job's PDF from its signed `fileUrl`. A Dio of its own, not `ApiClient`: the link carries its own
/// signature, may point at another host (storage), and must not receive the Bearer token.
class PdfDownloader {
  PdfDownloader({HttpClientAdapter? httpClientAdapter})
    : _dio = Dio(BaseOptions(connectTimeout: _timeout, receiveTimeout: _timeout)) {
    if (httpClientAdapter != null) _dio.httpClientAdapter = httpClientAdapter;
  }

  final Dio _dio;

  /// Saves [url] to [path], then checks its SHA-256 (hex) against [sha256Hex].
  Future<void> download(String url, String path, {required String sha256Hex}) async {
    try {
      await _dio.download(url, path);
    } on DioException catch (error) {
      throw AppError(ErrorCode.downloadFailed, error);
    }
    final digest = await sha256.bind(File(path).openRead()).first;
    if (digest.toString() != sha256Hex.toLowerCase()) throw const AppError(ErrorCode.checksumMismatch);
  }
}
