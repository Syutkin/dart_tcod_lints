import 'native_resource_stub.dart';

void render() {
  final console = TcodConsole();

  try {
    console.clear();
  } finally {
    console.dispose();
  }
}
