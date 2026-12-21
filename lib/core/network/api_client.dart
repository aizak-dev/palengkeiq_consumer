import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/market.dart';

class ApiException implements Exception {
  final int status;
  final String message;
  ApiException(this.status, this.message);
  @override
  String toString() => message;
}

class ApiClient {
  final http.Client client;
  String? token;
  void Function()? onUnauthorized;
  ApiClient({http.Client? client}) : client = client ?? http.Client();

  Future<Json> request(String path, {String method = 'GET', Json? data}) async {
    try {
      final request = http.Request(method, ApiConfig.uri(path));
      request.headers.addAll({
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      });
      if (data != null) request.body = jsonEncode(data);
      final response = await http.Response.fromStream(
        await client.send(request).timeout(const Duration(seconds: 20)),
      ).timeout(const Duration(seconds: 20));
      return _decodeResponse(response);
    } on TimeoutException {
      throw ApiException(
        0,
        'Connection timed out. Check your connection and retry.',
      );
    } on http.ClientException {
      throw ApiException(
        0,
        'Offline or server unavailable. Check your connection and retry.',
      );
    }
  }

  Json _decodeResponse(http.Response response) {
    Json payload;
    try {
      payload = (jsonDecode(response.body) as Map).cast<String, dynamic>();
    } catch (_) {
      throw ApiException(
        response.statusCode,
        'Unexpected server response (${response.statusCode}). Check the consumer API configuration.',
      );
    }
    if (response.statusCode >= 400) {
      if (response.statusCode == 401) onUnauthorized?.call();
      final errors = payload['errors'] as Map?;
      throw ApiException(
        response.statusCode,
        errors == null
            ? value(payload['message'], 'Request failed. Retry.')
            : errors.values.expand((e) => e is List ? e : [e]).join('\\n'),
      );
    }
    return payload;
  }

  Future<Json> requestMultipart(
    String path, {
    required Map<String, String> fields,
    List<int>? attachmentBytes,
    String attachmentField = 'supporting_evidence',
    String? attachmentFileName,
  }) async {
    try {
      final request = http.MultipartRequest('POST', ApiConfig.uri(path));
      request.headers.addAll({
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      });
      request.fields.addAll(fields);
      if (attachmentBytes != null) {
        request.files.add(
          http.MultipartFile.fromBytes(
            attachmentField,
            attachmentBytes,
            filename: attachmentFileName ?? 'evidence.jpg',
          ),
        );
      }
      final response = await http.Response.fromStream(
        await client.send(request).timeout(const Duration(seconds: 20)),
      ).timeout(const Duration(seconds: 20));
      return _decodeResponse(response);
    } on TimeoutException {
      throw ApiException(
        0,
        'Connection timed out. Check your connection and retry.',
      );
    } on http.ClientException {
      throw ApiException(
        0,
        'Offline or server unavailable. Check your connection and retry.',
      );
    }
  }

  Future<Uint8List> bytes(String path) async {
    try {
      final response = await client
          .get(
            ApiConfig.uri(path),
            headers: {
              'Accept': 'application/json',
              if (token != null) 'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 20));
      if (response.statusCode >= 400) {
        if (response.statusCode == 401) onUnauthorized?.call();
        try {
          final payload = (jsonDecode(response.body) as Map).cast<String, dynamic>();
          final errors = payload['errors'] as Map?;
          throw ApiException(
            response.statusCode,
            errors == null
                ? value(payload['message'], 'Request failed. Retry.')
                : errors.values.expand((e) => e is List ? e : [e]).join('\\n'),
          );
        } catch (e) {
          if (e is ApiException) rethrow;
          throw ApiException(
            response.statusCode,
            'Request failed (${response.statusCode}).',
          );
        }
      }
      return response.bodyBytes;
    } on TimeoutException {
      throw ApiException(
        0,
        'Connection timed out. Check your connection and retry.',
      );
    } on http.ClientException {
      throw ApiException(
        0,
        'Offline or server unavailable. Check your connection and retry.',
      );
    }
  }

  Future<List<Json>> pages(String path) async {
    final result = <Json>[];
    var page = 1;
    while (true) {
      final response = await request(
        '$path${path.contains('?') ? '&' : '?'}page=$page&per_page=100',
      );
      result.addAll(
        (response['data'] as List).map(
          (e) => (e as Map).cast<String, dynamic>(),
        ),
      );
      if (page >= (response['last_page'] as num? ?? 1)) break;
      page++;
    }
    return result;
  }
}
