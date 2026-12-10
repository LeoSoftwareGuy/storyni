// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'expense_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(expenseRemoteDataSource)
final expenseRemoteDataSourceProvider = ExpenseRemoteDataSourceProvider._();

final class ExpenseRemoteDataSourceProvider
    extends
        $FunctionalProvider<
          ExpenseRemoteDataSource,
          ExpenseRemoteDataSource,
          ExpenseRemoteDataSource
        >
    with $Provider<ExpenseRemoteDataSource> {
  ExpenseRemoteDataSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'expenseRemoteDataSourceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$expenseRemoteDataSourceHash();

  @$internal
  @override
  $ProviderElement<ExpenseRemoteDataSource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ExpenseRemoteDataSource create(Ref ref) {
    return expenseRemoteDataSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ExpenseRemoteDataSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ExpenseRemoteDataSource>(value),
    );
  }
}

String _$expenseRemoteDataSourceHash() =>
    r'767648d5858c25fb17eea4ae6780fa33fb8baf1c';

@ProviderFor(expenseRepository)
final expenseRepositoryProvider = ExpenseRepositoryProvider._();

final class ExpenseRepositoryProvider
    extends
        $FunctionalProvider<
          ExpenseRepository,
          ExpenseRepository,
          ExpenseRepository
        >
    with $Provider<ExpenseRepository> {
  ExpenseRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'expenseRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$expenseRepositoryHash();

  @$internal
  @override
  $ProviderElement<ExpenseRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ExpenseRepository create(Ref ref) {
    return expenseRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ExpenseRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ExpenseRepository>(value),
    );
  }
}

String _$expenseRepositoryHash() => r'be819d392ac0aea017d8ef878b6b524e0606ac01';

/// The suggestion chips of Add expense (#516): this memory's earlier
/// descriptions, most recent first. A failed read just means no chips.

@ProviderFor(expenseSuggestions)
final expenseSuggestionsProvider = ExpenseSuggestionsFamily._();

/// The suggestion chips of Add expense (#516): this memory's earlier
/// descriptions, most recent first. A failed read just means no chips.

final class ExpenseSuggestionsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<ExpenseSuggestion>>,
          List<ExpenseSuggestion>,
          FutureOr<List<ExpenseSuggestion>>
        >
    with
        $FutureModifier<List<ExpenseSuggestion>>,
        $FutureProvider<List<ExpenseSuggestion>> {
  /// The suggestion chips of Add expense (#516): this memory's earlier
  /// descriptions, most recent first. A failed read just means no chips.
  ExpenseSuggestionsProvider._({
    required ExpenseSuggestionsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'expenseSuggestionsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$expenseSuggestionsHash();

  @override
  String toString() {
    return r'expenseSuggestionsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<ExpenseSuggestion>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<ExpenseSuggestion>> create(Ref ref) {
    final argument = this.argument as String;
    return expenseSuggestions(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ExpenseSuggestionsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$expenseSuggestionsHash() =>
    r'f8073b85ef978ceff7f2c0585b9066bb6fa4fcd8';

/// The suggestion chips of Add expense (#516): this memory's earlier
/// descriptions, most recent first. A failed read just means no chips.

final class ExpenseSuggestionsFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<ExpenseSuggestion>>, String> {
  ExpenseSuggestionsFamily._()
    : super(
        retry: null,
        name: r'expenseSuggestionsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The suggestion chips of Add expense (#516): this memory's earlier
  /// descriptions, most recent first. A failed read just means no chips.

  ExpenseSuggestionsProvider call(String tripId) =>
      ExpenseSuggestionsProvider._(argument: tripId, from: this);

  @override
  String toString() => r'expenseSuggestionsProvider';
}
