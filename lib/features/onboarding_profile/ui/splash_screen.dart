import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../shell/home_shell.dart';
import '../profile_state.dart';
import 'onboarding_screen.dart';
import '../../../core/i18n/i18n.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1400), _go);
  }

  void _go() {
    if (!mounted) return;
    final hasProfile = ref.read(profileProvider) != null;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => hasProfile ? const HomeShell() : const OnboardingScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.navy,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AppLogo(size: 132),
              const SizedBox(height: 24),
              Text(context.tr('MY HEALTH 360'),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Colors.white, fontWeight: FontWeight.w800, letterSpacing: 2)),
              const SizedBox(height: 6),
              Text(context.tr('Your complete wellness companion'),
                  style: TextStyle(color: Colors.white60)),
            ],
          ),
        ),
      );
}
