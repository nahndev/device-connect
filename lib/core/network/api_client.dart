import 'package:dio/dio.dart';

import '../config/app_config.dart';

/// REST client for the Leaneo API. Auth (private_key_jwt → access token, §4.1)
/// is added later as an interceptor.
Dio createApiClient(AppConfig config) => Dio(
  BaseOptions(
    baseUrl: config.apiBaseUrl,
    connectTimeout: config.connectTimeout,
    receiveTimeout: config.connectTimeout,
    headers: {'X-Api-Data-Version': config.apiDataVersion},
  ),
);
