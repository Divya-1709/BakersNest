// =============================================================================
// CHECKOUT SCREEN
// Place at: lib/screens/customer/checkout_screen.dart
// =============================================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../models/order_model.dart';
import '../../models/user_model.dart';
import '../../services/order_service.dart';
import 'order_tracking_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animCtrl;
  late Animation<double> _fade;

  // Delivery
  DeliveryType _deliveryType = DeliveryType.homeDelivery;
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));
  String? _selectedTimeSlot;
  final List<String> _timeSlots = [
    '9am – 11am',
    '11am – 1pm',
    '1pm – 3pm',
    '3pm – 5pm',
    '5pm – 7pm',
  ];

  // Address
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _phoneCtrl = TextEditingController();
  final TextEditingController _line1Ctrl = TextEditingController();
  final TextEditingController _line2Ctrl = TextEditingController();
  final TextEditingController _cityCtrl = TextEditingController();
  final TextEditingController _pincodeCtrl = TextEditingController();

  // Payment
  PaymentMethod _paymentMethod = PaymentMethod.cashOnDelivery;

  // Notes
  final TextEditingController _notesCtrl = TextEditingController();

  bool _isPlacingOrder = false;

  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 450));
    _fade = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _animCtrl.forward();

    // Pre-fill name/phone from auth user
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
    _line1Ctrl.dispose();
    _line2Ctrl.dispose();
    _cityCtrl.dispose();
    _pincodeCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: AppColors.caramel,
            onPrimary: Colors.white,
            surface: AppColors.surfaceLight,
            onSurface: AppColors.inkLight,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _placeOrder() async {
    if (_deliveryType == DeliveryType.homeDelivery) {
      if (!_formKey.currentState!.validate()) return;
      if (_selectedTimeSlot == null) {
        _showSnack('Please select a delivery time slot');
        return;
      }
    }

    final auth = context.read<AuthProvider>();
    final cart = context.read<CartProvider>();
    final user = auth.user!;

    setState(() => _isPlacingOrder = true);

    AddressModel? address;
    if (_deliveryType == DeliveryType.homeDelivery) {
      address = AddressModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        label: 'Delivery Address',
        fullName: _nameCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        addressLine1: _line1Ctrl.text.trim(),
        addressLine2: _line2Ctrl.text.trim(),
        city: _cityCtrl.text.trim(),
        state: 'N/A', // Assuming state is handled or not required for simple flow
        pincode: _pincodeCtrl.text.trim(),
        isDefault: false,
      );
    }

    final orderService = OrderService();
    final result = await orderService.placeOrder(
      customerId: user.uid,
      customerName: user.name,
      customerPhone: user.phone,
      customerEmail: user.email,
      items: cart.items,
      subtotal: cart.subtotal,
      deliveryCharge: cart.deliveryCharge,
      discountAmount: cart.discountAmount,
      totalAmount: cart.total,
      paymentMethod: _paymentMethod,
      deliveryType: _deliveryType,
      requestedDeliveryDate: _selectedDate,
      deliveryAddress: address,
      couponCode: cart.appliedCoupon?.code,
      couponId: cart.appliedCoupon?.id,
      deliveryTimeSlot: _selectedTimeSlot,
    );

    setState(() => _isPlacingOrder = false);

    if (!mounted) return;

    if (result.success && result.orderId != null) {
      cart.disposeCart();
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
            builder: (_) =>
                OrderTrackingScreen(orderId: result.orderId!)),
            (route) => route.isFirst,
      );
    } else {
      _showSnack(result.errorMessage ?? 'Failed to place order. Try again.',
          isError: true);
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
        body: FadeTransition(
          opacity: _fade,
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildDeliveryTypeToggle(),
                        _buildDateSection(),
                        if (_deliveryType == DeliveryType.homeDelivery) ...[
                          _buildTimeSlotSection(),
                          _buildAddressSection(),
                        ],
                        _buildPaymentSection(),
                        _buildNotesSection(),
                        _buildOrderSummary(),
                      ],
                    ),
                  ),
                ),
                _buildPlaceOrderBar(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: AppColors.surfaceLight,
      elevation: 0,
      leading: GestureDetector(
        onTap: () => Navigator.pop(context),
        child: const Icon(Icons.arrow_back_ios_new_rounded,
            size: 16, color: AppColors.inkLight),
      ),
      title: Text('Checkout',
          style: GoogleFonts.cormorantGaramond(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.inkLight)),
      centerTitle: true,
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(0.5),
        child: Container(height: 0.5, color: AppColors.borderLight),
      ),
    );
  }

  // ── Delivery Type Toggle ───────────────────────────────────────────────────
  Widget _buildDeliveryTypeToggle() {
    return _Section(
      title: 'Delivery Option',
      child: Row(
        children: [
          _TypeTile(
            label: 'Home Delivery',
            icon: Icons.local_shipping_outlined,
            isSelected: _deliveryType == DeliveryType.homeDelivery,
            onTap: () =>
                setState(() => _deliveryType = DeliveryType.homeDelivery),
          ),
          const SizedBox(width: 12),
          _TypeTile(
            label: 'Self Pickup',
            icon: Icons.storefront_outlined,
            isSelected: _deliveryType == DeliveryType.selfPickup,
            onTap: () =>
                setState(() => _deliveryType = DeliveryType.selfPickup),
          ),
        ],
      ),
    );
  }

  // ── Date Selection ─────────────────────────────────────────────────────────
  Widget _buildDateSection() {
    return _Section(
      title: 'Delivery Date',
      child: GestureDetector(
        onTap: _selectDate,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.borderLight, width: 0.8),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.caramelLight.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.calendar_today_outlined,
                    size: 18, color: AppColors.caramel),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _formatDate(_selectedDate),
                    style: GoogleFonts.cormorantGaramond(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.inkLight),
                  ),
                  Text(
                    _isToday(_selectedDate)
                        ? 'Today'
                        : _isTomorrow(_selectedDate)
                        ? 'Tomorrow'
                        : _dayName(_selectedDate),
                    style: GoogleFonts.jost(
                        fontSize: 11, color: AppColors.mutedLight),
                  ),
                ],
              ),
              const Spacer(),
              const Icon(Icons.edit_calendar_outlined,
                  size: 16, color: AppColors.mutedLight),
            ],
          ),
        ),
      ),
    );
  }

  // ── Time Slots ─────────────────────────────────────────────────────────────
  Widget _buildTimeSlotSection() {
    return _Section(
      title: 'Delivery Time',
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: _timeSlots.map((slot) {
          final isSelected = _selectedTimeSlot == slot;
          return GestureDetector(
            onTap: () => setState(() => _selectedTimeSlot = slot),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.inkLight : AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected ? AppColors.inkLight : AppColors.borderLight,
                  width: isSelected ? 1.5 : 0.8,
                ),
              ),
              child: Text(
                slot,
                style: GoogleFonts.jost(
                  fontSize: 12,
                  fontWeight:
                  isSelected ? FontWeight.w600 : FontWeight.w400,
                  color: isSelected ? Colors.white : AppColors.ink2Light,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ── Address Form ───────────────────────────────────────────────────────────
  Widget _buildAddressSection() {
    return _Section(
      title: 'Delivery Address',
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                  child: _Field(
                      ctrl: _nameCtrl,
                      hint: 'Full Name',
                      icon: Icons.person_outline)),
              const SizedBox(width: 10),
              Expanded(
                  child: _Field(
                      ctrl: _phoneCtrl,
                      hint: 'Phone',
                      icon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone)),
            ],
          ),
          const SizedBox(height: 10),
          _Field(
              ctrl: _line1Ctrl,
              hint: 'Address Line 1',
              icon: Icons.home_outlined,
              validator: (v) =>
              v == null || v.isEmpty ? 'Required' : null),
          const SizedBox(height: 10),
          _Field(
              ctrl: _line2Ctrl,
              hint: 'Address Line 2 (optional)',
              icon: Icons.location_on_outlined,
              required: false),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                  child: _Field(
                      ctrl: _cityCtrl,
                      hint: 'City',
                      icon: Icons.location_city_outlined,
                      validator: (v) =>
                      v == null || v.isEmpty ? 'Required' : null)),
              const SizedBox(width: 10),
              Expanded(
                  child: _Field(
                      ctrl: _pincodeCtrl,
                      hint: 'Pincode',
                      icon: Icons.pin_outlined,
                      keyboardType: TextInputType.number,
                      validator: (v) => v == null || v.length != 6
                          ? 'Invalid'
                          : null)),
            ],
          ),
        ],
      ),
    );
  }

  // ── Payment ────────────────────────────────────────────────────────────────
  Widget _buildPaymentSection() {
    final methods = [
      (PaymentMethod.cashOnDelivery, Icons.money_outlined, 'Cash on Delivery',
      'Pay when you receive'),
      (PaymentMethod.upi, Icons.account_balance_outlined, 'UPI',
      'GPay, PhonePe, etc.'),
      (PaymentMethod.card, Icons.credit_card_outlined, 'Card',
      'Debit / Credit card'),
    ];

    return _Section(
      title: 'Payment Method',
      child: Column(
        children: methods.map((m) {
          final isSelected = _paymentMethod == m.$1;
          return GestureDetector(
            onTap: () => setState(() => _paymentMethod = m.$1),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.caramelLight.withValues(alpha: 0.2)
                      : AppColors.surfaceLight,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color:
                    isSelected ? AppColors.caramel : AppColors.borderLight,
                    width: isSelected ? 1.5 : 0.8,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.caramelLight.withValues(alpha: 0.4)
                            : AppColors.surfaceAltLight,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(m.$2,
                          size: 18,
                          color: isSelected
                              ? AppColors.caramel
                              : AppColors.mutedLight),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(m.$3,
                              style: GoogleFonts.jost(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.inkLight)),
                          Text(m.$4,
                              style: GoogleFonts.jost(
                                  fontSize: 11,
                                  color: AppColors.mutedLight)),
                        ],
                      ),
                    ),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color:
                        isSelected ? AppColors.caramel : Colors.transparent,
                        border: Border.all(
                          color: isSelected
                              ? AppColors.caramel
                              : AppColors.borderLight,
                          width: 1.5,
                        ),
                      ),
                      child: isSelected
                          ? const Icon(Icons.check_rounded,
                          size: 11, color: Colors.white)
                          : null,
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ── Special Notes ──────────────────────────────────────────────────────────
  Widget _buildNotesSection() {
    return _Section(
      title: 'Special Instructions',
      subtitle: 'Optional',
      child: TextField(
        controller: _notesCtrl,
        maxLines: 2,
        style: GoogleFonts.jost(fontSize: 13, color: AppColors.inkLight),
        decoration: InputDecoration(
          hintText: 'Any special requests for the baker...',
          hintStyle:
          GoogleFonts.jost(fontSize: 12, color: AppColors.hintLight),
          filled: true,
          fillColor: AppColors.surfaceLight,
          contentPadding: const EdgeInsets.all(14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide:
            const BorderSide(color: AppColors.borderLight, width: 0.8),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide:
            const BorderSide(color: AppColors.borderLight, width: 0.8),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide:
            const BorderSide(color: AppColors.caramel, width: 1.5),
          ),
        ),
      ),
    );
  }

  // ── Order Summary Mini ─────────────────────────────────────────────────────
  Widget _buildOrderSummary() {
    return Consumer<CartProvider>(
      builder: (_, cart, __) => _Section(
        title: 'Order Summary',
        child: Column(
          children: [
            ...cart.items.map((item) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Text(
                    '${item.quantity}×',
                    style: GoogleFonts.jost(
                        fontSize: 12, color: AppColors.mutedLight),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      item.productName,
                      style: GoogleFonts.jost(
                          fontSize: 13,
                          color: AppColors.inkLight,
                          fontWeight: FontWeight.w500),
                    ),
                  ),
                  Text(
                    '₹${item.lineTotal.toInt()}',
                    style: GoogleFonts.jost(
                        fontSize: 13,
                        color: AppColors.ink2Light,
                        fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            )),
            Container(height: 0.5, color: AppColors.borderLight),
            const SizedBox(height: 10),
            Row(
              children: [
                Text('Delivery',
                    style: GoogleFonts.jost(
                        fontSize: 12, color: AppColors.mutedLight)),
                const Spacer(),
                Text(
                  cart.deliveryCharge == 0
                      ? 'Free'
                      : '₹${cart.deliveryCharge.toInt()}',
                  style: GoogleFonts.jost(
                      fontSize: 12,
                      color: cart.deliveryCharge == 0
                          ? AppColors.pistachio
                          : AppColors.ink2Light),
                ),
              ],
            ),
            if (cart.discountAmount > 0) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  Text('Discount',
                      style: GoogleFonts.jost(
                          fontSize: 12, color: AppColors.mutedLight)),
                  const Spacer(),
                  Text('−₹${cart.discountAmount.toInt()}',
                      style: GoogleFonts.jost(
                          fontSize: 12, color: AppColors.pistachio)),
                ],
              ),
            ],
            const SizedBox(height: 10),
            Container(height: 0.5, color: AppColors.borderLight),
            const SizedBox(height: 10),
            Row(
              children: [
                Text('Total Payable',
                    style: GoogleFonts.jost(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.inkLight)),
                const Spacer(),
                Text('₹${cart.total.toInt()}',
                    style: GoogleFonts.cormorantGaramond(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.caramel)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ── Place Order Bar ────────────────────────────────────────────────────────
  Widget _buildPlaceOrderBar() {
    return Consumer<CartProvider>(
      builder: (_, cart, __) => Container(
        padding: EdgeInsets.fromLTRB(
            22, 14, 22, MediaQuery.of(context).padding.bottom + 14),
        decoration: const BoxDecoration(
          color: AppColors.surfaceLight,
          border: Border(
              top: BorderSide(color: AppColors.borderLight, width: 0.5)),
        ),
        child: SizedBox(
          width: double.infinity,
          height: 54,
          child: ElevatedButton(
            onPressed: _isPlacingOrder ? null : _placeOrder,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.caramel,
              disabledBackgroundColor: AppColors.borderLight,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              elevation: 0,
            ),
            child: _isPlacingOrder
                ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white))
                : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('Place Order · ₹${cart.total.toInt()}',
                    style: GoogleFonts.jost(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Colors.white)),
                const SizedBox(width: 8),
                const Icon(Icons.shopping_bag_outlined,
                    size: 16, color: Colors.white),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Date Helpers ───────────────────────────────────────────────────────────
  String _formatDate(DateTime d) =>
      '${d.day} ${_months[d.month - 1]} ${d.year}';

  String _dayName(DateTime d) =>
      ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][d.weekday - 1];

  bool _isToday(DateTime d) {
    final now = DateTime.now();
    return d.day == now.day && d.month == now.month && d.year == now.year;
  }

  bool _isTomorrow(DateTime d) {
    final t = DateTime.now().add(const Duration(days: 1));
    return d.day == t.day && d.month == t.month && d.year == t.year;
  }

  static const _months = [
    'Jan','Feb','Mar','Apr','May','Jun',
    'Jul','Aug','Sep','Oct','Nov','Dec'
  ];
}

// =============================================================================
// SHARED WIDGETS
// =============================================================================

class _Section extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget child;

  const _Section({required this.title, required this.child, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(title,
                  style: GoogleFonts.cormorantGaramond(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.inkLight)),
              if (subtitle != null) ...[
                const SizedBox(width: 8),
                Text(subtitle!,
                    style: GoogleFonts.jost(
                        fontSize: 11, color: AppColors.mutedLight)),
              ],
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _TypeTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _TypeTile({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.inkLight : AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? AppColors.inkLight : AppColors.borderLight,
              width: isSelected ? 1.5 : 0.8,
            ),
          ),
          child: Column(
            children: [
              Icon(icon,
                  size: 22,
                  color: isSelected ? Colors.white : AppColors.mutedLight),
              const SizedBox(height: 6),
              Text(label,
                  style: GoogleFonts.jost(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? Colors.white : AppColors.ink2Light)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final TextEditingController ctrl;
  final String hint;
  final IconData icon;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final bool required;

  const _Field({
    required this.ctrl,
    required this.hint,
    required this.icon,
    this.keyboardType,
    this.validator,
    this.required = true,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: ctrl,
      keyboardType: keyboardType,
      style:
      GoogleFonts.jost(fontSize: 13, color: AppColors.inkLight),
      validator: validator ??
          (required
              ? (v) => v == null || v.isEmpty ? 'Required' : null
              : null),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle:
        GoogleFonts.jost(fontSize: 12, color: AppColors.hintLight),
        prefixIcon: Icon(icon, size: 16, color: AppColors.mutedLight),
        filled: true,
        fillColor: AppColors.surfaceLight,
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
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
          const BorderSide(color: AppColors.error, width: 0.8),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.error, width: 1.5),
        ),
      ),
    );
  }
}