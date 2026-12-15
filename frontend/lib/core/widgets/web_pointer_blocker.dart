import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';

/// Wraps child in [PointerInterceptor] on web platform to prevent mouse/touch leak into platform views.
class WebPointerBlocker extends StatelessWidget {
  final Widget child;
  final bool intercepting;

  const WebPointerBlocker({
    super.key,
    required this.child,
    this.intercepting = true,
  });

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) {
      return PointerInterceptor(
        intercepting: intercepting,
        child: child,
      );
    }
    return child;
  }
}
