// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'entitlement.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether the user has the `my_lesson` premium entitlement.
///
/// Placeholder until RevenueCat (purchases_flutter) is wired in. Debug
/// builds unlock it so the premium screens can be developed.

@ProviderFor(Entitlement)
final entitlementProvider = EntitlementProvider._();

/// Whether the user has the `my_lesson` premium entitlement.
///
/// Placeholder until RevenueCat (purchases_flutter) is wired in. Debug
/// builds unlock it so the premium screens can be developed.
final class EntitlementProvider extends $NotifierProvider<Entitlement, bool> {
  /// Whether the user has the `my_lesson` premium entitlement.
  ///
  /// Placeholder until RevenueCat (purchases_flutter) is wired in. Debug
  /// builds unlock it so the premium screens can be developed.
  EntitlementProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'entitlementProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$entitlementHash();

  @$internal
  @override
  Entitlement create() => Entitlement();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$entitlementHash() => r'7fd35352c2d5fe482ba70aca508dcad835879909';

/// Whether the user has the `my_lesson` premium entitlement.
///
/// Placeholder until RevenueCat (purchases_flutter) is wired in. Debug
/// builds unlock it so the premium screens can be developed.

abstract class _$Entitlement extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
