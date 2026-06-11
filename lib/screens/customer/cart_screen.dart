// =============================================================================
// CART SCREEN
// Place at: lib/screens/customer/cart_screen.dart
// =============================================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../models/cart_item_model.dart';
import 'checkout_screen.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animCtrl;
  late Animation<double> _fade;
  final TextEditingController _couponCtrl = TextEditingController();
  bool _showCouponField = false;
  bool _isApplyingCoupon = false;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 450));
    _fade = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _animCtrl.forward();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _couponCtrl.dispose();
    super.dispose();
  }

  Future<void> _applyPromoCode(CartProvider cart, String userId) async {
    final code = _couponCtrl.text.trim();
    if (code.isEmpty) return;
    setState(() => _isApplyingCoupon = true);
    final error = await cart.applyPromoCode(userId: userId, code: code);
    setState(() => _isApplyingCoupon = false);
    if (error != null) {
      _showSnack(error, isError: true);
    } else {
      _showSnack('Promo code applied!');
      setState(() => _showCouponField = false);
      _couponCtrl.clear();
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

  void _confirmDelete(BuildContext context, CartProvider cart, String userId,
      CartItemModel item) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceLight,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: AppColors.borderLight,
                  borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(height: 20),
            Text('Remove Item?',
                style: GoogleFonts.cormorantGaramond(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkLight)),
            const SizedBox(height: 8),
            Text(item.productName,
                style: GoogleFonts.jost(
                    fontSize: 14, color: AppColors.mutedLight),
                textAlign: TextAlign.center),
            const SizedBox(height: 24),
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(
                        color: AppColors.borderLight, width: 0.8),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: Text('Keep',
                      style: GoogleFonts.jost(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.inkLight)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    cart.removeItem(
                        userId: userId, cartItemId: item.cartItemId);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.error,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: Text('Remove',
                      style: GoogleFonts.jost(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.white)),
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthProvider>();
    final userId = auth.user?.uid ?? '';

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.bgLight,
        appBar: _buildAppBar(),
        body: Consumer<CartProvider>(
          builder: (context, cart, _) {
            if (cart.isEmpty) return _buildEmptyCart();

            return FadeTransition(
              opacity: _fade,
              child: Column(
                children: [
                  Expanded(
                    child: CustomScrollView(
                      physics: const BouncingScrollPhysics(),
                      slivers: [
                        // Item count header
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(22, 16, 22, 0),
                            child: Row(
                              children: [
                                Text(
                                  '${cart.itemCount} ${cart.itemCount == 1 ? 'item' : 'items'}',
                                  style: GoogleFonts.cormorantGaramond(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.inkLight),
                                ),
                                const Spacer(),
                                TextButton(
                                  onPressed: () => showDialog(
                                    context: context,
                                    builder: (_) => AlertDialog(
                                      backgroundColor: AppColors.surfaceLight,
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                          BorderRadius.circular(20)),
                                      title: Text('Clear Cart?',
                                          style: GoogleFonts.cormorantGaramond(
                                              fontSize: 20,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.inkLight)),
                                      content: Text(
                                          'All items will be removed.',
                                          style: GoogleFonts.jost(
                                              fontSize: 13,
                                              color: AppColors.mutedLight)),
                                      actions: [
                                        TextButton(
                                            onPressed: () =>
                                                Navigator.pop(context),
                                            child: Text('Cancel',
                                                style: GoogleFonts.jost(
                                                    color:
                                                    AppColors.mutedLight))),
                                        TextButton(
                                            onPressed: () {
                                              Navigator.pop(context);
                                              cart.clearCart(userId);
                                            },
                                            child: Text('Clear',
                                                style: GoogleFonts.jost(
                                                    color: AppColors.error,
                                                    fontWeight:
                                                    FontWeight.w600))),
                                      ],
                                    ),
                                  ),
                                  child: Text('Clear all',
                                      style: GoogleFonts.jost(
                                          fontSize: 12,
                                          color: AppColors.mutedLight)),
                                ),
                              ],
                            ),
                          ),
                        ),

                        // Cart items
                        SliverList(
                          delegate: SliverChildBuilderDelegate(
                                (context, index) => _buildCartItem(
                                context, cart, userId, cart.items[index]),
                            childCount: cart.items.length,
                          ),
                        ),

                        // Promo code section
                        SliverToBoxAdapter(
                          child: _buildPromoSection(cart, userId),
                        ),

                        // Price breakdown
                        SliverToBoxAdapter(
                          child: _buildPriceBreakdown(cart),
                        ),

                        const SliverToBoxAdapter(
                            child: SizedBox(height: 16)),
                      ],
                    ),
                  ),

                  // Checkout bar
                  _buildCheckoutBar(context, cart, auth),
                ],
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
      scrolledUnderElevation: 0,
      automaticallyImplyLeading: false,
      title: Text('Your Cart',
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

  // ── Empty Cart ─────────────────────────────────────────────────────────────
  Widget _buildEmptyCart() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppColors.surfaceAltLight,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.borderLight, width: 1),
            ),
            child: const Icon(Icons.shopping_bag_outlined,
                size: 36, color: AppColors.caramel),
          ),
          const SizedBox(height: 20),
          Text('Your cart is empty',
              style: GoogleFonts.cormorantGaramond(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkLight)),
          const SizedBox(height: 8),
          Text('Add something delicious to get started',
              style: GoogleFonts.jost(
                  fontSize: 13, color: AppColors.mutedLight)),
          const SizedBox(height: 28),
        ],
      ),
    );
  }

  // ── Cart Item ──────────────────────────────────────────────────────────────
  Widget _buildCartItem(BuildContext context, CartProvider cart,
      String userId, CartItemModel item) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.borderLight, width: 0.8),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product image
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: item.productThumbnailUrl.isNotEmpty
                  ? CachedNetworkImage(
                imageUrl: item.productThumbnailUrl,
                width: 76,
                height: 76,
                fit: BoxFit.cover,
                errorWidget: (context, url, error) => _imgFallback(item),
              )
                  : _imgFallback(item),
            ),
            const SizedBox(width: 12),

            // Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Name + delete
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          item.productName,
                          style: GoogleFonts.cormorantGaramond(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.inkLight,
                              height: 1.2),
                        ),
                      ),
                      GestureDetector(
                        onTap: () =>
                            _confirmDelete(context, cart, userId, item),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          child: const Icon(Icons.close_rounded,
                              size: 16, color: AppColors.mutedLight),
                        ),
                      ),
                    ],
                  ),

                  // Variant / flavour
                  if (item.variantLabel != null ||
                      item.chosenFlavour != null) ...[
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      children: [
                        if (item.variantLabel != null)
                          _InfoChip(item.variantLabel!),
                        if (item.chosenFlavour != null)
                          _InfoChip(item.chosenFlavour!),
                      ],
                    ),
                  ],

                  // Custom message
                  if (item.customMessage != null &&
                      item.customMessage!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.edit_outlined,
                            size: 11, color: AppColors.mutedLight),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            '"${item.customMessage}"',
                            style: GoogleFonts.jost(
                                fontSize: 11,
                                color: AppColors.mutedLight,
                                fontStyle: FontStyle.italic),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],

                  // Addons
                  if (item.selectedAddons.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      '+ ${item.selectedAddons.map((a) => a.addonName).join(', ')}',
                      style: GoogleFonts.jost(
                          fontSize: 11, color: AppColors.caramel),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],

                  const SizedBox(height: 10),

                  // Price + qty
                  Row(
                    children: [
                      Text(
                        '₹${item.lineTotal.toInt()}',
                        style: GoogleFonts.cormorantGaramond(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppColors.caramel),
                      ),
                      const Spacer(),
                      // Qty stepper
                      _QtyControl(
                        quantity: item.quantity,
                        onDecrement: () {
                          if (item.quantity > 1) {
                            cart.updateQuantity(
                                userId: userId,
                                cartItemId: item.cartItemId,
                                quantity: item.quantity - 1);
                          } else {
                            _confirmDelete(context, cart, userId, item);
                          }
                        },
                        onIncrement: () => cart.updateQuantity(
                            userId: userId,
                            cartItemId: item.cartItemId,
                            quantity: item.quantity + 1),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _imgFallback(CartItemModel item) {
    return Container(
      width: 76,
      height: 76,
      color: AppColors.surfaceAltLight,
      child: Center(
        child: Text(
          item.productName.isNotEmpty ? item.productName[0] : 'B',
          style: GoogleFonts.cormorantGaramond(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: AppColors.caramelLight),
        ),
      ),
    );
  }

  // ── Promo Code ─────────────────────────────────────────────────────────────
  Widget _buildPromoSection(CartProvider cart, String userId) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.borderLight, width: 0.8),
        ),
        child: cart.appliedCoupon != null
            ? Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                  color: AppColors.pistachioLight,
                  borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.local_offer_outlined,
                  size: 16, color: AppColors.pistachioDark),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    cart.appliedCoupon!.code,
                    style: GoogleFonts.jost(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.pistachioDark),
                  ),
                  Text(
                    'You save ₹${cart.discountAmount.toInt()}',
                    style: GoogleFonts.jost(
                        fontSize: 11, color: AppColors.mutedLight),
                  ),
                ],
              ),
            ),
            GestureDetector(
              onTap: () => cart.removePromoCode(),
              child: Text('Remove',
                  style: GoogleFonts.jost(
                      fontSize: 12,
                      color: AppColors.error,
                      fontWeight: FontWeight.w500)),
            ),
          ],
        )
            : Column(
          children: [
            GestureDetector(
              onTap: () =>
                  setState(() => _showCouponField = !_showCouponField),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                        color: AppColors.surfaceAltLight,
                        borderRadius: BorderRadius.circular(10)),
                    child: const Icon(Icons.local_offer_outlined,
                        size: 16, color: AppColors.caramel),
                  ),
                  const SizedBox(width: 12),
                  Text('Apply Promo Code',
                      style: GoogleFonts.jost(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.inkLight)),
                  const Spacer(),
                  Icon(
                    _showCouponField
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    size: 18,
                    color: AppColors.mutedLight,
                  ),
                ],
              ),
            ),
            if (_showCouponField) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _couponCtrl,
                      textCapitalization: TextCapitalization.characters,
                      style: GoogleFonts.jost(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.inkLight,
                          letterSpacing: 1),
                      decoration: InputDecoration(
                        hintText: 'ENTER CODE',
                        hintStyle: GoogleFonts.jost(
                            fontSize: 13,
                            color: AppColors.hintLight,
                            letterSpacing: 0.5),
                        filled: true,
                        fillColor: AppColors.bgLight,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                              color: AppColors.borderLight, width: 0.8),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                              color: AppColors.borderLight, width: 0.8),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                              color: AppColors.caramel, width: 1.5),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    height: 46,
                    child: ElevatedButton(
                      onPressed: _isApplyingCoupon
                          ? null
                          : () => _applyPromoCode(cart, userId),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.caramel,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16),
                      ),
                      child: _isApplyingCoupon
                          ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white))
                          : Text('Apply',
                          style: GoogleFonts.jost(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.white)),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ── Price Breakdown ────────────────────────────────────────────────────────
  Widget _buildPriceBreakdown(CartProvider cart) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.borderLight, width: 0.8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Price Details',
                style: GoogleFonts.cormorantGaramond(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkLight)),
            const SizedBox(height: 14),
            _PriceLine(
                label: 'Subtotal (${cart.itemCount} items)',
                value: '₹${cart.subtotal.toInt()}'),
            const SizedBox(height: 8),
            _PriceLine(
              label: 'Delivery',
              value: cart.deliveryCharge == 0
                  ? 'Free'
                  : '₹${cart.deliveryCharge.toInt()}',
              valueColor: cart.deliveryCharge == 0
                  ? AppColors.pistachio
                  : AppColors.ink2Light,
            ),
            if (cart.discountAmount > 0) ...[
              const SizedBox(height: 8),
              _PriceLine(
                  label: 'Promo Discount',
                  value: '− ₹${cart.discountAmount.toInt()}',
                  valueColor: AppColors.pistachio),
            ],
            if (cart.subtotal < 500 && cart.deliveryCharge > 0) ...[
              const SizedBox(height: 10),
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.warningBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline_rounded,
                        size: 13, color: AppColors.warning),
                    const SizedBox(width: 6),
                    Text(
                      'Add ₹${(500 - cart.subtotal).toInt()} more for free delivery',
                      style: GoogleFonts.jost(
                          fontSize: 11, color: AppColors.warning),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 14),
            Container(height: 0.5, color: AppColors.borderLight),
            const SizedBox(height: 14),
            Row(
              children: [
                Text('Total',
                    style: GoogleFonts.jost(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.inkLight)),
                const Spacer(),
                Text('₹${cart.total.toInt()}',
                    style: GoogleFonts.cormorantGaramond(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AppColors.caramel)),
              ],
            ),
            if (cart.savings > 0) ...[
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  'You save ₹${cart.savings.toInt()} 🎉',
                  style: GoogleFonts.jost(
                      fontSize: 11,
                      color: AppColors.pistachio,
                      fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ── Checkout Bar ───────────────────────────────────────────────────────────
  Widget _buildCheckoutBar(
      BuildContext context, CartProvider cart, AuthProvider auth) {
    return Container(
      padding: EdgeInsets.fromLTRB(
          22, 14, 22, MediaQuery.of(context).padding.bottom + 14),
      decoration: const BoxDecoration(
        color: AppColors.surfaceLight,
        border:
        Border(top: BorderSide(color: AppColors.borderLight, width: 0.5)),
      ),
      child: Row(
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Total',
                  style: GoogleFonts.jost(
                      fontSize: 11, color: AppColors.mutedLight)),
              Text('₹${cart.total.toInt()}',
                  style: GoogleFonts.cormorantGaramond(
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      color: AppColors.caramel,
                      height: 1.0)),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const CheckoutScreen())),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.caramel,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Proceed to Checkout',
                        style: GoogleFonts.jost(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.white)),
                    const SizedBox(width: 6),
                    const Icon(Icons.arrow_forward_ios_rounded,
                        size: 12, color: Colors.white),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// REUSABLE WIDGETS
// =============================================================================

class _InfoChip extends StatelessWidget {
  final String label;
  const _InfoChip(this.label);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.surfaceAltLight,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.borderLight, width: 0.5),
      ),
      child: Text(label,
          style:
          GoogleFonts.jost(fontSize: 10, color: AppColors.mutedLight)),
    );
  }
}

class _QtyControl extends StatelessWidget {
  final int quantity;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  const _QtyControl({
    required this.quantity,
    required this.onDecrement,
    required this.onIncrement,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceAltLight,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.borderLight, width: 0.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Btn(
              icon: quantity <= 1
                  ? Icons.delete_outline_rounded
                  : Icons.remove_rounded,
              color: quantity <= 1 ? AppColors.error : AppColors.caramel,
              onTap: onDecrement),
          SizedBox(
            width: 32,
            child: Center(
              child: Text('$quantity',
                  style: GoogleFonts.jost(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.inkLight)),
            ),
          ),
          _Btn(
              icon: Icons.add_rounded,
              color: AppColors.caramel,
              onTap: onIncrement),
        ],
      ),
    );
  }
}

class _Btn extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _Btn({required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Icon(icon, size: 15, color: color),
      ),
    );
  }
}

class _PriceLine extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _PriceLine({required this.label, required this.value, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(label,
            style: GoogleFonts.jost(
                fontSize: 13, color: AppColors.mutedLight)),
        const Spacer(),
        Text(value,
            style: GoogleFonts.jost(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: valueColor ?? AppColors.ink2Light)),
      ],
    );
  }
}