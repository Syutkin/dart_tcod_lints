import 'native_resource_stub.dart';

final class Renderer {
  Renderer() {
    final createdConsole = TcodConsole();

    this.console = createdConsole;
  }

  late final TcodConsole console;
}
