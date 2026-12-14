import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uas/app.dart';

void main() {
  testWidgets('TravelMate renders onboarding and navigates to Login screen',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(
      LiquidGlassWidgets.wrap(child: const TravelMateApp()),
    );
    await tester.pumpAndSettle();

    expect(find.text('TravelMate'), findsWidgets);
    expect(find.text('Lewati'), findsOneWidget);

    await tester.tap(find.text('Lewati'));
    await tester.pumpAndSettle();

    expect(find.text('Masuk'), findsWidgets);
    expect(find.text('Daftar'), findsOneWidget);
    expect(find.text('Lupa password?'), findsOneWidget);
  });
}
