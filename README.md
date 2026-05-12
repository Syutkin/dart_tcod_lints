# dart_tcod_lints

Custom lint rules for [`dart_tcod`](https://github.com/Andron77732/dart_tcod).

The package provides project-specific static checks for native resource lifecycle safety.

## Rules

### `owned_native_resource_must_be_disposed`

Requires local variables whose type extends `OwnedNativeResource` to be disposed safely.

A resource is considered safe when it is:

- disposed inside a `finally` block;
- returned from the function, transferring ownership to the caller;
- stored in a field, transferring ownership to the object.

The rule intentionally does **not** accept arbitrary `dispose()` calls outside `finally`, because they can be skipped by exceptions or conditional branches.

## Bad

```dart
void render() {
  final console = TcodConsole(width: 80, height: 50);

  console.clear();
}
```

```dart
void render(bool shouldDispose) {
  final console = TcodConsole(width: 80, height: 50);

  if (shouldDispose) {
    console.dispose();
  }
}
```

```dart
void render() {
  final console = TcodConsole(width: 80, height: 50);

  useConsole(console);
}
```

Passing a resource to another function is not considered ownership transfer. The callee may only borrow the resource.

## Good

```dart
void render() {
  final console = TcodConsole(width: 80, height: 50);

  try {
    console.clear();
  } finally {
    console.dispose();
  }
}
```

```dart
TcodConsole createConsole() {
  final console = TcodConsole(width: 80, height: 50);
  return console;
}
```

```dart
final class Renderer {
  Renderer() {
    final createdConsole = TcodConsole(width: 80, height: 50);
    console = createdConsole;
  }

  late final TcodConsole console;
}
```

## Installation

Add the lint package to `dev_dependencies`:

```yaml
dev_dependencies:
  custom_lint: any
  dart_tcod_lints:
    path: ../dart_tcod_lints
```

Enable `custom_lint` in `analysis_options.yaml`:

```yaml
analyzer:
  plugins:
    - custom_lint

custom_lint:
  rules:
    - owned_native_resource_must_be_disposed
```

## Usage

Run:

```bash
dart run custom_lint
```

For Flutter projects:

```bash
flutter pub run custom_lint
```

## Recommended ownership pattern

Use `try/finally` for short-lived native resources:

```dart
void loadImage() {
  final image = TcodImage(...);

  try {
    // use image
  } finally {
    image.dispose();
  }
}
```

For factory functions, returning the resource is allowed:

```dart
TcodImage loadImage() {
  final image = TcodImage(...);

  // ownership is transferred to the caller
  return image;
}
```

The caller becomes responsible for disposal:

```dart
final image = loadImage();

try {
  // use image
} finally {
  image.dispose();
}
```

## Optional recommended config

You can add a `recommended.yaml` file to the lint package:

```yaml
custom_lint:
  rules:
    - owned_native_resource_must_be_disposed
```

Then consumers can use:

```yaml
include: package:dart_tcod_lints/recommended.yaml

analyzer:
  plugins:
    - custom_lint
```

## Design notes

This lint is intentionally conservative.

It does not try to prove all possible ownership flows. Instead, it enforces a small set of explicit patterns that are easy to read and hard to misuse.

This is especially important for FFI wrappers, where missed disposal can leak native memory and use-after-dispose bugs can be difficult to debug.

## Limitations

The lint does not perform full control-flow analysis.

For example, it does not verify that a field receiving a native resource is later disposed by the owner object.

This code is accepted:

```dart
final class Renderer {
  Renderer() {
    final createdConsole = TcodConsole(width: 80, height: 50);
    console = createdConsole;
  }

  late final TcodConsole console;
}
```

But `Renderer` still must dispose `console` correctly in its own lifecycle.

The lint only checks local ownership at the point where the resource is created or stored.