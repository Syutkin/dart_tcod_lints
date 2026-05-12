import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/listener.dart';
import 'package:custom_lint_builder/custom_lint_builder.dart';

class OwnedNativeResourceMustBeDisposed extends DartLintRule {
  const OwnedNativeResourceMustBeDisposed()
    : super(
        code: const LintCode(
          name: 'owned_native_resource_must_be_disposed',
          problemMessage:
              'Owned native resource must be disposed in a finally block or transferred to another owner.',
          correctionMessage:
              'Wrap resource usage in try/finally and call dispose() in finally.',
        ),
      );

  @override
  void run(
    CustomLintResolver resolver,
    DiagnosticReporter reporter,
    CustomLintContext context,
  ) {
    context.registry.addBlockFunctionBody((body) {
      final visitor = _OwnedNativeResourceVisitor(
        reporter: reporter,
        code: code,
      );

      body.visitChildren(visitor);
      visitor.reportLeaks();
    });
  }
}

final class _OwnedNativeResourceVisitor extends RecursiveAstVisitor<void> {
  _OwnedNativeResourceVisitor({required this.reporter, required this.code});

  final DiagnosticReporter reporter;
  final LintCode code;

  final Map<String, VariableDeclaration> _ownedLocals = {};
  final Set<String> _disposedInFinally = {};
  final Set<String> _returned = {};
  final Set<String> _storedInField = {};

  @override
  void visitVariableDeclaration(VariableDeclaration node) {
    super.visitVariableDeclaration(node);

    final type =
        node.initializer?.staticType ?? node.declaredFragment?.element.type;

    if (type == null) {
      return;
    }

    if (!_isOwnedNativeResource(type)) {
      return;
    }

    _ownedLocals[node.name.lexeme] = node;
  }

  @override
  void visitTryStatement(TryStatement node) {
    super.visitTryStatement(node);

    final finallyBlock = node.finallyBlock;
    if (finallyBlock == null) {
      return;
    }

    final visitor = _FinallyDisposeVisitor();
    finallyBlock.visitChildren(visitor);

    _disposedInFinally.addAll(visitor.disposedVariables);
  }

  @override
  void visitReturnStatement(ReturnStatement node) {
    super.visitReturnStatement(node);

    final expression = node.expression;
    if (expression is SimpleIdentifier) {
      _returned.add(expression.name);
    }
  }

  @override
  void visitAssignmentExpression(AssignmentExpression node) {
    super.visitAssignmentExpression(node);

    final rhs = node.rightHandSide;
    if (rhs is! SimpleIdentifier) {
      return;
    }

    final lhs = node.leftHandSide;

    // this.resource = localResource;
    if (lhs is PropertyAccess) {
      _storedInField.add(rhs.name);
      return;
    }

    // owner.resource = localResource;
    if (lhs is PrefixedIdentifier) {
      _storedInField.add(rhs.name);
      return;
    }

    // local = resource; не считаем передачей владения.
    if (lhs is SimpleIdentifier) {
      return;
    }
  }

  void reportLeaks() {
    for (final entry in _ownedLocals.entries) {
      final variableName = entry.key;
      final declaration = entry.value;

      if (_disposedInFinally.contains(variableName)) {
        continue;
      }

      if (_returned.contains(variableName)) {
        continue;
      }

      if (_storedInField.contains(variableName)) {
        continue;
      }

      reporter.atNode(declaration, code);
    }
  }

  bool _isOwnedNativeResource(DartType type) {
    if (type is! InterfaceType) {
      return false;
    }

    final element = type.element;

    if (element.displayName == 'OwnedNativeResource') {
      return true;
    }

    return element.allSupertypes.any(
      (supertype) => supertype.element.displayName == 'OwnedNativeResource',
    );
  }
}

final class _FinallyDisposeVisitor extends RecursiveAstVisitor<void> {
  final Set<String> disposedVariables = {};

  @override
  void visitMethodInvocation(MethodInvocation node) {
    super.visitMethodInvocation(node);

    if (node.methodName.name != 'dispose') {
      return;
    }

    final target = node.target;
    if (target is SimpleIdentifier) {
      disposedVariables.add(target.name);
    }
  }
}
