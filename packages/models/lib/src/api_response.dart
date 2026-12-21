/// 统一 API 包装响应（站点接口普遍用 {code,msg,data} 结构）
class ApiEnvelope<T> {
  const ApiEnvelope({
    required this.code,
    required this.message,
    required this.data,
  });

  final int code;
  final String message;
  final T? data;

  bool get ok => code == 0 || code == 200;

  factory ApiEnvelope.fromJson(
    Map<String, dynamic> json,
    T? Function(dynamic raw) decoder,
  ) {
    final data = json['data'];
    return ApiEnvelope(
      code: (json['code'] as num?)?.toInt() ??
          (json['status'] as num?)?.toInt() ??
          0,
      message: (json['msg'] as String?) ?? (json['message'] as String?) ?? '',
      data: data == null ? null : decoder(data),
    );
  }
}
