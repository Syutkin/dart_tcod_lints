abstract base class OwnedNativeResource {
  void dispose();
}

final class TcodConsole extends OwnedNativeResource {
  void clear() {}

  @override
  void dispose() {}
}

void useConsole(TcodConsole console) {}
