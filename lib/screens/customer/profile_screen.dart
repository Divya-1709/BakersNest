// =============================================================================
// PROFILE SCREEN
// Place at: lib/screens/customer/profile_screen.dart
// =============================================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../models/user_model.dart';
import '../auth/login_screen.dart';
import 'order_history_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animCtrl;
  late Animation<double> _fade;

  bool _isEditingProfile = false;
  bool _isSaving = false;

  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 450));
    _fade = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _animCtrl.forward();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = context.read<AuthProvider>().user;
      if (user != null) {
        _nameCtrl.text = user.name;
        _phoneCtrl.text = user.phone;
      }
    });
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    final auth = context.read<AuthProvider>();
    setState(() => _isSaving = true);
    final success = await auth.updateProfile(
      name: _nameCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
    );
    setState(() {
      _isSaving = false;
      if (success) _isEditingProfile = false;
    });
    if (mounted) {
      _showSnack(
          success ? 'Profile updated!' : 'Failed to update. Try again.',
          isError: !success);
    }
  }

  Future<void> _signOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surfaceLight,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Sign Out?',
            style: GoogleFonts.cormorantGaramond(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.inkLight)),
        content: Text('You will need to log in again.',
            style: GoogleFonts.jost(fontSize: 13, color: AppColors.mutedLight)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel',
                style: GoogleFonts.jost(color: AppColors.mutedLight)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Sign Out',
                style: GoogleFonts.jost(
                    color: AppColors.error, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    await context.read<AuthProvider>().signOut();
    if (mounted) {
      Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const LoginScreen()),
              (_) => false);
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg,
          style: GoogleFonts.jost(fontSize: 13, color: Colors.white)),
      backgroundColor: isError ? AppColors.error : AppColors.pistachio,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      margin: const EdgeInsets.all(16),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.bgLight,
        appBar: _buildAppBar(),
        body: Consumer<AuthProvider>(
          builder: (context, auth, _) {
            final user = auth.user;
            if (user == null) {
              return const Center(
                  child: CircularProgressIndicator(color: AppColors.caramel));
            }

            return FadeTransition(
              opacity: _fade,
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 40),
                child: Column(
                  children: [
                    _buildProfileHeader(auth, user),
                    if (_isEditingProfile)
                      _buildEditForm(auth)
                    else ...[
                      _buildLoyaltyCard(user),
                      _buildSection('Account', [
                        _buildNavTile(
                          icon: Icons.receipt_long_outlined,
                          label: 'My Orders',
                          subtitle: 'View order history',
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) =>
                                  const OrderHistoryScreen())),
                        ),
                        _buildNavTile(
                          icon: Icons.location_on_outlined,
                          label: 'Saved Addresses',
                          subtitle: 'Manage delivery addresses',
                          onTap: () =>
                              _showSnack('Addresses screen coming soon!'),
                        ),
                        _buildNavTile(
                          icon: Icons.favorite_border_rounded,
                          label: 'Wishlist',
                          subtitle: 'Your saved items',
                          onTap: () =>
                              _showSnack('Wishlist coming soon!'),
                        ),
                      ]),
                      _buildSection('Preferences', [
                        _buildToggleTile(
                          icon: Icons.dark_mode_outlined,
                          label: 'Dark Mode',
                          subtitle: 'Switch to dark theme',
                          value: context
                              .watch<ThemeProvider>()
                              .isDark,
                          onChanged: (_) => context
                              .read<ThemeProvider>()
                              .toggleTheme(),
                        ),
                        _buildToggleTile(
                          icon: Icons.notifications_outlined,
                          label: 'Notifications',
                          subtitle: 'Order updates & offers',
                          value: user.notificationsEnabled,
                          onChanged: (_) =>
                              _showSnack('Notification settings saved'),
                        ),
                      ]),
                      _buildSection('Support', [
                        _buildNavTile(
                          icon: Icons.help_outline_rounded,
                          label: 'Help & FAQ',
                          subtitle: 'Get answers to common questions',
                          onTap: () => _showSnack('Help center coming soon!'),
                        ),
                        _buildNavTile(
                          icon: Icons.policy_outlined,
                          label: 'Privacy Policy',
                          subtitle: 'How we handle your data',
                          onTap: () => _showSnack('Opening policy...'),
                        ),
                        _buildNavTile(
                          icon: Icons.info_outline_rounded,
                          label: 'About Baker\'s Nest',
                          subtitle: 'Version 1.0.0',
                          onTap: () => _showAboutSheet(),
                          showChevron: false,
                        ),
                      ]),
                      _buildSignOutButton(),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: AppColors.surfaceLight,
      elevation: 0,
      automaticallyImplyLeading: false,
      title: Text('Profile',
          style: GoogleFonts.cormorantGaramond(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.inkLight)),
      centerTitle: true,
      actions: [
        if (!_isEditingProfile)
          TextButton(
            onPressed: () => setState(() => _isEditingProfile = true),
            child: Text('Edit',
                style: GoogleFonts.jost(
                    fontSize: 13,
                    color: AppColors.caramel,
                    fontWeight: FontWeight.w600)),
          ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(0.5),
        child: Container(height: 0.5, color: AppColors.borderLight),
      ),
    );
  }

  // ── Profile Header ─────────────────────────────────────────────────────────
  Widget _buildProfileHeader(AuthProvider auth, UserModel user) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
      decoration: const BoxDecoration(
        color: AppColors.surfaceLight,
        border: Border(
            bottom: BorderSide(color: AppColors.borderLight, width: 0.5)),
      ),
      child: Column(
        children: [
          // Avatar
          Stack(
            alignment: Alignment.bottomRight,
            children: [
              Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border:
                  Border.all(color: AppColors.caramelLight, width: 2.5),
                ),
                child: ClipOval(
                  child: user.profileImageUrl != null
                      ? Image.network(user.profileImageUrl!,
                      fit: BoxFit.cover)
                      : Container(
                    color: AppColors.surfaceAltLight,
                    child: Center(
                      child: Text(
                        user.name.isNotEmpty
                            ? user.name[0].toUpperCase()
                            : 'U',
                        style: GoogleFonts.cormorantGaramond(
                            fontSize: 34,
                            fontWeight: FontWeight.w700,
                            color: AppColors.caramel),
                      ),
                    ),
                  ),
                ),
              ),
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: AppColors.caramel,
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: AppColors.surfaceLight, width: 2),
                ),
                child: const Icon(Icons.camera_alt_outlined,
                    size: 12, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Name
          Text(
            user.name,
            style: GoogleFonts.cormorantGaramond(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: AppColors.inkLight),
          ),
          const SizedBox(height: 4),
          Text(
            user.email,
            style: GoogleFonts.jost(
                fontSize: 13, color: AppColors.mutedLight),
          ),
          if (user.phone.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              user.phone,
              style: GoogleFonts.jost(
                  fontSize: 12, color: AppColors.hintLight),
            ),
          ],
          const SizedBox(height: 14),

          // Stats row
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _MiniStat(
                  label: 'Orders',
                  value: '${user.totalOrdersCount}',
                  color: AppColors.caramel),
              Container(
                  width: 0.5, height: 24, color: AppColors.borderLight,
                  margin: const EdgeInsets.symmetric(horizontal: 16)),
              _MiniStat(
                  label: 'Spent',
                  value: '₹${user.totalAmountSpent.toInt()}',
                  color: AppColors.rose),
              Container(
                  width: 0.5, height: 24, color: AppColors.borderLight,
                  margin: const EdgeInsets.symmetric(horizontal: 16)),
              _MiniStat(
                  label: 'Points',
                  value: '${user.loyaltyPoints}',
                  color: AppColors.pistachio),
            ],
          ),
        ],
      ),
    );
  }

  // ── Edit Form ──────────────────────────────────────────────────────────────
  Widget _buildEditForm(AuthProvider auth) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderLight, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Edit Profile',
              style: GoogleFonts.cormorantGaramond(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkLight)),
          const SizedBox(height: 16),
          _EditField(
              ctrl: _nameCtrl,
              hint: 'Full Name',
              icon: Icons.person_outline),
          const SizedBox(height: 12),
          _EditField(
              ctrl: _phoneCtrl,
              hint: 'Phone Number',
              icon: Icons.phone_outlined,
              keyboardType: TextInputType.phone),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    setState(() => _isEditingProfile = false);
                    final user = auth.user;
                    if (user != null) {
                      _nameCtrl.text = user.name;
                      _phoneCtrl.text = user.phone;
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(
                        color: AppColors.borderLight, width: 0.8),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  child: Text('Cancel',
                      style: GoogleFonts.jost(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.inkLight)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _saveProfile,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.caramel,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  child: _isSaving
                      ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                      : Text('Save',
                      style: GoogleFonts.jost(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.white)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Loyalty Card ───────────────────────────────────────────────────────────
  Widget _buildLoyaltyCard(UserModel user) {
    if (user.loyaltyPoints <= 0) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.inkLight,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.caramel.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.stars_rounded,
                size: 22, color: AppColors.caramel),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Loyalty Points',
                    style: GoogleFonts.jost(
                        fontSize: 11,
                        color: Colors.white.withValues(alpha: 0.6))),
                Text(
                  '${user.loyaltyPoints} pts',
                  style: GoogleFonts.cormorantGaramond(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.caramel,
                      height: 1.1),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '≈ ₹${(user.loyaltyPoints * 0.5).toInt()} value',
                style: GoogleFonts.jost(
                    fontSize: 12,
                    color: Colors.white.withValues(alpha: 0.7),
                    fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 2),
              Text(
                'Redeem at checkout',
                style: GoogleFonts.jost(
                    fontSize: 10,
                    color: Colors.white.withValues(alpha: 0.4)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Section ────────────────────────────────────────────────────────────────
  Widget _buildSection(String title, List<Widget> tiles) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 10),
            child: Text(
              title.toUpperCase(),
              style: GoogleFonts.jost(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: AppColors.mutedLight,
                  letterSpacing: 1.2),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: AppColors.surfaceLight,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.borderLight, width: 0.8),
            ),
            child: Column(
              children: tiles.asMap().entries.map((e) {
                final isLast = e.key == tiles.length - 1;
                return Column(
                  children: [
                    e.value,
                    if (!isLast)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Container(
                            height: 0.5, color: AppColors.borderLight),
                      ),
                  ],
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  // ── Nav Tile ───────────────────────────────────────────────────────────────
  Widget _buildNavTile({
    required IconData icon,
    required String label,
    required String subtitle,
    required VoidCallback onTap,
    bool showChevron = true,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.surfaceAltLight,
                borderRadius: BorderRadius.circular(10),
                border:
                Border.all(color: AppColors.borderLight, width: 0.5),
              ),
              child: Icon(icon, size: 17, color: AppColors.caramel),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: GoogleFonts.jost(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.inkLight)),
                  Text(subtitle,
                      style: GoogleFonts.jost(
                          fontSize: 11, color: AppColors.mutedLight)),
                ],
              ),
            ),
            if (showChevron)
              const Icon(Icons.chevron_right_rounded,
                  size: 18, color: AppColors.hintLight),
          ],
        ),
      ),
    );
  }

  // ── Toggle Tile ────────────────────────────────────────────────────────────
  Widget _buildToggleTile({
    required IconData icon,
    required String label,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.surfaceAltLight,
              borderRadius: BorderRadius.circular(10),
              border:
              Border.all(color: AppColors.borderLight, width: 0.5),
            ),
            child: Icon(icon, size: 17, color: AppColors.caramel),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: GoogleFonts.jost(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.inkLight)),
                Text(subtitle,
                    style: GoogleFonts.jost(
                        fontSize: 11, color: AppColors.mutedLight)),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: AppColors.caramel,
            activeTrackColor: AppColors.caramel.withValues(alpha: 0.3),
            inactiveTrackColor: AppColors.borderLight,
            inactiveThumbColor: AppColors.mutedLight,
            trackOutlineColor:
            WidgetStateProperty.all(Colors.transparent),
          ),
        ],
      ),
    );
  }

  // ── Sign Out ───────────────────────────────────────────────────────────────
  Widget _buildSignOutButton() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: _signOut,
          icon: const Icon(Icons.logout_rounded,
              size: 16, color: AppColors.error),
          label: Text('Sign Out',
              style: GoogleFonts.jost(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.error)),
          style: OutlinedButton.styleFrom(
            side: BorderSide(
                color: AppColors.error.withValues(alpha: 0.3), width: 0.8),
            shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            padding: const EdgeInsets.symmetric(vertical: 14),
            backgroundColor: AppColors.errorBg,
          ),
        ),
      ),
    );
  }

  // ── About Sheet ────────────────────────────────────────────────────────────
  void _showAboutSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceLight,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: AppColors.surfaceAltLight,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.caramelLight, width: 2),
              ),
              child: const Icon(Icons.bakery_dining_outlined,
                  size: 28, color: AppColors.caramel),
            ),
            const SizedBox(height: 14),
            Text("Baker's Nest",
                style: GoogleFonts.cormorantGaramond(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkLight)),
            const SizedBox(height: 4),
            Text('Version 1.0.0',
                style: GoogleFonts.jost(
                    fontSize: 12, color: AppColors.mutedLight)),
            const SizedBox(height: 16),
            Text(
              'Crafted with love for home bakers and their customers.\nFresh from the oven to your doorstep.',
              style: GoogleFonts.jost(
                  fontSize: 13,
                  color: AppColors.ink2Light,
                  height: 1.6),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            Container(
              padding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.surfaceAltLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.borderLight, width: 0.5),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.favorite_rounded,
                      size: 13, color: AppColors.rose),
                  const SizedBox(width: 6),
                  Text('Made with Flutter & Firebase',
                      style: GoogleFonts.jost(
                          fontSize: 12, color: AppColors.mutedLight)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// REUSABLE WIDGETS
// =============================================================================

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _MiniStat(
      {required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value,
            style: GoogleFonts.cormorantGaramond(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: color,
                height: 1.0)),
        const SizedBox(height: 2),
        Text(label,
            style: GoogleFonts.jost(
                fontSize: 10, color: AppColors.mutedLight)),
      ],
    );
  }
}

class _EditField extends StatelessWidget {
  final TextEditingController ctrl;
  final String hint;
  final IconData icon;
  final TextInputType? keyboardType;

  const _EditField(
      {required this.ctrl,
        required this.hint,
        required this.icon,
        this.keyboardType});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: ctrl,
      keyboardType: keyboardType,
      style: GoogleFonts.jost(fontSize: 13, color: AppColors.inkLight),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle:
        GoogleFonts.jost(fontSize: 13, color: AppColors.hintLight),
        prefixIcon: Icon(icon, size: 16, color: AppColors.mutedLight),
        filled: true,
        fillColor: AppColors.bgLight,
        contentPadding:
        const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
          const BorderSide(color: AppColors.borderLight, width: 0.8),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
          const BorderSide(color: AppColors.borderLight, width: 0.8),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.caramel, width: 1.5),
        ),
      ),
    );
  }
}