import 'package:flutter/widgets.dart';

/// Keeps [child] alive in a lazy list or `TabBarView` while it is off screen,
/// so what the user opened inside it stays open when they come back.
class KeepAlivePage extends StatefulWidget {
  /// Wraps [child].
  const KeepAlivePage({super.key, required this.child});

  /// The page to keep.
  final Widget child;

  @override
  State<KeepAlivePage> createState() => _KeepAlivePageState();
}

class _KeepAlivePageState extends State<KeepAlivePage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

/// For a widget in a lazy list whose state the user can change (a section
/// opened, a view toggled): once [markChanged] is called it stays alive when
/// scrolled off screen, so it comes back as the user left it. Until then it is
/// rebuilt like any other row. Call `super.build(context)` in `build`.
mixin KeepAliveOnceChanged<T extends StatefulWidget>
    on AutomaticKeepAliveClientMixin<T> {
  bool _changed = false;

  @override
  bool get wantKeepAlive => _changed;

  /// Keeps this widget alive from now on.
  void markChanged() {
    if (_changed) return;
    _changed = true;
    updateKeepAlive();
  }
}
