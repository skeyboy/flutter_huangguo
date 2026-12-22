/// 展示用版本号（构建时可通过 --dart-define=HG_APP_VERSION=1.2.3 覆盖）。
const String appVersion = String.fromEnvironment(
  'HG_APP_VERSION',
  defaultValue: '1.0.0',
);

String get appVersionLabel => 'v$appVersion';
