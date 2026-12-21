/// 统一错误处理类型，供各层透传
sealed class AppFailure {
  const AppFailure(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => '$runtimeType($statusCode): $message';
}

class NetworkFailure extends AppFailure {
  const NetworkFailure(super.message, {super.statusCode});
}

class CryptoFailure extends AppFailure {
  const CryptoFailure(super.message);
}

class AuthFailure extends AppFailure {
  const AuthFailure(super.message, {super.statusCode});
}

class ParseFailure extends AppFailure {
  const ParseFailure(super.message);
}

class UnknownFailure extends AppFailure {
  const UnknownFailure(super.message);
}

/// 轻量 Result 封装（网络层与 UI 层之间的数据载体）
sealed class Result<T> {
  const Result();

  bool get isOk => this is Ok;
  bool get isErr => this is Err;

  R fold<R>(R Function(T value) onOk, R Function(AppFailure failure) onErr) =>
      switch (this) {
        Ok(:final value) => onOk(value),
        Err(:final failure) => onErr(failure),
      };

  T get value => switch (this) {
        Ok(:final value) => value,
        Err(:final failure) => throw failure,
      };
}

final class Ok<T> extends Result<T> {
  const Ok(this.value);
  final T value;
}

final class Err<T> extends Result<T> {
  const Err(this.failure);
  final AppFailure failure;
}
