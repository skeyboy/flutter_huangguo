import 'converters.dart';
import 'video.dart';

/// 统一 API 包装响应（站点接口普遍用 {code,msg,data} 或 {status,msg,data} 结构）
class ApiEnvelope<T> {
  const ApiEnvelope({
    required this.code,
    required this.message,
    required this.data,
  });

  final int code;
  final String message;
  final T? data;

  bool get ok =>
      code == 0 || code == 1 || code == 200 || code == 201;

  factory ApiEnvelope.fromJson(
    Map<String, dynamic> json,
    T? Function(dynamic raw) decoder,
  ) {
    final status = json['status'];
    final code = intFromJson(json['code']) ??
        intFromJson(status) ??
        (status == 'ok' || status == 'success' ? 1 : 0);
    final msg = json['msg'] ?? json['message'] ?? json['error'];
    return ApiEnvelope(
      code: code,
      message: msg is String ? msg : (msg == null ? '' : msg.toString()),
      data: json['data'] == null ? null : decoder(json['data']),
    );
  }
}

/// 通用分页响应包装（适配 `items`/`list`/`pagination`/`current_page` 等别名）
class ApiPage<T> {
  const ApiPage({
    required this.items,
    required this.page,
    required this.pages,
    required this.total,
  });

  final List<T> items;
  final int page;
  final int pages;
  final int total;

  bool get hasNext => page < pages;

  factory ApiPage.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) decoder,
  ) {
    final result = PageResult<T>.fromJson(json, decoder);
    return ApiPage(
      items: result.items,
      page: result.page,
      pages: result.pages,
      total: result.total,
    );
  }
}
