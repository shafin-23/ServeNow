import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:servenow/core/constants/demo_accounts.dart';
import 'package:servenow/core/theme/app_theme.dart';
import 'package:servenow/features/auth/presentation/providers/auth_controller.dart';
import 'package:servenow/features/auth/presentation/screens/login_screen.dart';
import 'package:servenow/features/auth/presentation/screens/signup_screen.dart';
import 'package:servenow/features/home/presentation/widgets/home_animated_widgets.dart';
import 'package:servenow/features/onboarding/presentation/screens/welcome_screen.dart';
import 'package:servenow/features/services/presentation/widgets/service_image.dart';

class _FakeAuthController extends AuthController {
  @override
  Future<void> build() async {}
}

void main() {
  testWidgets('LoginScreen validates empty input and fills quick login email',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(_FakeAuthController.new),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          home: const LoginScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Welcome Back'), findsOneWidget);
    expect(find.text('Quick Login'), findsOneWidget);
    expect(find.text(QuickLoginAccounts.customer.email), findsOneWidget);
    expect(find.text(QuickLoginAccounts.provider.email), findsOneWidget);

    await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
    await tester.pump();

    expect(find.text('Please enter your email'), findsOneWidget);
    expect(find.text('Please enter your password'), findsOneWidget);

    final fillButtons = find.text('Fill');
    await tester.ensureVisible(fillButtons.first);
    await tester.tap(fillButtons.first);
    await tester.pump();

    // Email is now shown both in Quick Login tile and inside Email TextFormField
    expect(find.text(QuickLoginAccounts.customer.email), findsNWidgets(2));
  });

  testWidgets('SignupScreen renders role selection in dark theme cleanly',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(_FakeAuthController.new),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const SignupScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Create Account'), findsNWidgets(2));
    expect(find.text('I want to join as'), findsOneWidget);
    expect(find.text('Customer'), findsOneWidget);
    expect(find.text('Provider'), findsOneWidget);

    await tester.tap(find.text('Provider'));
    await tester.pumpAndSettle();

    expect(find.text('Full Name'), findsOneWidget);
    expect(find.text('Email Address'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
  });

  testWidgets('ServiceImage renders bundled local asset and fallback',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(
          body: Column(
            children: [
              ServiceImage(
                imageUrl: 'assets/images/services/cleaning_bathroom.jpg',
                width: 120,
                height: 80,
              ),
              ServiceImage(
                imageUrl: null,
                width: 120,
                height: 80,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.byType(Image), findsOneWidget);
    expect(find.byIcon(Icons.home_repair_service_rounded), findsOneWidget);
  });

  testWidgets('HomePromoCarousel and HomeTrustStrip render without overflow',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              HomePromoCarousel(
                slides: [
                  PromoSlideData(
                    badge: 'POPULAR',
                    title: 'Sparkling Clean Home',
                    subtitle: 'Trusted home cleaning at your doorstep.',
                    ctaLabel: 'Book Cleaning',
                    icon: Icons.cleaning_services_rounded,
                    colors: const [Color(0xFF059669), Color(0xFF047857)],
                    onTap: () {},
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const HomeTrustStrip(),
            ],
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Sparkling Clean Home'), findsOneWidget);
    expect(find.text('Verified Pros'), findsOneWidget);
    expect(find.text('Fair Pricing'), findsOneWidget);
    expect(find.text('Fast Booking'), findsOneWidget);
  });

  testWidgets('WelcomeScreen renders tagline, features, and advances slides',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: const WelcomeScreen(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('ServeNow'), findsOneWidget);
    expect(find.text('Services When You Need Them.'), findsOneWidget);
    expect(find.text('8 Categories & 60+ Services'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);

    // Advance to slide 2
    await tester.tap(find.text('Continue'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Book in Seconds, Track Live'), findsOneWidget);

    // Advance to slide 3
    await tester.tap(find.text('Continue'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Chat Direct. Hire or Earn.'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);
  });
}
