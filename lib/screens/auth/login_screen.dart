import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/theme_provider.dart';
import '../../providers/auth_provider.dart';
import '../baker/baker_dashboard_screen.dart';
import '../customer/customer_scaffold.dart';
import 'register_screen.dart';

const String _bakerPin = '2904';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey   = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl  = TextEditingController();

  bool   _showPass      = false;
  bool   _isLoading     = false;
  bool   _googleLoading = false;
  bool   _bakerMode     = false;
  String _pinEntered    = '';
  bool   _pinError      = false;

  late AnimationController _animCtrl;
  late Animation<double>   _fade;
  late Animation<Offset>   _slide;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 650));
    _fade  = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(
        begin: const Offset(0, 0.07), end: Offset.zero)
        .animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut));
    Future.delayed(const Duration(milliseconds: 120),
            () { if (mounted) _animCtrl.forward(); });
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  // ── Email login ───────────────────────────────────────────────────────────
  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    final authProvider = context.read<AuthProvider>();
    final result = await authProvider.loginWithEmail(
      email: _emailCtrl.text.trim(),
      password: _passCtrl.text.trim(),
    );
    
    if (!mounted) return;
    setState(() => _isLoading = false);
    
    if (result) {
      _navigateToHome();
    } else {
      _showSnack(authProvider.errorMessage ?? 'Sign in failed', isError: true);
    }
  }

  // ── Google login ──────────────────────────────────────────────────────────
  Future<void> _handleGoogleSignIn() async {
    setState(() => _googleLoading = true);
    final authProvider = context.read<AuthProvider>();
    final result = await authProvider.signInWithGoogle();
    
    if (!mounted) return;
    setState(() => _googleLoading = false);
    
    if (result) {
      _navigateToHome();
    } else {
      _showSnack(authProvider.errorMessage ?? 'Google sign-in failed', isError: true);
    }
  }

  void _navigateToHome() {
    final authProvider = context.read<AuthProvider>();
    if (authProvider.isBaker) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const BakerDashboardScreen()),
        (_) => false,
      );
    } else {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const CustomerScaffold()),
        (_) => false,
      );
    }
  }

  // ── Forgot password ───────────────────────────────────────────────────────
  Future<void> _handleForgotPassword() async {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      _showSnack('Enter your email above first', isError: true);
      return;
    }
    final authProvider = context.read<AuthProvider>();
    await authProvider.sendPasswordReset(email);
    if (!mounted) return;
    _showSnack('Password reset email sent');
  }

  // ── Baker PIN ─────────────────────────────────────────────────────────────
  void _onPinKey(String key) {
    if (_pinEntered.length >= 4 || _isLoading) return;
    setState(() { _pinEntered += key; _pinError = false; });
    if (_pinEntered.length == 4) {
      Future.delayed(const Duration(milliseconds: 180), _checkPin);
    }
  }

  void _onPinDelete() {
    if (_pinEntered.isEmpty || _isLoading) return;
    setState(() {
      _pinEntered = _pinEntered.substring(0, _pinEntered.length - 1);
      _pinError   = false;
    });
  }

  void _checkPin() async {
    if (_pinEntered == _bakerPin) {
      setState(() => _isLoading = true);
      final authProvider = context.read<AuthProvider>();
      
      // Attempt login with default baker credentials
      final result = await authProvider.loginWithEmail(
        email: 'dharshinidivyarv@gmail.com', 
        password: 'Krishnan@29',
      );

      if (!result) {
        if (mounted) {
           _showSnack('Baker account error: ${authProvider.errorMessage ?? "Ensure dharshinidivyarv@gmail.com exists in Firebase."}', isError: true);
           setState(() { _pinEntered = ''; _isLoading = false; });
        }
        return;
      }

      await authProvider.loginWithBakerPin(_pinEntered);
      
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showSnack('Welcome back, Chef!');
      
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const BakerDashboardScreen()),
        (_) => false,
      );
    } else {
      setState(() { _pinEntered = ''; _pinError = true; });
      HapticFeedback.vibrate();
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: GoogleFonts.jost(fontSize: 13)),
      backgroundColor: isError ? AppColors.error : AppColors.caramel,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      margin: const EdgeInsets.all(16),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final theme  = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final tp     = context.watch<ThemeProvider>();

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Stack(children: [
          // ── Background Decor ──────────────────────────────────────────────
          Positioned(top: -50, right: -50,
              child: _Ring(size: 190, color: AppColors.rose, opacity: isDark ? 0.07 : 0.10)),
          Positioned(top: 100, right: -30,
              child: _Ring(size: 90, color: AppColors.caramel, opacity: isDark ? 0.06 : 0.09)),
          Positioned(bottom: 80, left: -45,
              child: _Ring(size: 140, color: AppColors.rose, opacity: isDark ? 0.05 : 0.08)),

          // ── Theme Toggle ──────────────────────────────────────────────────
          Positioned(top: 12, right: 16,
              child: _ToggleBtn(isDark: isDark, onTap: tp.toggleTheme)),

          // ── Main Content ──────────────────────────────────────────────────
          SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: FadeTransition(
              opacity: _fade,
              child: SlideTransition(
                position: _slide,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 56),
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: _IconBox(isDark: isDark,
                          child: Icon(Icons.arrow_back_ios_new_rounded,
                              size: 15, color: theme.colorScheme.onSurface)),
                    ),
                    const SizedBox(height: 28),

                    // Logo on Login Screen
                    Center(
                      child: Image.asset(
                        'assets/images/logo.png',
                        height: 100,
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(height: 20),

                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: _bakerMode
                          ? _BakerHeading(isDark: isDark, key: const ValueKey('b'))
                          : _CustomerHeading(isDark: isDark, key: const ValueKey('c')),
                    ),
                    const SizedBox(height: 28),

                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      transitionBuilder: (child, anim) =>
                          FadeTransition(opacity: anim, child: child),
                      child: _bakerMode
                          ? Column(
                            children: [
                              if (_isLoading) 
                                const Padding(
                                  padding: EdgeInsets.only(bottom: 20),
                                  child: CircularProgressIndicator(color: AppColors.caramel, strokeWidth: 2),
                                ),
                              _BakerPinPanel(
                                  key: const ValueKey('pin'),
                                  pin: _pinEntered, hasError: _pinError,
                                  isDark: isDark, onKey: _onPinKey, onDelete: _onPinDelete,
                                ),
                            ],
                          )
                          : _CustomerForm(
                        key: const ValueKey('form'),
                        formKey: _formKey,
                        emailCtrl: _emailCtrl, passCtrl: _passCtrl,
                        showPass: _showPass,
                        isLoading: _isLoading,
                        googleLoading: _googleLoading,
                        isDark: isDark,
                        onTogglePass:     () => setState(() => _showPass = !_showPass),
                        onLogin:          _handleLogin,
                        onGoogleSignIn:   _handleGoogleSignIn,
                        onForgotPassword: _handleForgotPassword,
                        onRegister: () => Navigator.push(context,
                            MaterialPageRoute(builder: (_) => const RegisterScreen())),
                      ),
                    ),
                    const SizedBox(height: 80),
                  ],
                ),
              ),
            ),
          ),

          // ── Baker Mode Toggle (Always on top) ──────────────────────────────
          Positioned(
            bottom: 20, right: 20,
            child: GestureDetector(
              onTap: () {
                if (_isLoading) return;
                setState(() {
                  _bakerMode  = !_bakerMode;
                  _pinEntered = '';
                  _pinError   = false;
                });
              },
              child: Container(
                width: 48, height: 48,
                decoration: BoxDecoration(
                  color: isDark ? AppColors.surfaceAltDark : AppColors.surfaceAltLight,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 10, offset: const Offset(0, 4)
                    )
                  ],
                  border: Border.all(
                    color: isDark ? AppColors.borderDark : AppColors.borderLight,
                    width: 0.5,
                  ),
                ),
                child: Icon(
                  _bakerMode ? Icons.person_outline_rounded : Icons.storefront_outlined,
                  size: 22, color: AppColors.caramel,
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
class _CustomerHeading extends StatelessWidget {
  final bool isDark;
  const _CustomerHeading({required this.isDark, super.key});
  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Welcome\nback',
          style: GoogleFonts.cormorantGaramond(fontSize: 36,
              fontWeight: FontWeight.w700,
              color: isDark ? AppColors.inkDark : AppColors.inkLight, height: 1.1)),
      const SizedBox(height: 6),
      Text('Sign in to place your orders',
          style: GoogleFonts.jost(fontSize: 13,
              color: isDark ? AppColors.mutedDark : AppColors.mutedLight)),
    ]);
  }
}

class _BakerHeading extends StatelessWidget {
  final bool isDark;
  const _BakerHeading({required this.isDark, super.key});
  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text("Baker's\nNest",
          style: GoogleFonts.cormorantGaramond(fontSize: 36,
              fontWeight: FontWeight.w700,
              color: isDark ? AppColors.inkDark : AppColors.inkLight, height: 1.1)),
      const SizedBox(height: 6),
      Text('Enter your 4-digit PIN to continue',
          style: GoogleFonts.jost(fontSize: 13,
              color: isDark ? AppColors.mutedDark : AppColors.mutedLight)),
    ]);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
class _CustomerForm extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController emailCtrl, passCtrl;
  final bool showPass, isLoading, googleLoading, isDark;
  final VoidCallback onTogglePass, onLogin, onGoogleSignIn, onForgotPassword, onRegister;

  const _CustomerForm({
    super.key,
    required this.formKey, required this.emailCtrl, required this.passCtrl,
    required this.showPass, required this.isLoading, required this.googleLoading,
    required this.isDark, required this.onTogglePass, required this.onLogin,
    required this.onGoogleSignIn, required this.onForgotPassword, required this.onRegister,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Form(
      key: formKey,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _Label('Email address', isDark: isDark),
        const SizedBox(height: 7),
        TextFormField(
          controller: emailCtrl, keyboardType: TextInputType.emailAddress,
          style: GoogleFonts.jost(fontSize: 14, color: theme.colorScheme.onSurface),
          decoration: InputDecoration(
            hintText: 'you@example.com',
            prefixIcon: Padding(padding: const EdgeInsets.all(13),
                child: _SvgIcon(painter: _MailPainter(
                    color: isDark ? AppColors.mutedDark : AppColors.mutedLight))),
          ),
          validator: (v) {
            if (v == null || v.trim().isEmpty) return 'Enter your email';
            if (!v.contains('@')) return 'Enter a valid email';
            return null;
          },
        ),
        const SizedBox(height: 16),
        _Label('Password', isDark: isDark),
        const SizedBox(height: 7),
        TextFormField(
          controller: passCtrl, obscureText: !showPass,
          style: GoogleFonts.jost(fontSize: 14, color: theme.colorScheme.onSurface),
          decoration: InputDecoration(
            hintText: 'Enter your password',
            prefixIcon: Padding(padding: const EdgeInsets.all(13),
                child: _SvgIcon(painter: _LockPainter(
                    color: isDark ? AppColors.mutedDark : AppColors.mutedLight))),
            suffixIcon: GestureDetector(onTap: onTogglePass,
                child: Padding(padding: const EdgeInsets.all(13),
                    child: _SvgIcon(painter: _EyePainter(visible: showPass,
                        color: isDark ? AppColors.mutedDark : AppColors.mutedLight)))),
          ),
          validator: (v) {
            if (v == null || v.isEmpty) return 'Enter your password';
            if (v.length < 6) return 'At least 6 characters';
            return null;
          },
        ),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: onForgotPassword,
            style: TextButton.styleFrom(padding: EdgeInsets.zero,
                minimumSize: const Size(0, 0),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap),
            child: Text('Forgot password?', style: GoogleFonts.jost(
                fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.rose)),
          ),
        ),
        const SizedBox(height: 24),

        // ── Sign In button ──────────────────────────────────────────────────
        SizedBox(
          width: double.infinity, height: 52,
          child: ElevatedButton(
            onPressed: isLoading ? null : onLogin,
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.caramel,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                elevation: 0),
            child: isLoading
                ? const SizedBox(width: 20, height: 20,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : Text('Sign In', style: GoogleFonts.jost(fontSize: 15,
                fontWeight: FontWeight.w500, color: Colors.white)),
          ),
        ),
        const SizedBox(height: 16),

        // ── Divider ─────────────────────────────────────────────────────────
        Row(children: [
          Expanded(child: Divider(thickness: 0.5,
              color: isDark ? AppColors.borderDark : AppColors.borderLight)),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text('or continue with', style: GoogleFonts.jost(fontSize: 11,
                  color: isDark ? AppColors.mutedDark : AppColors.mutedLight))),
          Expanded(child: Divider(thickness: 0.5,
              color: isDark ? AppColors.borderDark : AppColors.borderLight)),
        ]),
        const SizedBox(height: 16),

        // ── Google button ───────────────────────────────────────────────────
        SizedBox(
          width: double.infinity, height: 52,
          child: OutlinedButton(
            onPressed: googleLoading ? null : onGoogleSignIn,
            style: OutlinedButton.styleFrom(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              side: BorderSide(
                color: isDark ? AppColors.borderDark : AppColors.borderLight,
                width: 1,
              ),
              backgroundColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
            ),
            child: googleLoading
                ? SizedBox(width: 20, height: 20,
                child: CircularProgressIndicator(strokeWidth: 2,
                    color: isDark ? AppColors.mutedDark : AppColors.mutedLight))
                : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              _GoogleLogo(),
              const SizedBox(width: 10),
              Text('Continue with Google', style: GoogleFonts.jost(
                  fontSize: 14, fontWeight: FontWeight.w500,
                  color: isDark ? AppColors.inkDark : AppColors.inkLight)),
            ]),
          ),
        ),
        const SizedBox(height: 24),

        // ── Register link ───────────────────────────────────────────────────
        Center(child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text("New here? ", style: GoogleFonts.jost(fontSize: 13,
              color: isDark ? AppColors.mutedDark : AppColors.mutedLight)),
          GestureDetector(onTap: onRegister,
              child: Text('Create account', style: GoogleFonts.jost(fontSize: 13,
                  fontWeight: FontWeight.w500, color: AppColors.caramel))),
        ])),
      ]),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
class _BakerPinPanel extends StatelessWidget {
  final String pin;
  final bool hasError, isDark;
  final Function(String) onKey;
  final VoidCallback onDelete;

  const _BakerPinPanel({super.key, required this.pin, required this.hasError,
    required this.isDark, required this.onKey, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Row(mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(4, (i) {
            final filled = i < pin.length;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.symmetric(horizontal: 10),
              width: 16, height: 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: filled ? (hasError ? AppColors.error : AppColors.caramel) : Colors.transparent,
                border: Border.all(
                  color: filled ? (hasError ? AppColors.error : AppColors.caramel)
                      : (isDark ? AppColors.borderDark : AppColors.borderLight),
                  width: 1.5,
                ),
              ),
            );
          })),
      AnimatedOpacity(
        opacity: hasError ? 1 : 0,
        duration: const Duration(milliseconds: 200),
        child: Padding(padding: const EdgeInsets.only(top: 12),
            child: Text('Incorrect PIN. Try again.',
                style: GoogleFonts.jost(fontSize: 12, color: AppColors.error))),
      ),
      const SizedBox(height: 36),
      _PinKeypad(isDark: isDark, onKey: onKey, onDelete: onDelete),
    ]);
  }
}

class _PinKeypad extends StatelessWidget {
  final bool isDark;
  final Function(String) onKey;
  final VoidCallback onDelete;
  const _PinKeypad({required this.isDark, required this.onKey, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final keys = ['1','2','3','4','5','6','7','8','9','','0','⌫'];
    return GridView.count(
      crossAxisCount: 3, shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 1.8,
      children: keys.map((k) {
        if (k.isEmpty) return const SizedBox();
        final isDel = k == '⌫';
        return GestureDetector(
          onTap: () => isDel ? onDelete() : onKey(k),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 100),
            decoration: BoxDecoration(
              color: isDel ? Colors.transparent
                  : (isDark ? AppColors.surfaceDark : AppColors.surfaceLight),
              borderRadius: BorderRadius.circular(12),
              border: isDel ? null : Border.all(
                  color: isDark ? AppColors.borderDark : AppColors.borderLight, width: 0.5),
            ),
            child: Center(child: Text(k, style: GoogleFonts.jost(
              fontSize: isDel ? 18 : 22, fontWeight: FontWeight.w400,
              color: isDel ? (isDark ? AppColors.mutedDark : AppColors.mutedLight)
                  : (isDark ? AppColors.inkDark : AppColors.inkLight),
            ))),
          ),
        );
      }).toList(),
    );
  }
}

class _GoogleLogo extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 20, height: 20,
      child: CustomPaint(painter: _GoogleLogoPainter()),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r  = size.width / 2;

    canvas.drawArc(Rect.fromCircle(center: Offset(cx, cy), radius: r),
        -0.52, 2.09, false,
        Paint()..color = const Color(0xFF4285F4)..style = PaintingStyle.stroke..strokeWidth = size.width * 0.22..strokeCap = StrokeCap.butt);

    canvas.drawArc(Rect.fromCircle(center: Offset(cx, cy), radius: r),
        3.67, 1.57, false,
        Paint()..color = const Color(0xFFEA4335)..style = PaintingStyle.stroke..strokeWidth = size.width * 0.22..strokeCap = StrokeCap.butt);

    canvas.drawArc(Rect.fromCircle(center: Offset(cx, cy), radius: r),
        2.09, 1.57, false,
        Paint()..color = const Color(0xFFFBBC05)..style = PaintingStyle.stroke..strokeWidth = size.width * 0.22..strokeCap = StrokeCap.butt);

    canvas.drawArc(Rect.fromCircle(center: Offset(cx, cy), radius: r),
        -0.52, -1.57, false,
        Paint()..color = const Color(0xFF34A853)..style = PaintingStyle.stroke..strokeWidth = size.width * 0.22..strokeCap = StrokeCap.butt);

    canvas.drawRect(
      Rect.fromLTWH(cx, cy - size.height * 0.13, r * 0.85, size.height * 0.26),
      Paint()..color = const Color(0xFF4285F4),
    );
  }
  @override bool shouldRepaint(_GoogleLogoPainter o) => false;
}

class _Label extends StatelessWidget {
  final String text; final bool isDark;
  const _Label(this.text, {required this.isDark});
  @override
  Widget build(BuildContext context) => Text(text, style: GoogleFonts.jost(
      fontSize: 12, fontWeight: FontWeight.w500,
      color: isDark ? AppColors.ink2Dark : AppColors.ink2Light, letterSpacing: 0.04));
}

class _IconBox extends StatelessWidget {
  final bool isDark; final Widget child;
  const _IconBox({required this.isDark, required this.child});
  @override
  Widget build(BuildContext context) => Container(width: 40, height: 40,
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight, width: 0.5),
      ), child: child);
}

class _ToggleBtn extends StatelessWidget {
  final bool isDark; final VoidCallback onTap;
  const _ToggleBtn({required this.isDark, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(onTap: onTap,
      child: Container(width: 40, height: 40,
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight, width: 0.5),
          ),
          child: Icon(isDark ? Icons.wb_sunny_outlined : Icons.nights_stay_outlined,
              size: 18, color: isDark ? AppColors.caramelLight : AppColors.ink2Light)));
}

class _Ring extends StatelessWidget {
  final double size, opacity; final Color color;
  const _Ring({required this.size, required this.color, required this.opacity});
  @override
  Widget build(BuildContext context) => Container(width: size, height: size,
      decoration: BoxDecoration(shape: BoxShape.circle,
          border: Border.all(color: color.withValues(alpha: opacity), width: 1)));
}

class _SvgIcon extends StatelessWidget {
  final CustomPainter painter;
  const _SvgIcon({required this.painter});
  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: const Size(18, 18), painter: painter);
}

class _MailPainter extends CustomPainter {
  final Color color;
  const _MailPainter({required this.color});
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()..color = color..style = PaintingStyle.stroke
      ..strokeWidth = 1.4..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round;
    canvas.drawRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(0, s.height*0.18, s.width, s.height*0.66), const Radius.circular(3)), p);
    canvas.drawPath(Path()..moveTo(0, s.height*0.18)
      ..lineTo(s.width*0.5, s.height*0.58)..lineTo(s.width, s.height*0.18), p);
  }
  @override bool shouldRepaint(_MailPainter o) => o.color != color;
}

class _LockPainter extends CustomPainter {
  final Color color;
  const _LockPainter({required this.color});
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()..color = color..style = PaintingStyle.stroke
      ..strokeWidth = 1.4..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round;
    canvas.drawRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(s.width*0.15, s.height*0.46, s.width*0.70, s.height*0.48),
        const Radius.circular(3)), p);
    canvas.drawPath(Path()
      ..moveTo(s.width*0.30, s.height*0.46)..lineTo(s.width*0.30, s.height*0.28)
      ..arcToPoint(Offset(s.width*0.70, s.height*0.28),
          radius: Radius.circular(s.width*0.20), clockwise: false)
      ..lineTo(s.width*0.70, s.height*0.46), p);
    canvas.drawCircle(Offset(s.width*0.5, s.height*0.68),
        s.width*0.06, p..style = PaintingStyle.fill);
  }
  @override bool shouldRepaint(_LockPainter o) => o.color != color;
}

class _EyePainter extends CustomPainter {
  final bool visible; final Color color;
  const _EyePainter({required this.visible, required this.color});
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()..color = color..style = PaintingStyle.stroke
      ..strokeWidth = 1.4..strokeCap = StrokeCap.round;
    if (visible) {
      canvas.drawPath(Path()
        ..moveTo(s.width*0.05, s.height*0.5)
        ..quadraticBezierTo(s.width*0.5, s.height*0.14, s.width*0.95, s.height*0.5)
        ..quadraticBezierTo(s.width*0.5, s.height*0.86, s.width*0.05, s.height*0.5), p);
      canvas.drawCircle(Offset(s.width*0.5, s.height*0.5), s.width*0.14, p..style = PaintingStyle.stroke);
    } else {
      canvas.drawPath(Path()
        ..moveTo(s.width*0.05, s.height*0.5)
        ..quadraticBezierTo(s.width*0.5, s.height*0.14, s.width*0.95, s.height*0.5)
        ..quadraticBezierTo(s.width*0.5, s.height*0.86, s.width*0.05, s.height*0.5),
          p..color = color.withValues(alpha: 0.25));
      canvas.drawLine(Offset(s.width*0.15, s.height*0.15), Offset(s.width*0.85, s.height*0.85),
          p..color = color..style = PaintingStyle.stroke);
    }
  }
  @override bool shouldRepaint(_EyePainter o) => o.visible != visible || o.color != color;
}
