import 'native_resource_stub.dart';

void render(bool shouldDispose) {
  final console = TcodConsole();

  if (shouldDispose) {
    console.dispose();
  }

  console.clear();
}
