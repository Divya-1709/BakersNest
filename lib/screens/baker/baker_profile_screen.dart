// =============================================================================
// Baker Profile Screen
// lib/screens/baker/baker_profile_screen.dart
// =============================================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../services/cloudinary_service.dart';
import '../auth/login_screen.dart';

class BakerProfileScreen extends StatefulWidget {
  const BakerProfileScreen({super.key});

  @override
  State<BakerProfileScreen> createState() => _BakerProfileScreenState();
}

class _BakerProfileScreenState extends State<BakerProfileScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _fadeCtrl;
  late Animation<double> _fadeAnim;

  // Edit mode
  bool _isEditing = false;
  bool _isSaving = false;
  bool _isUploadingPhoto = false;

  // Controllers
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  // Notification prefs (local mirrors of user model)
  bool _notificationsEnabled = true;
  bool _emailUpdates = true;
  bool _smsUpdates = true;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500));
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _fadeCtrl.forward();

    WidgetsBinding.instance.addPostFrameCallback((_) => _loadUser());
  }

  void _loadUser() {
    final user = context.read<AuthProvider>().user;
    if (user != null) {
      _nameCtrl.text = user.name;
      _phoneCtrl.text = user.phone;
      _notificationsEnabled = user.notificationsEnabled;
      _emailUpdates = user.emailUpdatesEnabled;
      _smsUpdates = user.smsUpdatesEnabled;
    }
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  // ── Helpers ────────────────────────────────────────────────────────────────
  bool get _isDark => Theme.of(context).brightness == Brightness.dark;

  Color get _bg => _isDark ? AppColors.bgDark : AppColors.bgLight;
  Color get _surface => _isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
  Color get _border => _isDark ? AppColors.borderDark : AppColors.borderLight;
  Color get _ink => _isDark ? AppColors.inkDark : AppColors.inkLight;
  Color get _muted => _isDark ? AppColors.mutedDark : AppColors.mutedLight;

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg,
          style: GoogleFonts.jost(color: Colors.white, fontSize: 13)),
      backgroundColor: isError ? AppColors.error : AppColors.pistachio,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      margin: const EdgeInsets.all(16),
    ));
  }

  // ── Photo picker ──────────────────────────────────────────────────────────
  Future<void> _pickAndUploadPhoto() async {
    final authProvider = context.read<AuthProvider>();
    
    if (!mounted) return;

    setState(() => _isUploadingPhoto = true);
    
    try {
      final user = authProvider.user;
      if (user == null) return;
      
      // Use CloudinaryService instead of StorageService
      final url = await CloudinaryService.pickAndUpload();
      
      if (mounted) {
        if (url != null) {
          await authProvider.updateProfile(profileImageUrl: url);
          _showSnack('Photo updated via Cloudinary');
        } else {
          _showSnack('Photo upload failed', isError: true);
        }
      }
    } catch (_) {
      if (mounted) _showSnack('Photo upload failed', isError: true);
    } finally {
      if (mounted) setState(() => _isUploadingPhoto = false);
    }
  }

  // ── Save profile ──────────────────────────────────────────────────────────
  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final authProvider = context.read<AuthProvider>();
    final success = await authProvider.updateProfile(
      name: _nameCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
    );

    if (mounted) {
      setState(() {
        _isSaving = false;
        if (success) _isEditing = false;
      });
      _showSnack(success ? 'Profile updated' : 'Update failed',
          isError: !success);
    }
  }

  // ── Logout ────────────────────────────────────────────────────────────────
  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Sign out?',
            style: GoogleFonts.cormorantGaramond(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: _ink)),
        content: Text(
            'You will be signed out of Baker\'s Nest.',
            style: GoogleFonts.jost(fontSize: 13, color: _muted)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel',
                style: GoogleFonts.jost(color: _muted, fontSize: 13)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Sign out',
                style: GoogleFonts.jost(
                    color: AppColors.error,
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );

    if (confirm != true) return;
    if (!mounted) return;
    
    final authProvider = context.read<AuthProvider>();
    await authProvider.signOut();
    
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
          (_) => false,
    );
  }

  // ── Danger zone — change PIN (placeholder) ────────────────────────────────
  void _showChangePinSheet() {
    final p1 = TextEditingController();
    final p2 = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 24,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                  color: _border,
                  borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 20),
          Text('Change Baker PIN',
              style: GoogleFonts.cormorantGaramond(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: _ink)),
          const SizedBox(height: 6),
          Text('Enter a new 4-digit PIN',
              style: GoogleFonts.jost(fontSize: 12, color: _muted)),
          const SizedBox(height: 24),
          _pinField(p1, 'New PIN'),
          const SizedBox(height: 12),
          _pinField(p2, 'Confirm PIN'),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.caramel,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12))),
              onPressed: () {
                if (p1.text == p2.text && p1.text.length == 4) {
                  Navigator.pop(ctx);
                  _showSnack('PIN updated successfully');
                } else {
                  _showSnack('PINs do not match or invalid length',
                      isError: true);
                }
              },
              child: Text('Update PIN',
                  style: GoogleFonts.jost(
                      fontSize: 14, fontWeight: FontWeight.w600)),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _pinField(TextEditingController ctrl, String label) {
    return TextField(
      controller: ctrl,
      keyboardType: TextInputType.number,
      obscureText: true,
      maxLength: 4,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      style: GoogleFonts.jost(fontSize: 14, color: _ink),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.jost(fontSize: 13, color: _muted),
        counterText: '',
        filled: true,
        fillColor: _isDark ? AppColors.surfaceAltDark : AppColors.surfaceAltLight,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: _border)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: _border)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide:
            const BorderSide(color: AppColors.caramel, width: 1.5)),
      ),
    );
  }

  // ==========================================================================
  // BUILD
  // ==========================================================================
  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final user = authProvider.user;
    final themeProvider = context.read<ThemeProvider>();

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        systemOverlayStyle: _isDark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: _ink),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text("Baker's Nest",
            style: GoogleFonts.cormorantGaramond(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: _ink)),
        centerTitle: true,
        actions: [
          // Theme toggle
          IconButton(
            icon: Icon(
                themeProvider.isDark
                    ? Icons.wb_sunny_outlined
                    : Icons.nightlight_round_outlined,
                size: 20,
                color: _muted),
            onPressed: () => themeProvider.toggleTheme(),
          ),
          // Edit / Done toggle
          if (user != null)
            TextButton(
              onPressed: () {
                if (_isEditing) {
                  _saveProfile();
                } else {
                  setState(() => _isEditing = true);
                }
              },
              child: _isSaving
                  ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: AppColors.caramel))
                  : Text(
                _isEditing ? 'Save' : 'Edit',
                style: GoogleFonts.jost(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.caramel),
              ),
            ),
        ],
      ),
      body: user == null
          ? const Center(child: CircularProgressIndicator())
          : FadeTransition(
        opacity: _fadeAnim,
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            children: [
              const SizedBox(height: 8),
              _buildAvatarSection(user),
              const SizedBox(height: 28),
              _buildStatsRow(user),
              const SizedBox(height: 28),
              _buildSectionLabel('Personal Info'),
              const SizedBox(height: 12),
              _buildInfoCard(user),
              const SizedBox(height: 24),
              _buildSectionLabel('Notifications'),
              const SizedBox(height: 12),
              _buildNotificationsCard(user),
              const SizedBox(height: 24),
              _buildSectionLabel('Account'),
              const SizedBox(height: 12),
              _buildAccountCard(),
              const SizedBox(height: 24),
              _buildSectionLabel('Danger Zone'),
              const SizedBox(height: 12),
              _buildDangerCard(),
              const SizedBox(height: 40),
              _buildVersion(),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  // ── Avatar ─────────────────────────────────────────────────────────────────
  Widget _buildAvatarSection(UserModel user) {
    return Center(
      child: Stack(
        children: [
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                  color: AppColors.caramelLight.withValues(alpha: 0.6), width: 2),
            ),
            child: ClipOval(
              child: _isUploadingPhoto
                  ? Container(
                  color: _isDark
                      ? AppColors.surfaceAltDark
                      : AppColors.surfaceAltLight,
                  child: const Center(
                      child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.caramel)))
                  : user.profileImageUrl != null
                  ? Image.network(user.profileImageUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => _avatarFallback(user))
                  : _avatarFallback(user),
            ),
          ),
          Positioned(
            bottom: 0,
            right: 0,
            child: GestureDetector(
              onTap: _pickAndUploadPhoto,
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: AppColors.caramel,
                  shape: BoxShape.circle,
                  border: Border.all(color: _bg, width: 2),
                ),
                child: const Icon(Icons.camera_alt_rounded,
                    size: 14, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _avatarFallback(UserModel user) {
    return Container(
      color:
      _isDark ? AppColors.surfaceAltDark : AppColors.surfaceAltLight,
      child: Center(
        child: Text(
          user.name.isNotEmpty ? user.name[0].toUpperCase() : 'B',
          style: GoogleFonts.cormorantGaramond(
              fontSize: 36,
              fontWeight: FontWeight.w600,
              color: AppColors.caramel),
        ),
      ),
    );
  }

  // ── Stats row ──────────────────────────────────────────────────────────────
  Widget _buildStatsRow(UserModel user) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Row(
        children: [
          _statItem('Total Orders', user.totalOrdersCount.toString()),
          _divider(),
          _statItem('Points', user.loyaltyPoints.toString()),
          _divider(),
          _statItem('Spent',
              '₹${user.totalAmountSpent.toStringAsFixed(0)}'),
        ],
      ),
    );
  }

  Widget _statItem(String label, String value) {
    return Expanded(
      child: Column(children: [
        Text(value,
            style: GoogleFonts.cormorantGaramond(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppColors.caramel)),
        const SizedBox(height: 2),
        Text(label,
            style: GoogleFonts.jost(fontSize: 11, color: _muted)),
      ]),
    );
  }

  Widget _divider() => Container(
      height: 32,
      width: 1,
      color: _border);

  // ── Section label ──────────────────────────────────────────────────────────
  Widget _buildSectionLabel(String label) {
    return Text(label,
        style: GoogleFonts.jost(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: _muted,
            letterSpacing: 0.6));
  }

  // ── Personal Info Card ─────────────────────────────────────────────────────
  Widget _buildInfoCard(UserModel user) {
    return Container(
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Column(children: [
        // Name
        _isEditing
            ? _editableField(
          controller: _nameCtrl,
          label: 'Full Name',
          icon: Icons.person_outline_rounded,
          validator: (v) =>
          v == null || v.trim().isEmpty ? 'Name required' : null,
        )
            : _infoTile(
            icon: Icons.person_outline_rounded,
            label: 'Name',
            value: user.name),

        Divider(height: 1, color: _border),

        // Phone
        _isEditing
            ? _editableField(
          controller: _phoneCtrl,
          label: 'Phone',
          icon: Icons.phone_outlined,
          keyboardType: TextInputType.phone,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          validator: (v) =>
          v == null || v.length < 10 ? 'Enter valid phone' : null,
        )
            : _infoTile(
            icon: Icons.phone_outlined,
            label: 'Phone',
            value: user.phone.isNotEmpty ? user.phone : '—'),

        Divider(height: 1, color: _border),

        // Email (read-only always)
        _infoTile(
            icon: Icons.mail_outline_rounded,
            label: 'Email',
            value: user.email),

        Divider(height: 1, color: _border),

        // Role badge
        _infoTile(
            icon: Icons.badge_outlined,
            label: 'Role',
            value: 'Baker',
            valueColor: AppColors.caramel),

        Divider(height: 1, color: _border),

        // Member since
        _infoTile(
            icon: Icons.calendar_today_outlined,
            label: 'Member since',
            value: _formatDate(user.createdAt)),
      ]),
    );
  }

  Widget _infoTile({
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(children: [
        Icon(icon, size: 18, color: _muted),
        const SizedBox(width: 12),
        Text(label,
            style: GoogleFonts.jost(fontSize: 12, color: _muted)),
        const Spacer(),
        Text(value,
            style: GoogleFonts.jost(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: valueColor ?? _ink)),
      ]),
    );
  }

  Widget _editableField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        validator: validator,
        style: GoogleFonts.jost(fontSize: 13, color: _ink),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: GoogleFonts.jost(fontSize: 12, color: _muted),
          prefixIcon: Icon(icon, size: 18, color: _muted),
          filled: true,
          fillColor:
          _isDark ? AppColors.surfaceAltDark : AppColors.surfaceAltLight,
          contentPadding:
          const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: _border)),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: _border)),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide:
              const BorderSide(color: AppColors.caramel, width: 1.5)),
          errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide:
              const BorderSide(color: AppColors.error, width: 1.5)),
        ),
      ),
    );
  }

  // ── Notifications Card ─────────────────────────────────────────────────────
  Widget _buildNotificationsCard(UserModel user) {
    return Container(
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Column(children: [
        _toggleTile(
          icon: Icons.notifications_outlined,
          label: 'Push Notifications',
          subtitle: 'New orders, status updates',
          value: _notificationsEnabled,
          onChanged: (v) => setState(() => _notificationsEnabled = v),
        ),
        Divider(height: 1, color: _border),
        _toggleTile(
          icon: Icons.mail_outline_rounded,
          label: 'Email Updates',
          subtitle: 'Order summaries, reports',
          value: _emailUpdates,
          onChanged: (v) => setState(() => _emailUpdates = v),
        ),
        Divider(height: 1, color: _border),
        _toggleTile(
          icon: Icons.sms_outlined,
          label: 'SMS Alerts',
          subtitle: 'Urgent order notifications',
          value: _smsUpdates,
          onChanged: (v) => setState(() => _smsUpdates = v),
        ),
      ]),
    );
  }

  Widget _toggleTile({
    required IconData icon,
    required String label,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(children: [
        Icon(icon, size: 18, color: _muted),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: GoogleFonts.jost(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: _ink)),
                Text(subtitle,
                    style:
                    GoogleFonts.jost(fontSize: 11, color: _muted)),
              ]),
        ),
        Switch.adaptive(
          value: value,
          onChanged: onChanged,
          activeTrackColor: AppColors.caramel,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      ]),
    );
  }

  // ── Account Card ───────────────────────────────────────────────────────────
  Widget _buildAccountCard() {
    return Container(
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Column(children: [
        _actionTile(
          icon: Icons.lock_outline_rounded,
          label: 'Change Baker PIN',
          onTap: _showChangePinSheet,
        ),
        Divider(height: 1, color: _border),
        _actionTile(
          icon: Icons.privacy_tip_outlined,
          label: 'Privacy Policy',
          onTap: () => _showSnack('Opening privacy policy...'),
        ),
        Divider(height: 1, color: _border),
        _actionTile(
          icon: Icons.description_outlined,
          label: 'Terms of Service',
          onTap: () => _showSnack('Opening terms...'),
        ),
        Divider(height: 1, color: _border),
        _actionTile(
          icon: Icons.help_outline_rounded,
          label: 'Help & Support',
          onTap: () => _showSnack('Opening help...'),
        ),
        Divider(height: 1, color: _border),
        _actionTile(
          icon: Icons.logout_rounded,
          label: 'Sign Out',
          iconColor: AppColors.error,
          labelColor: AppColors.error,
          onTap: _logout,
          showChevron: false,
        ),
      ]),
    );
  }

  Widget _actionTile({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Color? iconColor,
    Color? labelColor,
    bool showChevron = true,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(children: [
          Icon(icon, size: 18, color: iconColor ?? _muted),
          const SizedBox(width: 12),
          Expanded(
            child: Text(label,
                style: GoogleFonts.jost(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: labelColor ?? _ink)),
          ),
          if (showChevron)
            Icon(Icons.chevron_right_rounded, size: 18, color: _muted),
        ]),
      ),
    );
  }

  // ── Danger Zone Card ───────────────────────────────────────────────────────
  Widget _buildDangerCard() {
    return Container(
      decoration: BoxDecoration(
        color: _isDark ? AppColors.errorBgDark : AppColors.errorBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: AppColors.error.withValues(alpha: 0.2)),
      ),
      child: _actionTile(
        icon: Icons.delete_forever_outlined,
        label: 'Delete Account',
        iconColor: AppColors.error,
        labelColor: AppColors.error,
        showChevron: false,
        onTap: () => _showDeleteAccountDialog(),
      ),
    );
  }

  void _showDeleteAccountDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _surface,
        shape:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Delete Account?',
            style: GoogleFonts.cormorantGaramond(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: AppColors.error)),
        content: Text(
            'This action is permanent. All your data, products, and orders will be deleted.',
            style: GoogleFonts.jost(fontSize: 13, color: _muted)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel',
                style: GoogleFonts.jost(color: _muted, fontSize: 13)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _showSnack('Contact support to delete your account',
                  isError: true);
            },
            child: Text('Delete',
                style: GoogleFonts.jost(
                    color: AppColors.error,
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  // ── Version footer ─────────────────────────────────────────────────────────
  Widget _buildVersion() {
    return Center(
      child: Column(children: [
        Text("Baker's Nest",
            style: GoogleFonts.cormorantGaramond(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: _muted.withValues(alpha: 0.6))),
        const SizedBox(height: 2),
        Text('Version 1.0.0',
            style: GoogleFonts.jost(fontSize: 11, color: _muted.withValues(alpha: 0.5))),
      ]),
    );
  }

  // ── Date formatter ─────────────────────────────────────────────────────────
  String _formatDate(DateTime dt) {
    const months = [
      'Jan','Feb','Mar','Apr','May','Jun',
      'Jul','Aug','Sep','Oct','Nov','Dec'
    ];
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
  }
}
