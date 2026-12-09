// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'entries_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(entriesRepository)
final entriesRepositoryProvider = EntriesRepositoryProvider._();

final class EntriesRepositoryProvider
    extends
        $FunctionalProvider<
          EntriesRepository,
          EntriesRepository,
          EntriesRepository
        >
    with $Provider<EntriesRepository> {
  EntriesRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'entriesRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$entriesRepositoryHash();

  @$internal
  @override
  $ProviderElement<EntriesRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  EntriesRepository create(Ref ref) {
    return entriesRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(EntriesRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<EntriesRepository>(value),
    );
  }
}

String _$entriesRepositoryHash() => r'11249c0c5f781109fc6559c2014c80ac98127301';

@ProviderFor(timeline)
final timelineProvider = TimelineProvider._();

final class TimelineProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<DiaryEntry>>,
          List<DiaryEntry>,
          Stream<List<DiaryEntry>>
        >
    with $FutureModifier<List<DiaryEntry>>, $StreamProvider<List<DiaryEntry>> {
  TimelineProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'timelineProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$timelineHash();

  @$internal
  @override
  $StreamProviderElement<List<DiaryEntry>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<DiaryEntry>> create(Ref ref) {
    return timeline(ref);
  }
}

String _$timelineHash() => r'65d595cc2f45e4d1f367d9173b0d196ef25278ec';

@ProviderFor(entry)
final entryProvider = EntryFamily._();

final class EntryProvider
    extends
        $FunctionalProvider<
          AsyncValue<DiaryEntry?>,
          DiaryEntry?,
          FutureOr<DiaryEntry?>
        >
    with $FutureModifier<DiaryEntry?>, $FutureProvider<DiaryEntry?> {
  EntryProvider._({
    required EntryFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'entryProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$entryHash();

  @override
  String toString() {
    return r'entryProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<DiaryEntry?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<DiaryEntry?> create(Ref ref) {
    final argument = this.argument as String;
    return entry(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is EntryProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$entryHash() => r'344f373e08658c3fa1a84168a7e1cda8196e2e9a';

final class EntryFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<DiaryEntry?>, String> {
  EntryFamily._()
    : super(
        retry: null,
        name: r'entryProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  EntryProvider call(String id) => EntryProvider._(argument: id, from: this);

  @override
  String toString() => r'entryProvider';
}
