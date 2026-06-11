import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../providers/theme_provider.dart';
import '../../providers/auth_provider.dart';
import '../../core/theme/app_colors.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen>
    with SingleTickerProviderStateMixin {
  final _formKey            = GlobalKey<FormState>();
  final _nameController     = TextEditingController();
  final _emailController    = TextEditingController();
  final _phoneController    = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController  = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirm  = true;
  bool _isLoading       = false;
  bool _googleLoading   = false;
  bool _agreedToTerms   = false;

  late AnimationController _animCtrl;
  late Animation<double>   _fade;
  late Animation<Offset>   _slide;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 650));
    _fade  = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(begin: const Offset(0, 0.07), end: Offset.zero)
        .animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut));
    Future.delayed(const Duration(milliseconds: 120),
            () { if (mounted) _animCtrl.forward(); });
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  // ── Email register ────────────────────────────────────────────────────────
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_agreedToTerms) {
      _showSnack('Please agree to the terms to continue', isError: true);
      return;
    }
    setState(() => _isLoading = true);
    final authProvider = context.read<AuthProvider>();
    final result = await authProvider.register(
      name:     _nameController.text.trim(),
      email:    _emailController.text.trim(),
      phone:    _phoneController.text.trim(),
      password: _passwordController.text.trim(),
    );
    if (!mounted) return;
    setState(() => _isLoading = false);
    if (!result) {
      _showSnack(authProvider.errorMessage ?? 'Registration failed', isError: true);
    }
    // Navigation handled by auth state listener
  }

  // ── Google register/login ─────────────────────────────────────────────────
  Future<void> _handleGoogleSignIn() async {
    setState(() => _googleLoading = true);
    final authProvider = context.read<AuthProvider>();
    final result = await authProvider.signInWithGoogle();
    if (!mounted) return;
    setState(() => _googleLoading = false);
    if (!result) {
      _showSnack(authProvider.errorMessage ?? 'Google sign-in failed', isError: true);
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tp     = context.watch<ThemeProvider>();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Stack(children: [
          Positioned(top: -50, right: -50,
              child: _Ring(size: 190, color: AppColors.rose, opacity: isDark ? 0.07 : 0.10)),
          Positioned(top: 100, right: -30,
              child: _Ring(size: 90, color: AppColors.caramel, opacity: isDark ? 0.06 : 0.09)),
          Positioned(bottom: 80, left: -45,
              child: _Ring(size: 140, color: AppColors.rose, opacity: isDark ? 0.05 : 0.08)),

          Positioned(top: 12, right: 16,
              child: _ToggleBtn(isDark: isDark, onTap: tp.toggleTheme)),

          FadeTransition(
            opacity: _fade,
            child: SlideTransition(
              position: _slide,
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 56),
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: _IconBox(isDark: isDark,
                            child: Icon(Icons.arrow_back_ios_new_rounded,
                                size: 15,
                                color: Theme.of(context).colorScheme.onSurface)),
                      ),
                      const SizedBox(height: 28),

                      _HeaderSection(isDark: isDark),
                      const SizedBox(height: 30),

                      // ── Google button (top) ─────────────────────────────
                      SizedBox(
                        width: double.infinity, height: 52,
                        child: OutlinedButton(
                          onPressed: _googleLoading ? null : _handleGoogleSignIn,
                          style: OutlinedButton.styleFrom(
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14)),
                            side: BorderSide(
                              color: isDark ? AppColors.borderDark : AppColors.borderLight,
                              width: 1,
                            ),
                            backgroundColor: isDark
                                ? AppColors.surfaceDark : AppColors.surfaceLight,
                          ),
                          child: _googleLoading
                              ? SizedBox(width: 20, height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2,
                                  color: isDark ? AppColors.mutedDark : AppColors.mutedLight))
                              : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                            _GoogleLogo(),
                            const SizedBox(width: 10),
                            Text('Continue with Google',
                                style: GoogleFonts.jost(fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    color: isDark ? AppColors.inkDark : AppColors.inkLight)),
                          ]),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // ── Divider ─────────────────────────────────────────
                      Row(children: [
                        Expanded(child: Divider(thickness: 0.5,
                            color: isDark ? AppColors.borderDark : AppColors.borderLight)),
                        Padding(padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text('or register with email',
                                style: GoogleFonts.jost(fontSize: 11,
                                    color: isDark ? AppColors.mutedDark : AppColors.mutedLight))),
                        Expanded(child: Divider(thickness: 0.5,
                            color: isDark ? AppColors.borderDark : AppColors.borderLight)),
                      ]),
                      const SizedBox(height: 20),

                      // ── Form fields ─────────────────────────────────────
                      _FieldLabel('Full Name', isDark: isDark),
                      const SizedBox(height: 7),
                      _buildField(controller: _nameController, hint: 'Your name',
                          isDark: isDark, prefixIcon: Icons.person_outline_rounded,
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) return 'Enter your name';
                            if (v.trim().length < 2) return 'At least 2 characters';
                            return null;
                          }),
                      const SizedBox(height: 16),

                      _FieldLabel('Email Address', isDark: isDark),
                      const SizedBox(height: 7),
                      _buildField(controller: _emailController, hint: 'you@example.com',
                          isDark: isDark, prefixIcon: Icons.mail_outline_rounded,
                          keyboardType: TextInputType.emailAddress,
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) return 'Enter your email';
                            if (!v.contains('@')) return 'Enter a valid email';
                            return null;
                          }),
                      const SizedBox(height: 16),

                      _FieldLabel('Phone Number', isDark: isDark),
                      const SizedBox(height: 7),
                      _buildField(controller: _phoneController, hint: '+91 98765 43210',
                          isDark: isDark, prefixIcon: Icons.phone_outlined,
                          keyboardType: TextInputType.phone,
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) return 'Enter your phone number';
                            final digits = v.replaceAll(RegExp(r'\D'), '');
                            if (digits.length < 10) return 'Enter a valid phone number';
                            return null;
                          }),
                      const SizedBox(height: 16),

                      _FieldLabel('Password', isDark: isDark),
                      const SizedBox(height: 7),
                      _buildPasswordField(controller: _passwordController,
                          hint: 'Min. 8 characters', isDark: isDark,
                          obscure: _obscurePassword,
                          onToggle: () => setState(() => _obscurePassword = !_obscurePassword),
                          validator: (v) {
                            if (v == null || v.isEmpty) return 'Enter a password';
                            if (v.length < 8) return 'At least 8 characters';
                            return null;
                          }),
                      const SizedBox(height: 16),

                      _FieldLabel('Confirm Password', isDark: isDark),
                      const SizedBox(height: 7),
                      _buildPasswordField(controller: _confirmController,
                          hint: 'Re-enter password', isDark: isDark,
                          obscure: _obscureConfirm,
                          onToggle: () => setState(() => _obscureConfirm = !_obscureConfirm),
                          validator: (v) {
                            if (v == null || v.isEmpty) return 'Confirm your password';
                            if (v != _passwordController.text) return 'Passwords do not match';
                            return null;
                          }),
                      const SizedBox(height: 20),

                      _TermsRow(isDark: isDark, agreed: _agreedToTerms,
                          onChanged: (v) => setState(() => _agreedToTerms = v ?? false)),
                      const SizedBox(height: 28),

                      SizedBox(
                        width: double.infinity, height: 52,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _submit,
                          style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.caramel,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14)),
                              elevation: 0),
                          child: _isLoading
                              ? const SizedBox(width: 20, height: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                              : Text('Create Account', style: GoogleFonts.jost(
                              fontSize: 15, fontWeight: FontWeight.w500,
                              color: Colors.white)),
                        ),
                      ),
                      const SizedBox(height: 20),

                      Center(child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text('Already have an account? ', style: GoogleFonts.jost(fontSize: 13,
                            color: isDark ? AppColors.mutedDark : AppColors.mutedLight)),
                        GestureDetector(onTap: () => Navigator.pop(context),
                            child: Text('Sign in', style: GoogleFonts.jost(fontSize: 13,
                                fontWeight: FontWeight.w500, color: AppColors.caramel))),
                      ])),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller, required String hint,
    required bool isDark, required IconData prefixIcon,
    TextInputType? keyboardType, String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller, keyboardType: keyboardType, validator: validator,
      style: GoogleFonts.jost(fontSize: 14,
          color: isDark ? AppColors.inkDark : AppColors.inkLight),
      decoration: _decor(hint: hint, isDark: isDark,
          prefix: Icon(prefixIcon, size: 18,
              color: isDark ? AppColors.mutedDark : AppColors.mutedLight)),
    );
  }

  Widget _buildPasswordField({
    required TextEditingController controller, required String hint,
    required bool isDark, required bool obscure, required VoidCallback onToggle,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller, obscureText: obscure, validator: validator,
      style: GoogleFonts.jost(fontSize: 14,
          color: isDark ? AppColors.inkDark : AppColors.inkLight),
      decoration: _decor(
        hint: hint, isDark: isDark,
        prefix: Icon(Icons.lock_outline_rounded, size: 18,
            color: isDark ? AppColors.mutedDark : AppColors.mutedLight),
        suffix: GestureDetector(onTap: onToggle,
            child: Icon(obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                size: 18, color: isDark ? AppColors.mutedDark : AppColors.mutedLight)),
      ),
    );
  }

  InputDecoration _decor({required String hint, required bool isDark,
    Widget? prefix, Widget? suffix}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.jost(fontSize: 14,
          color: (isDark ? AppColors.mutedDark : AppColors.mutedLight).withValues(alpha: 0.6)),
      prefixIcon: prefix != null
          ? Padding(padding: const EdgeInsets.all(13), child: prefix) : null,
      suffixIcon: suffix != null
          ? Padding(padding: const EdgeInsets.all(13), child: suffix) : null,
      filled: true,
      fillColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
              color: isDark ? AppColors.borderDark : AppColors.borderLight, width: 0.5)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
              color: isDark ? AppColors.borderDark : AppColors.borderLight, width: 0.5)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.caramel, width: 1.5)),
      errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppColors.rose, width: 1.2)),
      focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppColors.rose, width: 1.5)),
      errorStyle: GoogleFonts.jost(fontSize: 11, color: AppColors.rose),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Google Logo (pure Flutter, no asset needed)
// ─────────────────────────────────────────────────────────────────────────────
class _GoogleLogo extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SizedBox(
      width: 20, height: 20,
      child: CustomPaint(painter: _GoogleLogoPainter()));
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
  @override
  bool shouldRepaint(_GoogleLogoPainter o) => false;
}

// ─────────────────────────────────────────────────────────────────────────────
class _HeaderSection extends StatelessWidget {
  final bool isDark;
  const _HeaderSection({required this.isDark});
  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Create\nAccount', style: GoogleFonts.cormorantGaramond(
          fontSize: 36, fontWeight: FontWeight.w700,
          color: isDark ? AppColors.inkDark : AppColors.inkLight, height: 1.1)),
      const SizedBox(height: 6),
      Text('Join Baker\'s Nest and order fresh-baked goodness',
          style: GoogleFonts.jost(fontSize: 13,
              color: isDark ? AppColors.mutedDark : AppColors.mutedLight)),
    ]);
  }
}

class _FieldLabel extends StatelessWidget {
  final String text; final bool isDark;
  const _FieldLabel(this.text, {required this.isDark});
  @override
  Widget build(BuildContext context) => Text(text, style: GoogleFonts.jost(
      fontSize: 12, fontWeight: FontWeight.w500,
      color: isDark ? AppColors.ink2Dark : AppColors.ink2Light, letterSpacing: 0.04));
}

class _TermsRow extends StatelessWidget {
  final bool isDark, agreed;
  final ValueChanged<bool?> onChanged;
  const _TermsRow({required this.isDark, required this.agreed, required this.onChanged});
  @override
  Widget build(BuildContext context) {
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 22, height: 22,
          child: Checkbox(value: agreed, onChanged: onChanged,
              activeColor: AppColors.caramel,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
              side: BorderSide(
                  color: isDark ? AppColors.borderDark : AppColors.borderLight, width: 1.5))),
      const SizedBox(width: 10),
      Expanded(child: RichText(text: TextSpan(
        style: GoogleFonts.jost(fontSize: 13,
            color: isDark ? AppColors.mutedDark : AppColors.mutedLight, height: 1.5),
        children: [
          const TextSpan(text: 'I agree to the '),
          TextSpan(text: 'Terms of Service', style: GoogleFonts.jost(color: AppColors.rose,
              fontWeight: FontWeight.w500, decoration: TextDecoration.underline,
              decorationColor: AppColors.rose)),
          const TextSpan(text: ' and '),
          TextSpan(text: 'Privacy Policy', style: GoogleFonts.jost(color: AppColors.rose,
              fontWeight: FontWeight.w500, decoration: TextDecoration.underline,
              decorationColor: AppColors.rose)),
          const TextSpan(text: ' of Baker\'s Nest'),
        ],
      ))),
    ]);
  }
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