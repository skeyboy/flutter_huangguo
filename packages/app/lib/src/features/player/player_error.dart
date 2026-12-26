import 'package:hg_core/hg_core.dart';

/// 播放失败是否值得「重新解析」同一地址重试。
///
/// 明确的服务端拒绝（400/401/403/404/410）意味着源地址失效、内容下线或
/// 登录态过期，重试同一个 URL 不会成功；其余（超时、连接中断、临时 5xx、
/// 解析异常）属于可恢复故障，重试才有意义。
bool isRetryablePlaybackError(Object error) {
  if (error is AuthFailure) return false;
  if (error is AppFailure) {
    final code = error.statusCode;
    if (code != null && code >= 400 && code < 500) return false;
  }
  // media_kit / Dio 的 HTTP 异常常以纯文本抛出（如 "Failed to open media:
  // HTTP 403 Forbidden"），用词边界匹配状态码，避免误伤普通数字。
  if (RegExp(r'\b(?:400|401|403|404|410)\b').hasMatch(error.toString())) {
    return false;
  }
  return true;
}
