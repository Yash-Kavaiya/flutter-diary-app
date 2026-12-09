import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'entitlement.g.dart';

/// Whether the user has the `my_lesson` premium entitlement.
///
/// Placeholder until RevenueCat (purchases_flutter) is wired in. Debug
/// builds unlock it so the premium screens can be developed.
@Riverpod(keepAlive: true)
class Entitlement extends _$Entitlement {
  @override
  bool build() => !kReleaseMode;

  void setPremium(bool value) => state = value;
}
