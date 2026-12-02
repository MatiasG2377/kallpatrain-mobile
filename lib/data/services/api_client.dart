import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../config/api_config.dart';
import 'token_storage.dart';

/// Error estructurado de comunicación con la API de KallpaTrain.
class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// Servicio HTTP central basado en Dio con inyección automática de Bearer token.
class ApiClient {
  ApiClient({
    required TokenStorage tokenStorage,
    Dio? dio,
  }) : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: ApiConfig.baseUrl,
                connectTimeout: const Duration(seconds: 10),
                receiveTimeout: const Duration(seconds: 15),
                headers: const {'Content-Type': 'application/json'},
              ),
            ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await tokenStorage.readToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
      ),
    );
  }

  final Dio _dio;
  VoidCallback? onUnauthorized;

  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      return await _dio.get<T>(path, queryParameters: queryParameters);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<Response<T>> post<T>(String path, {Object? data}) async {
    try {
      return await _dio.post<T>(path, data: data);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<Response<T>> patch<T>(String path, {Object? data}) async {
    try {
      return await _dio.patch<T>(path, data: data);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<Response<T>> put<T>(String path, {Object? data}) async {
    try {
      return await _dio.put<T>(path, data: data);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<Response<T>> delete<T>(String path) async {
    try {
      return await _dio.delete<T>(path);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  ApiException _mapError(DioException error) {
    final status = error.response?.statusCode;
    final body = error.response?.data;
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.connectionError) {
      return const ApiException(
        'No se pudo conectar con el servidor. Verifica tu conexión e inténtalo de nuevo.',
      );
    }

    final detailText = _extractFriendlyDetail(body);

    switch (status) {
      case 401:
        final path = error.requestOptions.path;
        if (!path.startsWith('/auth/')) {
          onUnauthorized?.call();
        }
        return ApiException(
          detailText ?? 'Correo o contraseña incorrectos.',
          statusCode: 401,
        );
      case 403:
        return ApiException(
          detailText ?? 'Tu cuenta está inactiva o sin permiso de acceso.',
          statusCode: 403,
        );
      case 404:
        return ApiException(
          detailText ?? 'No encontramos la información solicitada.',
          statusCode: 404,
        );
      case 409:
        return ApiException(
          detailText ?? 'Ya existe un registro con estos datos.',
          statusCode: 409,
        );
      case 422:
        return ApiException(
          detailText ?? 'Revisa los datos ingresados e inténtalo nuevamente.',
          statusCode: 422,
        );
      default:
        return ApiException(
          detailText ?? 'Ocurrió un problema inesperado. Inténtalo de nuevo.',
          statusCode: status,
        );
    }
  }

  String? _extractFriendlyDetail(dynamic body) {
    if (body is! Map<String, dynamic>) return null;
    final detail = body['detail'];
    if (detail is String && detail.trim().isNotEmpty) {
      return detail.trim();
    }
    if (detail is List && detail.isNotEmpty) {
      final first = detail.first;
      if (first is Map && first['msg'] is String) {
        final msg = (first['msg'] as String).trim();
        if (msg.isNotEmpty) return msg;
      }
    }
    return null;
  }
}
