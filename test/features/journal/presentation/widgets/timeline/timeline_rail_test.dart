import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/core/theme/app_colors.dart';
import 'package:traviato/features/journal/presentation/widgets/timeline/timeline_rail.dart';

void main() {
  testWidgets('photo and note labels share one colour (#533)', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              TimelineRailRow(
                label: '09:10',
                isNote: false,
                child: SizedBox(height: 20),
              ),
              TimelineRailRow(
                label: 'ADDED LATER',
                isNote: false,
                child: SizedBox(height: 20),
              ),
              TimelineRailRow(
                label: '09:30',
                isNote: true,
                child: SizedBox(height: 20),
              ),
            ],
          ),
        ),
      ),
    );
    for (final label in ['09:10', 'ADDED LATER', '09:30']) {
      expect(
        tester.widget<Text>(find.text(label)).style!.color,
        AppColors.primaryLight,
      );
    }
  });
}
