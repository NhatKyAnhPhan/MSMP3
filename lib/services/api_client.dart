import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class ResolvedTrack {
  const ResolvedTrack({
    required this.id,
    required this.title,
    required this.artist,
    required this.streamUrl,
    required this.downloadUrl,
    required this.sourceUrl,
    this.duration,
    this.thumbnailUrl,
  });

  final String id;
  final String title;
  final String artist;
  final String streamUrl;
  final String downloadUrl;
  final String sourceUrl;
  final Duration? duration;
  final String? thumbnailUrl;

  factory ResolvedTrack.fromJson(
    Map<String, dynamic> json,
    String Function(String?) absolutize,
  ) {
    final seconds = json['duration'];
    return ResolvedTrack(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? 'Không tên').toString(),
      artist: (json['artist'] ?? '').toString(),
      streamUrl: absolutize(json['stream_url'] as String? ?? ''),
      downloadUrl: absolutize(json['download_url'] as String? ?? ''),
      sourceUrl: (json['source_url'] ?? '').toString(),
      duration: seconds == null
          ? null
          : Duration(seconds: (seconds as num).round()),
      thumbnailUrl: json['thumbnail'] == null
          ? null
          : absolutize(json['thumbnail'] as String),
    );
  }
}

class ApiClient {
  ApiClient({required this.baseUrl, required this.token});

  final String baseUrl;
  final String token;

  String _absolute(String? url) {
    if (url == null || url.isEmpty) return '';
    final uri = Uri.tryParse(url);
    if (uri != null && uri.hasScheme) return url;
    final base = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    return '$base${url.startsWith('/') ? '' : '/'}$url';
  }

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (token.isNotEmpty) 'X-API-Token': token,
      };

  Uri _uri(String path) => Uri.parse(_absolute(path));

  Future<ResolvedTrack> resolve(String url) async {
    late http.Response response;
    try {
      response = await http
          .post(
            _uri('/api/resolve'),
            headers: _headers,
            body: jsonEncode({'url': url.trim()}),
          )
          .timeout(const Duration(seconds: 120));
    } on SocketException {
      throw const ApiException(
        'Không kết nối được server. Kiểm tra địa chỉ API trong Cài đặt và '
        'chắc chắn backend đang chạy.',
      );
    } on http.ClientException catch (e) {
      throw ApiException('Lỗi kết nối: $e');
    } on TimeoutException {
      throw const ApiException('Server phản hồi quá lâu (quá 120 giây).');
    }

    final body = utf8.decode(response.bodyBytes);
    if (response.statusCode != 200) {
      String detail = body;
      try {
        final decoded = jsonDecode(body);
        if (decoded is Map && decoded['detail'] != null) {
          detail = decoded['detail'].toString();
        }
      } catch (_) {}
      throw ApiException(detail, statusCode: response.statusCode);
    }

    try {
      final decoded = jsonDecode(body) as Map<String, dynamic>;
      return ResolvedTrack.fromJson(decoded, _absolute);
    } catch (e) {
      throw ApiException('Server trả về dữ liệu không đúng: $e');
    }
  }

  Future<File> downloadToFile(String url, String targetPath,
      {void Function(int received, int total)? onProgress}) async {
    final request = http.Request('GET', Uri.parse(url));
    final response = await http.Client().send(request).timeout(
          const Duration(seconds: 300),
        );

    if (response.statusCode != 200) {
      throw ApiException(
        'Tải file thất bại (HTTP ${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }

    final file = File(targetPath);
    await file.parent.create(recursive: true);
    final sink = file.openWrite();
    var received = 0;
    final total = response.contentLength ?? -1;
    try {
      await response.stream.forEach((chunk) {
        sink.add(chunk);
        received += chunk.length;
        onProgress?.call(received, total);
      });
    } finally {
      await sink.close();
    }
    return file;
  }
}
