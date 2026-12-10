// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'expense_draft_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The Add / Edit expense sheet's draft (#516). Pure state and rules — the
/// widget owns animation, focus and the save flow.

@ProviderFor(ExpenseDraftController)
final expenseDraftControllerProvider = ExpenseDraftControllerFamily._();

/// The Add / Edit expense sheet's draft (#516). Pure state and rules — the
/// widget owns animation, focus and the save flow.
final class ExpenseDraftControllerProvider
    extends $NotifierProvider<ExpenseDraftController, ExpenseDraft> {
  /// The Add / Edit expense sheet's draft (#516). Pure state and rules — the
  /// widget owns animation, focus and the save flow.
  ExpenseDraftControllerProvider._({
    required ExpenseDraftControllerFamily super.from,
    required ExpenseSheetArgs super.argument,
  }) : super(
         retry: null,
         name: r'expenseDraftControllerProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$expenseDraftControllerHash();

  @override
  String toString() {
    return r'expenseDraftControllerProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  ExpenseDraftController create() => ExpenseDraftController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ExpenseDraft value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ExpenseDraft>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is ExpenseDraftControllerProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$expenseDraftControllerHash() =>
    r'1ff15927d466ce61d5445c5a88b7b390b27396dc';

/// The Add / Edit expense sheet's draft (#516). Pure state and rules — the
/// widget owns animation, focus and the save flow.

final class ExpenseDraftControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          ExpenseDraftController,
          ExpenseDraft,
          ExpenseDraft,
          ExpenseDraft,
          ExpenseSheetArgs
        > {
  ExpenseDraftControllerFamily._()
    : super(
        retry: null,
        name: r'expenseDraftControllerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The Add / Edit expense sheet's draft (#516). Pure state and rules — the
  /// widget owns animation, focus and the save flow.

  ExpenseDraftControllerProvider call(ExpenseSheetArgs args) =>
      ExpenseDraftControllerProvider._(argument: args, from: this);

  @override
  String toString() => r'expenseDraftControllerProvider';
}

/// The Add / Edit expense sheet's draft (#516). Pure state and rules — the
/// widget owns animation, focus and the save flow.

abstract class _$ExpenseDraftController extends $Notifier<ExpenseDraft> {
  late final _$args = ref.$arg as ExpenseSheetArgs;
  ExpenseSheetArgs get args => _$args;

  ExpenseDraft build(ExpenseSheetArgs args);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ExpenseDraft, ExpenseDraft>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ExpenseDraft, ExpenseDraft>,
              ExpenseDraft,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
