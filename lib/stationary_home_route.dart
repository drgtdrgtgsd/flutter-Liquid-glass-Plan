import 'package:flutter/material.dart';

/// A stationary root PageRoute that prevents Cupertino/Material subpages from
/// pushing or snapshotting Liquid Glass cards and bottom bars during transitions.
class StationaryHomeRoute<T> extends PageRoute<T> {
  final WidgetBuilder builder;
  final bool fadeScaleEntry;

  StationaryHomeRoute({
    required this.builder,
    this.fadeScaleEntry = false,
    super.settings,
  }) : super(allowSnapshotting: false);

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration =>
      fadeScaleEntry ? const Duration(milliseconds: 600) : Duration.zero;

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 400);

  /// Returning false prevents incoming CupertinoPageRoutes from sliding this route left.
  @override
  bool canTransitionTo(TransitionRoute<dynamic> nextRoute) => false;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return Semantics(
      scopesRoute: true,
      explicitChildNodes: true,
      child: builder(context),
    );
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (!fadeScaleEntry || animation.status == AnimationStatus.completed) {
      return child;
    }
    final curved = CurvedAnimation(parent: animation, curve: Curves.fastOutSlowIn);
    return FadeTransition(
      opacity: curved,
      child: ScaleTransition(
        scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
        child: child,
      ),
    );
  }
}
