import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'glass_scope.dart';

/// The app root's [GlassScope] (#663): no blur while iOS's Reduce
/// Transparency or Low Power Mode is on, or on a phone with [isLowMemory]
/// (under 6 GB of RAM, the films' rule). Follows both settings as they
/// change. Android has neither signal, so only [isLowMemory] counts there.
class GlassSupport extends StatefulWidget {
  const GlassSupport({
    required this.isLowMemory,
    required this.child,
    super.key,
  });

  /// Sent by `GlassSupportStream.swift`: a map of `reduceTransparency` and
  /// `lowPower`, once on listening and again on every change.
  static const channel = EventChannel('storyni/glass_support');

  final bool isLowMemory;
  final Widget child;

  @override
  State<GlassSupport> createState() => _GlassSupportState();
}

class _GlassSupportState extends State<GlassSupport> {
  StreamSubscription<Object?>? _subscription;
  bool _isReduced = false;

  @override
  void initState() {
    super.initState();
    if (defaultTargetPlatform != TargetPlatform.iOS) return;
    _subscription = GlassSupport.channel.receiveBroadcastStream().listen(
      _onEvent,
      // Unknown settings: keep the last known look.
      onError: (Object error) =>
          developer.log('settings unknown: $error', name: 'GlassSupport'),
    );
  }

  void _onEvent(Object? event) {
    if (event is! Map) return;
    final isReduced =
        event['reduceTransparency'] == true || event['lowPower'] == true;
    if (isReduced != _isReduced) setState(() => _isReduced = isReduced);
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      GlassScope(blur: !widget.isLowMemory && !_isReduced, child: widget.child);
}
