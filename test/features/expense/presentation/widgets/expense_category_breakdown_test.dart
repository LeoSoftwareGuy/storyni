import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/expense/domain/entities/expense_category.dart';
import 'package:traviato/features/expense/presentation/widgets/expense_category_breakdown.dart';

import '../../../../helpers/localized_app.dart';

void main() {
  testWidgets('labels are shares of the total; bars are relative (#482)', (
    tester,
  ) async {
    await tester.pumpWidget(
      localizedApp(
        locale: const Locale('en'),
        home: const Scaffold(
          body: ExpenseCategoryBreakdown(
            totals: [
              MapEntry(ExpenseCategory.transport, 400),
              MapEntry(ExpenseCategory.food, 50),
            ],
          ),
        ),
      ),
    );

    // 400 / 450 and 50 / 450 — not 100 % and 13 %.
    expect(find.text('89%'), findsOneWidget);
    expect(find.text('11%'), findsOneWidget);
    expect(find.text('100%'), findsNothing);

    final bars = tester
        .widgetList<LinearProgressIndicator>(
          find.byType(LinearProgressIndicator),
        )
        .map((bar) => bar.value)
        .toList();
    expect(bars, [1.0, 0.125]);
  });
}
