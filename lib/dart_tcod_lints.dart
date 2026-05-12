import 'package:custom_lint_builder/custom_lint_builder.dart';

import 'src/owned_native_resource_must_be_disposed.dart';

PluginBase createPlugin() => _DartTcodLints();

final class _DartTcodLints extends PluginBase {
  @override
  List<LintRule> getLintRules(CustomLintConfigs configs) {
    return const [
      OwnedNativeResourceMustBeDisposed(),
    ];
  }
}