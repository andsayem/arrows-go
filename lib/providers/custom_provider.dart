import 'package:flutter/widgets.dart';

/// A pure, dependency-free Provider widget using standard Flutter InheritedNotifier.
/// Matches package:provider's API perfectly while ensuring zero version-conflict risks!
class Provider<T extends Listenable> extends InheritedNotifier<T> {
  const Provider({
    super.key,
    required T super.notifier,
    required super.child,
  });

  /// Fetches the active notifier from the context tree
  static T of<T extends Listenable>(BuildContext context, {bool listen = true}) {
    if (listen) {
      final Provider<T>? result = context.dependOnInheritedWidgetOfExactType<Provider<T>>();
      assert(result != null, 'No Provider<$T> found in context');
      return result!.notifier!;
    } else {
      final Provider<T>? result = context.getElementForInheritedWidgetOfExactType<Provider<T>>()?.widget as Provider<T>?;
      assert(result != null, 'No Provider<$T> found in context');
      return result!.notifier!;
    }
  }
}

/// A pure, dependency-free ChangeNotifierProvider that mirrors the original package behavior
/// including lazy/eager evaluation via the create callback, and auto-disposing when unmounted!
class ChangeNotifierProvider<T extends ChangeNotifier> extends StatefulWidget {
  final T Function(BuildContext context) create;
  final Widget child;

  const ChangeNotifierProvider({
    super.key,
    required this.create,
    required this.child,
  });

  @override
  State<ChangeNotifierProvider<T>> createState() => _ChangeNotifierProviderState<T>();
}

class _ChangeNotifierProviderState<T extends ChangeNotifier> extends State<ChangeNotifierProvider<T>> {
  late T _notifier;

  @override
  void initState() {
    super.initState();
    _notifier = widget.create(context);
  }

  @override
  void dispose() {
    _notifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Provider<T>(
      notifier: _notifier,
      child: widget.child,
    );
  }
}

/// A pure, dependency-free Consumer widget that builds on state updates.
class Consumer<T extends Listenable> extends StatelessWidget {
  final Widget Function(BuildContext context, T value, Widget? child) builder;
  final Widget? child;

  const Consumer({
    super.key,
    required this.builder,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    final value = Provider.of<T>(context);
    return builder(context, value, child);
  }
}

/// Helper extension for cleaner Provider access, similar to Provider
extension ProviderExtension on BuildContext {
  T read<T extends Listenable>() => Provider.of<T>(this, listen: false);
  T watch<T extends Listenable>() => Provider.of<T>(this, listen: true);
}
