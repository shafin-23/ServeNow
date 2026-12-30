import 'dart:math' as math;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with SingleTickerProviderStateMixin {
  final PageController _pageController = PageController();
  late final AnimationController _floatController;
  int _currentPage = 0;

  static const List<_OnboardingSlide> _slides = [
    _OnboardingSlide(
      eyebrow: 'WELCOME TO SERVENOW',
      title: AppConstants.tagline,
      description:
          'Your trusted on-demand home service marketplace. From deep cleaning and AC servicing to plumbing, electrical, beauty & shifting — all in one app.',
      heroIcon: Icons.home_repair_service_rounded,
      orbitIcons: [
        Icons.cleaning_services_rounded,
        Icons.plumbing_rounded,
        Icons.electrical_services_rounded,
        Icons.ac_unit_rounded,
      ],
      accentColor: AppColors.primary,
      features: [
        _FeatureItem(
          icon: Icons.grid_view_rounded,
          title: '8 Categories & 60+ Services',
          subtitle: 'Cleaning, Repair, Plumbing, Electrical, Painting, Beauty & more',
        ),
        _FeatureItem(
          icon: Icons.verified_user_outlined,
          title: 'Verified Local Professionals',
          subtitle: 'Browse real provider profiles, ratings, and customer reviews',
        ),
      ],
    ),
    _OnboardingSlide(
      eyebrow: 'EFFORTLESS BOOKING',
      title: 'Book in Seconds, Track Live',
      description:
          'Pick an available date and time slot with zero phone calls, pay Cash on Service, and track every booking step in real time.',
      heroIcon: Icons.event_available_rounded,
      orbitIcons: [
        Icons.calendar_month_rounded,
        Icons.schedule_rounded,
        Icons.payments_outlined,
        Icons.notifications_active_outlined,
      ],
      accentColor: AppColors.info,
      features: [
        _FeatureItem(
          icon: Icons.schedule_rounded,
          title: 'Live Slot Availability',
          subtitle: 'Instant date & time slots with automatic conflict prevention',
        ),
        _FeatureItem(
          icon: Icons.payments_outlined,
          title: 'Transparent Pricing (৳)',
          subtitle: 'Clear upfront rates with convenient Cash on Service',
        ),
      ],
    ),
    _OnboardingSlide(
      eyebrow: 'BUILT FOR EVERYONE',
      title: 'Chat Direct. Hire or Earn.',
      description:
          'Message providers directly from any service page before booking — or join ServeNow as a Service Provider to manage bookings and grow your income.',
      heroIcon: Icons.forum_rounded,
      orbitIcons: [
        Icons.chat_bubble_rounded,
        Icons.star_rounded,
        Icons.storefront_rounded,
        Icons.trending_up_rounded,
      ],
      accentColor: AppColors.primaryDark,
      features: [
        _FeatureItem(
          icon: Icons.chat_bubble_outline_rounded,
          title: 'Pre-Booking & Live Chat',
          subtitle: 'Ask questions right from any service page with live updates',
        ),
        _FeatureItem(
          icon: Icons.workspace_premium_outlined,
          title: 'Customer & Provider Modes',
          subtitle: 'Choose your role at signup to book services or offer your own',
        ),
      ],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _floatController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  void _goNext() {
    if (_currentPage < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      );
    } else {
      context.go('/signup');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final isLastPage = _currentPage == _slides.length - 1;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              children: [
                // Top Brand Header + Skip
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 16, 4),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              AppColors.primary,
                              AppColors.primaryDark,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(
                          Icons.home_repair_service_rounded,
                          color: Colors.white,
                          size: 21,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        AppConstants.appName,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: colorScheme.onSurface,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: () => context.go('/login'),
                        child: const Text(
                          'Skip',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),

                // Animated Slides
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: _slides.length,
                    onPageChanged: (index) {
                      setState(() => _currentPage = index);
                    },
                    itemBuilder: (context, index) {
                      return _buildSlidePage(
                        context,
                        _slides[index],
                        isDark: isDark,
                      );
                    },
                  ),
                ),

                // Page Indicators + Bottom CTAs
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(_slides.length, (index) {
                          final active = index == _currentPage;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 260),
                            curve: Curves.easeOut,
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            width: active ? 28 : 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: active
                                  ? colorScheme.primary
                                  : theme.dividerColor,
                              borderRadius: BorderRadius.circular(20),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 22),

                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: _goNext,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 220),
                            child: Row(
                              key: ValueKey(isLastPage),
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  isLastPage ? 'Get Started' : 'Continue',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Icon(Icons.arrow_forward_rounded, size: 19),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            'Already have an account? ',
                            style: TextStyle(
                              fontSize: 13,
                              color: isDark
                                  ? Colors.white70
                                  : AppColors.secondaryText,
                            ),
                          ),
                          TextButton(
                            onPressed: () => context.go('/login'),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 4,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text(
                              'Login',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSlidePage(
    BuildContext context,
    _OnboardingSlide slide, {
    required bool isDark,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
      child: Column(
        children: [
          // Animated Floating Illustration Stage
          SizedBox(
            height: 210,
            child: AnimatedBuilder(
              animation: _floatController,
              builder: (context, _) {
                final dy = math.sin(_floatController.value * math.pi) * 8;
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    // Outer ambient ring
                    Container(
                      width: 184,
                      height: 184,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: slide.accentColor.withValues(
                          alpha: isDark ? 0.12 : 0.08,
                        ),
                      ),
                    ),
                    // Inner ambient ring
                    Container(
                      width: 136,
                      height: 136,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: slide.accentColor.withValues(
                          alpha: isDark ? 0.20 : 0.13,
                        ),
                      ),
                    ),
                    // Floating center hero medallion
                    Transform.translate(
                      offset: Offset(0, -dy),
                      child: Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              slide.accentColor,
                              AppColors.primaryDark,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(28),
                          boxShadow: [
                            BoxShadow(
                              color: slide.accentColor.withValues(alpha: 0.35),
                              blurRadius: 24,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: Icon(
                          slide.heroIcon,
                          size: 46,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    // Orbiting mini feature badges
                    _orbitBadge(
                      icon: slide.orbitIcons[0],
                      offset: Offset(-82, -46 + dy * 0.6),
                      color: AppColors.primary,
                      surface: colorScheme.surface,
                      border: theme.dividerColor,
                    ),
                    _orbitBadge(
                      icon: slide.orbitIcons[1],
                      offset: Offset(84, -38 - dy * 0.5),
                      color: AppColors.secondary,
                      surface: colorScheme.surface,
                      border: theme.dividerColor,
                    ),
                    _orbitBadge(
                      icon: slide.orbitIcons[2],
                      offset: Offset(-76, 52 - dy * 0.4),
                      color: AppColors.info,
                      surface: colorScheme.surface,
                      border: theme.dividerColor,
                    ),
                    _orbitBadge(
                      icon: slide.orbitIcons[3],
                      offset: Offset(78, 48 + dy * 0.5),
                      color: AppColors.primary,
                      surface: colorScheme.surface,
                      border: theme.dividerColor,
                    ),
                  ],
                );
              },
            ),
          ),

          const SizedBox(height: 12),

          // Eyebrow pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: colorScheme.primary.withValues(
                alpha: isDark ? 0.18 : 0.10,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              slide.eyebrow,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                color: colorScheme.primary,
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Headline / Tagline
          Text(
            slide.title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.w800,
              height: 1.2,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 10),

          // Description
          Text(
            slide.description,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.5,
              color: isDark ? Colors.white70 : AppColors.secondaryText,
            ),
          ),
          const SizedBox(height: 22),

          // Feature Highlights List (staggered entrance)
          ...List.generate(slide.features.length, (i) {
            final feature = slide.features[i];
            return TweenAnimationBuilder<double>(
              key: ValueKey('${slide.title}_$i'),
              tween: Tween(begin: 0, end: 1),
              duration: Duration(milliseconds: 380 + (i * 120)),
              curve: Curves.easeOutCubic,
              builder: (context, value, child) {
                return Opacity(
                  opacity: value,
                  child: Transform.translate(
                    offset: Offset(0, 14 * (1 - value)),
                    child: child,
                  ),
                );
              },
              child: Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colorScheme.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: theme.dividerColor),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: colorScheme.primary.withValues(
                          alpha: isDark ? 0.16 : 0.10,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        feature.icon,
                        size: 21,
                        color: colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            feature.title,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            feature.subtitle,
                            style: TextStyle(
                              fontSize: 12,
                              height: 1.35,
                              color: isDark
                                  ? Colors.white60
                                  : AppColors.secondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _orbitBadge({
    required IconData icon,
    required Offset offset,
    required Color color,
    required Color surface,
    required Color border,
  }) {
    return Transform.translate(
      offset: offset,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: surface,
          shape: BoxShape.circle,
          border: Border.all(color: border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(icon, size: 20, color: color),
      ),
    );
  }
}

class _OnboardingSlide {
  const _OnboardingSlide({
    required this.eyebrow,
    required this.title,
    required this.description,
    required this.heroIcon,
    required this.orbitIcons,
    required this.accentColor,
    required this.features,
  });

  final String eyebrow;
  final String title;
  final String description;
  final IconData heroIcon;
  final List<IconData> orbitIcons;
  final Color accentColor;
  final List<_FeatureItem> features;
}

class _FeatureItem {
  const _FeatureItem({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;
}
