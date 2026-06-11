import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/theme_provider.dart';
import '../../providers/auth_provider.dart' as app_auth;
import 'login_screen.dart';
import '../baker/baker_dashboard_screen.dart';
import '../customer/customer_scaffold.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double>   _fadeAnim;
  late Animation<Offset>   _slideAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _fadeAnim  = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end:   Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) _controller.forward();
    });

    // Auto-navigate after 2.5s based on Firebase auth state
    Future.delayed(const Duration(milliseconds: 2500), () async {
      if (!mounted) return;
      final authProvider = context.read<app_auth.AuthProvider>();
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await authProvider.refreshUser();
        if (!mounted) return;
        if (authProvider.isBaker) {
          Navigator.pushReplacement(context,
              MaterialPageRoute(builder: (_) => const BakerDashboardScreen()));
        } else {
          Navigator.pushReplacement(context,
              MaterialPageRoute(builder: (_) => const CustomerScaffold()));
        }
      } else {
        // Stay on splash or go to login if button pressed
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    
    return Scaffold(
      backgroundColor: Colors.white, // White background
      body: SafeArea(
        child: Stack(
          children: [
            // ── Main content ───────────────────────────────────
            Center(
              child: FadeTransition(
                opacity: _fadeAnim,
                child: SlideTransition(
                  position: _slideAnim,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _LogoMark(),
                        const SizedBox(height: 28),

                        Text(
                          "Baker's Nest",
                          style: GoogleFonts.cormorantGaramond(
                            fontSize: 38,
                            fontWeight: FontWeight.w700,
                            color: AppColors.inkLight,
                            letterSpacing: 0.5,
                            height: 1,
                          ),
                        ),
                        const SizedBox(height: 10),

                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _GoldRule(),
                            const SizedBox(width: 10),
                            Text(
                              'ARTISAN · HOMEMADE',
                              style: GoogleFonts.jost(
                                fontSize: 10,
                                fontWeight: FontWeight.w400,
                                letterSpacing: 0.20,
                                color: AppColors.mutedLight,
                              ),
                            ),
                            const SizedBox(width: 10),
                            _GoldRule(),
                          ],
                        ),

                        const SizedBox(height: 64),

                        // Get Started button
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.push(context,
                                  MaterialPageRoute(
                                      builder: (_) => const LoginScreen()));
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.caramel,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 16),
                            ),
                            child: Text(
                              'Get Started',
                              style: GoogleFonts.jost(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.08,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Sign in link
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Already have an account? ',
                              style: GoogleFonts.jost(
                                fontSize: 13,
                                color: AppColors.mutedLight,
                              ),
                            ),
                            GestureDetector(
                              onTap: () {
                                Navigator.push(context,
                                    MaterialPageRoute(
                                        builder: (_) => const LoginScreen()));
                              },
                              child: Text(
                                'Sign in',
                                style: GoogleFonts.jost(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.caramel,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LogoMark extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 180,
      height: 180,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Image.asset(
        'assets/images/logo.png',
        fit: BoxFit.contain,
      ),
    );
  }
}

class _GoldRule extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 24, height: 1,
      color: AppColors.caramel.withValues(alpha: 0.5),
    );
  }
}
