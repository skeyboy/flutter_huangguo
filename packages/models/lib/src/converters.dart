/// JSON 字段宽松转换器
///
/// 站点接口的同一字段在不同端点类型不一致（如 id 在列表是 int、偶发是字符串；
/// is_hot 是 0/1；score 可能是 int 或 double），生成的 `as String` 强转会在真机
/// 直接抛 `type 'int' is not a subtype of type 'String'`。统一在这里做兼容。
String? stringFromJson(dynamic v) => v == null ? null : v.toString();

String requiredStringFromJson(dynamic v) => v == null ? '' : v.toString();

bool? boolFromJson(dynamic v) {
  if (v == null) return null;
  if (v is bool) return v;
  if (v is num) return v != 0;
  final s = v.toString().trim().toLowerCase();
  if (s == '1' || s == 'true' || s == 'yes') return true;
  if (s == '0' || s == 'false' || s == 'no' || s.isEmpty) return false;
  return null;
}

int? intFromJson(dynamic v) {
  if (v == null) return null;
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is bool) return v ? 1 : 0;
  return int.tryParse(v.toString().trim());
}

double? doubleFromJson(dynamic v) {
  if (v == null) return null;
  if (v is double) return v;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString().trim());
}

List<String>? stringListFromJson(dynamic v) {
  if (v == null) return null;
  if (v is List) {
    return v.map((e) => e == null ? '' : e.toString()).toList();
  }
  return <String>[];
}

/// 互动 ID 列表（接口偶发返回数字字符串），过滤非数字项
List<int>? intListFromJson(dynamic v) {
  if (v is! List) return <int>[];
  return v
      .map((e) => e is num ? e.toInt() : int.tryParse(e.toString()))
      .whereType<int>()
      .toList();
}
