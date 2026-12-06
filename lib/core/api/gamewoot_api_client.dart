import 'package:dio/dio.dart';

/// Typed REST client covering the backend endpoints observed in `App.framework/App`
/// (`https://api.gamewoot.com/...`). All methods degrade gracefully when offline.
class GamewootApiClient {
  static const String baseUrl = 'https://api.gamewoot.com';

  final Dio _dio;

  GamewootApiClient({Dio? dio})
      : _dio = dio ??
            Dio(BaseOptions(
              baseUrl: baseUrl,
              connectTimeout: const Duration(seconds: 8),
              receiveTimeout: const Duration(seconds: 10),
            ));

  Future<Map<String, dynamic>?> fetchDeviceSupportAll() =>
      _safeGet('/deviceSupport/all');

  Future<Map<String, dynamic>?> fetchGames() => _safeGet('/game/games');

  Future<Map<String, dynamic>?> fetchOfficialConfigs({String? gameId}) =>
      _safeGet('/officialConfig/configs', query: gameId != null ? {'gameId': gameId} : null);

  Future<Map<String, dynamic>?> fetchLatestOta({required String modelCode}) =>
      _safeGet('/ota/latest', query: {'model': modelCode});

  Future<Map<String, dynamic>?> fetchOtaList({required String modelCode}) =>
      _safeGet('/ota/list', query: {'model': modelCode});

  Future<Map<String, dynamic>?> fetchNotices() =>
      _safeGet('/article/notice', query: {'platform': 'ios'});

  Future<Map<String, dynamic>?> fetchTutorials() =>
      _safeGet('/game/mode/tutorial');

  Future<Map<String, dynamic>?> importShareConfig(String shareCode) =>
      _safeGet('/shareConfig/info', query: {'code': shareCode});

  Future<Map<String, dynamic>?> _safeGet(
    String path, {
    Map<String, dynamic>? query,
  }) async {
    try {
      final resp = await _dio.get<dynamic>(path, queryParameters: query);
      if (resp.data is Map<String, dynamic>) {
        return resp.data as Map<String, dynamic>;
      }
      return {'data': resp.data};
    } catch (_) {
      return null;
    }
  }
}
