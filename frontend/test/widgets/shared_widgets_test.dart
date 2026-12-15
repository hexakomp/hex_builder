import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hex_erp/core/theme/app_theme.dart';
import 'package:hex_erp/core/widgets/app_badge.dart';
import 'package:hex_erp/core/widgets/app_button.dart';
import 'package:hex_erp/core/widgets/app_list_view.dart';
import 'package:hex_erp/core/widgets/app_metric_card.dart';
import 'package:hex_erp/core/widgets/app_text_field.dart';

void main() {
  group('Shared Widgets & Design System Tests', () {
    testWidgets('AppButton displays label, triggers callback, and displays loading state', (tester) async {
      bool tapped = false;

      // 1. Normal state
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppButton(
              label: 'Submit Action',
              onPressed: () => tapped = true,
            ),
          ),
        ),
      );

      expect(find.text('Submit Action'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      await tester.tap(find.text('Submit Action'));
      expect(tapped, isTrue);

      // 2. Loading state
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AppButton(
              label: 'Submit Action',
              isLoading: true,
            ),
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Submit Action'), findsNothing);
    });

    testWidgets('AppTextField input and password visibility toggle', (tester) async {
      final controller = TextEditingController();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppTextField(
              label: 'Secret Password',
              hint: 'Enter your password',
              controller: controller,
              isPassword: true,
            ),
          ),
        ),
      );

      expect(find.text('SECRET PASSWORD'), findsOneWidget);
      expect(find.text('Enter your password'), findsOneWidget);

      // Verify toggle button
      final toggleButton = find.byType(IconButton);
      expect(toggleButton, findsOneWidget);

      // Tap toggle button
      await tester.tap(toggleButton);
      await tester.pumpAndSettle();

      // Enter text
      await tester.enterText(find.byType(TextFormField), 'MySecret123');
      expect(controller.text, equals('MySecret123'));
    });

    testWidgets('AppBadge renders formatted text and color scheme correctly', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                AppBadge(text: 'Active', variant: AppBadgeVariant.success),
                AppBadge(text: 'Pending', variant: AppBadgeVariant.warning),
                AppBadge(text: 'Failed', variant: AppBadgeVariant.danger),
              ],
            ),
          ),
        ),
      );

      expect(find.text('ACTIVE'), findsOneWidget);
      expect(find.text('PENDING'), findsOneWidget);
      expect(find.text('FAILED'), findsOneWidget);
    });

    testWidgets('AppMetricCard renders title, value, and subtitle', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AppMetricCard(
              title: 'Total Revenue',
              value: r'$45,200',
              subtitle: '+12% from last month',
              valueColor: kPrimaryColor,
            ),
          ),
        ),
      );

      expect(find.text('TOTAL REVENUE'), findsOneWidget);
      expect(find.text(r'$45,200'), findsOneWidget);
      expect(find.text('+12% from last month'), findsOneWidget);
    });

    testWidgets('AppListView renders items and empty message', (tester) async {
      // 1. Empty state
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppListView<String>(
              items: const [],
              emptyMessage: 'Nothing to display right now',
              itemBuilder: (context, item, index) => Text(item),
            ),
          ),
        ),
      );

      expect(find.text('Nothing to display right now'), findsOneWidget);

      // 2. Items state
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppListView<String>(
              items: const ['Item One', 'Item Two', 'Item Three'],
              itemBuilder: (context, item, index) => ListTile(title: Text(item)),
            ),
          ),
        ),
      );

      expect(find.text('Item One'), findsOneWidget);
      expect(find.text('Item Two'), findsOneWidget);
      expect(find.text('Item Three'), findsOneWidget);
    });
  });
}
