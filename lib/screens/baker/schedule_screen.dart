// =============================================================================
// BAKER SCHEDULE SCREEN
// Manage availability: operating hours, off days, advance booking, time slots
// Place at: lib/screens/baker/schedule_screen.dart
// =============================================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/theme/app_colors.dart';

class BakerScheduleScreen extends StatefulWidget {
  const BakerScheduleScreen({super.key});

  @override
  State<BakerScheduleScreen> createState() => _BakerScheduleScreenState();
}

class _BakerScheduleScreenState extends State<BakerScheduleScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animCtrl;
  late Animation<double> _fade;

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  bool _isSaving = false;
  bool _isLoading = true;

  // ── Schedule State ─────────────────────────────────────────────────────────
  // Operating days (0=Mon … 6=Sun)
  List<bool> _operatingDays = List.filled(7, true);

  // Operating hours per day (null = closed that day)
  Map<int, _DayHours> _hours = {};

  // Advance booking
  int _advanceBookingDays = 1; // min days customer must book ahead
  int _maxAdvanceBookingDays = 14; // max days ahead customer can book

  // Time slots
  List<_TimeSlot> _timeSlots = [];

  // Special off dates
  List<DateTime> _offDates = [];

  // Delivery settings
  int _prepTimeHours = 4;
  bool _acceptSameDayOrders = false;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _fade = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _loadSchedule();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSchedule() async {
    try {
      final doc =
      await _db.collection('bakerSettings').doc('schedule').get();
      if (doc.exists) {
        final data = doc.data()!;
        final days = List<bool>.from(
            data['operatingDays'] ?? List.filled(7, true));
        final hoursRaw =
        Map<String, dynamic>.from(data['hours'] ?? {});
        final slotsRaw =
        List<Map<String, dynamic>>.from(data['timeSlots'] ?? []);
        final offRaw = List<String>.from(data['offDates'] ?? []);

        setState(() {
          _operatingDays = days;
          _hours = hoursRaw.map((k, v) => MapEntry(
              int.parse(k),
              _DayHours(
                open: v['open'] ?? '09:00',
                close: v['close'] ?? '18:00',
              )));
          _timeSlots = slotsRaw
              .map((s) => _TimeSlot(
            label: s['label'] ?? '',
            time: s['time'] ?? '',
          ))
              .toList();
          _offDates = offRaw.map((s) => DateTime.parse(s)).toList();
          _advanceBookingDays = data['advanceBookingDays'] ?? 1;
          _maxAdvanceBookingDays = data['maxAdvanceBookingDays'] ?? 14;
          _prepTimeHours = data['prepTimeHours'] ?? 4;
          _acceptSameDayOrders = data['acceptSameDayOrders'] ?? false;
          _isLoading = false;
        });
      } else {
        // Default hours: 9am–6pm
        _hours = {
          for (int i = 0; i < 7; i++)
            i: _DayHours(open: '09:00', close: '18:00')
        };
        // Default time slots
        _timeSlots = [
          _TimeSlot(label: 'Morning', time: '09:00 - 12:00'),
          _TimeSlot(label: 'Afternoon', time: '12:00 - 15:00'),
          _TimeSlot(label: 'Evening', time: '15:00 - 18:00'),
        ];
        setState(() => _isLoading = false);
      }
    } catch (_) {
      setState(() => _isLoading = false);
    }
    _animCtrl.forward();
  }

  Future<void> _saveSchedule() async {
    setState(() => _isSaving = true);
    try {
      await _db.collection('bakerSettings').doc('schedule').set({
        'operatingDays': _operatingDays,
        'hours': _hours.map((k, v) =>
            MapEntry(k.toString(), {'open': v.open, 'close': v.close})),
        'timeSlots':
        _timeSlots.map((s) => {'label': s.label, 'time': s.time}).toList(),
        'offDates': _offDates.map((d) => d.toIso8601String()).toList(),
        'advanceBookingDays': _advanceBookingDays,
        'maxAdvanceBookingDays': _maxAdvanceBookingDays,
        'prepTimeHours': _prepTimeHours,
        'acceptSameDayOrders': _acceptSameDayOrders,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (mounted) _showSnack('Schedule saved');
    } catch (_) {
      if (mounted) _showSnack('Failed to save schedule', isError: true);
    }
    setState(() => _isSaving = false);
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg,
          style: GoogleFonts.jost(fontSize: 13, color: Colors.white)),
      backgroundColor: isError ? AppColors.error : AppColors.caramel,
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
        body: FadeTransition(
          opacity: _fade,
          child: _isLoading
              ? const Center(
              child: CircularProgressIndicator(color: AppColors.caramel))
              : CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              _buildAppBar(),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    const SizedBox(height: 16),
                    _buildOperatingDaysSection(),
                    const SizedBox(height: 16),
                    _buildHoursSection(),
                    const SizedBox(height: 16),
                    _buildTimeSlotsSection(),
                    const SizedBox(height: 16),
                    _buildAdvanceBookingSection(),
                    const SizedBox(height: 16),
                    _buildOffDatesSection(),
                    const SizedBox(height: 32),
                    _buildSaveButton(),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── AppBar ─────────────────────────────────────────────────────────────────
  SliverAppBar _buildAppBar() {
    return SliverAppBar(
      backgroundColor: AppColors.bgLight,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      pinned: true,
      leading: GestureDetector(
        onTap: () => Navigator.pop(context),
        child: Container(
          margin: const EdgeInsets.only(left: 20, top: 8, bottom: 8),
          decoration: BoxDecoration(
            color: AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.borderLight, width: 0.8),
          ),
          child: const Icon(Icons.arrow_back_ios_new_rounded,
              size: 15, color: AppColors.inkLight),
        ),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Schedule',
              style: GoogleFonts.cormorantGaramond(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkLight)),
          Text('Set your availability',
              style: GoogleFonts.jost(
                  fontSize: 11, color: AppColors.mutedLight)),
        ],
      ),
      centerTitle: false,
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(0.5),
        child: Container(height: 0.5, color: AppColors.borderLight),
      ),
    );
  }

  // ── Operating Days ─────────────────────────────────────────────────────────
  Widget _buildOperatingDaysSection() {
    const dayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return _ScheduleCard(
      title: 'Operating Days',
      subtitle: 'Days you accept orders',
      child: Row(
        children: List.generate(7, (i) {
          final isOn = _operatingDays[i];
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _operatingDays[i] = !isOn),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: EdgeInsets.only(right: i < 6 ? 6 : 0),
                height: 52,
                decoration: BoxDecoration(
                  color: isOn ? AppColors.caramel : AppColors.surfaceAltLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isOn
                        ? AppColors.caramel
                        : AppColors.borderLight,
                    width: isOn ? 1.5 : 0.8,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      dayLabels[i].substring(0, 1),
                      style: GoogleFonts.jost(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: isOn ? Colors.white : AppColors.mutedLight,
                      ),
                    ),
                    Text(
                      dayLabels[i].substring(1),
                      style: GoogleFonts.jost(
                        fontSize: 9,
                        color: isOn
                            ? Colors.white.withValues(alpha: 0.8)
                            : AppColors.hintLight,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  // ── Operating Hours ────────────────────────────────────────────────────────
  Widget _buildHoursSection() {
    const dayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final activeDays =
    List.generate(7, (i) => i).where((i) => _operatingDays[i]).toList();

    return _ScheduleCard(
      title: 'Operating Hours',
      subtitle: 'Set open & close times per day',
      child: activeDays.isEmpty
          ? Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text('No operating days selected',
              style: GoogleFonts.jost(
                  fontSize: 13, color: AppColors.mutedLight)),
        ),
      )
          : Column(
        children: activeDays.asMap().entries.map((e) {
          final i = e.key;
          final day = e.value;
          final dayHours =
              _hours[day] ?? _DayHours(open: '09:00', close: '18:00');
          final isLast = i == activeDays.length - 1;

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: [
                    SizedBox(
                      width: 38,
                      child: Text(
                        dayLabels[day],
                        style: GoogleFonts.jost(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.inkLight,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _TimePickerTile(
                        label: 'Opens',
                        time: dayHours.open,
                        onTap: () async {
                          final picked =
                          await _pickTime(context, dayHours.open);
                          if (picked != null) {
                            setState(() => _hours[day] = _DayHours(
                                open: picked, close: dayHours.close));
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text('—',
                        style: GoogleFonts.jost(
                            fontSize: 13, color: AppColors.mutedLight)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _TimePickerTile(
                        label: 'Closes',
                        time: dayHours.close,
                        onTap: () async {
                          final picked =
                          await _pickTime(context, dayHours.close);
                          if (picked != null) {
                            setState(() => _hours[day] = _DayHours(
                                open: dayHours.open, close: picked));
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),
              if (!isLast)
                Container(height: 0.5, color: AppColors.borderLight),
            ],
          );
        }).toList(),
      ),
    );
  }

  // ── Time Slots ─────────────────────────────────────────────────────────────
  Widget _buildTimeSlotsSection() {
    return _ScheduleCard(
      title: 'Delivery Time Slots',
      subtitle: 'Customers pick from these slots',
      trailing: GestureDetector(
        onTap: _addTimeSlot,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.surfaceAltLight,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.borderLight, width: 0.8),
          ),
          child: Text('+ Add',
              style: GoogleFonts.jost(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.caramel)),
        ),
      ),
      child: _timeSlots.isEmpty
          ? _EmptySlotState(onAdd: _addTimeSlot)
          : Column(
        children: _timeSlots.asMap().entries.map((e) {
          final i = e.key;
          final slot = e.value;
          final isLast = i == _timeSlots.length - 1;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.caramel,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(slot.label,
                              style: GoogleFonts.jost(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.inkLight)),
                          Text(slot.time,
                              style: GoogleFonts.jost(
                                  fontSize: 11,
                                  color: AppColors.mutedLight)),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: () => _editTimeSlot(i),
                      child: const Icon(Icons.edit_outlined,
                          size: 16, color: AppColors.mutedLight),
                    ),
                    const SizedBox(width: 14),
                    GestureDetector(
                      onTap: () =>
                          setState(() => _timeSlots.removeAt(i)),
                      child: const Icon(Icons.close_rounded,
                          size: 16, color: AppColors.error),
                    ),
                  ],
                ),
              ),
              if (!isLast)
                Container(height: 0.5, color: AppColors.borderLight),
            ],
          );
        }).toList(),
      ),
    );
  }

  // ── Advance Booking ────────────────────────────────────────────────────────
  Widget _buildAdvanceBookingSection() {
    return _ScheduleCard(
      title: 'Booking Settings',
      subtitle: 'Lead times and prep configuration',
      child: Column(
        children: [
          _SettingRow(
            label: 'Min advance booking',
            sublabel: 'days before delivery date',
            child: _StepperWidget(
              value: _advanceBookingDays,
              min: 0,
              max: 7,
              onChanged: (v) => setState(() => _advanceBookingDays = v),
              suffix: 'd',
            ),
          ),
          Container(
              height: 0.5,
              color: AppColors.borderLight,
              margin: const EdgeInsets.symmetric(vertical: 12)),
          _SettingRow(
            label: 'Max advance booking',
            sublabel: 'days ahead customers can book',
            child: _StepperWidget(
              value: _maxAdvanceBookingDays,
              min: 7,
              max: 60,
              step: 7,
              onChanged: (v) => setState(() => _maxAdvanceBookingDays = v),
              suffix: 'd',
            ),
          ),
          Container(
              height: 0.5,
              color: AppColors.borderLight,
              margin: const EdgeInsets.symmetric(vertical: 12)),
          _SettingRow(
            label: 'Prep time needed',
            sublabel: 'hours to prepare an order',
            child: _StepperWidget(
              value: _prepTimeHours,
              min: 1,
              max: 48,
              onChanged: (v) => setState(() => _prepTimeHours = v),
              suffix: 'h',
            ),
          ),
          Container(
              height: 0.5,
              color: AppColors.borderLight,
              margin: const EdgeInsets.symmetric(vertical: 12)),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Same day orders',
                        style: GoogleFonts.jost(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.inkLight)),
                    Text('Allow orders for today',
                        style: GoogleFonts.jost(
                            fontSize: 11, color: AppColors.mutedLight)),
                  ],
                ),
              ),
              Switch(
                value: _acceptSameDayOrders,
                onChanged: (v) =>
                    setState(() => _acceptSameDayOrders = v),
                activeColor: AppColors.pistachio,
                activeTrackColor: AppColors.pistachioLight,
                inactiveThumbColor: AppColors.mutedLight,
                inactiveTrackColor: AppColors.borderLight,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Off Dates ──────────────────────────────────────────────────────────────
  Widget _buildOffDatesSection() {
    return _ScheduleCard(
      title: 'Holidays & Off Days',
      subtitle: 'Block specific dates',
      trailing: GestureDetector(
        onTap: _addOffDate,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.surfaceAltLight,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.borderLight, width: 0.8),
          ),
          child: Text('+ Add date',
              style: GoogleFonts.jost(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.caramel)),
        ),
      ),
      child: _offDates.isEmpty
          ? Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text('No off dates added',
              style: GoogleFonts.jost(
                  fontSize: 13, color: AppColors.mutedLight)),
        ),
      )
          : Wrap(
        spacing: 8,
        runSpacing: 8,
        children: _offDates.map((date) {
          return Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.errorBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                  color: AppColors.error.withValues(alpha: 0.3),
                  width: 0.8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _formatDate(date),
                  style: GoogleFonts.jost(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.error),
                ),
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: () =>
                      setState(() => _offDates.remove(date)),
                  child: Icon(Icons.close_rounded,
                      size: 13,
                      color: AppColors.error.withValues(alpha: 0.7)),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  // ── Save Button ────────────────────────────────────────────────────────────
  Widget _buildSaveButton() {
    return SizedBox(
      height: 54,
      child: ElevatedButton(
        onPressed: _isSaving ? null : _saveSchedule,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.caramel,
          shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 0,
        ),
        child: _isSaving
            ? const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
                strokeWidth: 2, color: Colors.white))
            : Text(
          'Save Schedule',
          style: GoogleFonts.jost(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Colors.white),
        ),
      ),
    );
  }

  // ── Dialogs ────────────────────────────────────────────────────────────────
  void _addTimeSlot() => _showSlotDialog();
  void _editTimeSlot(int index) => _showSlotDialog(index: index);

  Future<void> _showSlotDialog({int? index}) async {
    final existing = index != null ? _timeSlots[index] : null;
    final labelCtrl =
    TextEditingController(text: existing?.label ?? '');
    final timeCtrl =
    TextEditingController(text: existing?.time ?? '');

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceLight,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          top: 24,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              index != null ? 'Edit Time Slot' : 'Add Time Slot',
              style: GoogleFonts.cormorantGaramond(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkLight),
            ),
            const SizedBox(height: 16),
            _BottomSheetField(
                controller: labelCtrl, hint: 'Label (e.g. Morning)'),
            const SizedBox(height: 12),
            _BottomSheetField(
                controller: timeCtrl,
                hint: 'Time range (e.g. 09:00 - 12:00)'),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(
                          color: AppColors.borderLight, width: 0.8),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    child: Text('Cancel',
                        style: GoogleFonts.jost(
                            fontSize: 14, color: AppColors.inkLight)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      if (labelCtrl.text.isNotEmpty &&
                          timeCtrl.text.isNotEmpty) {
                        setState(() {
                          final slot = _TimeSlot(
                              label: labelCtrl.text.trim(),
                              time: timeCtrl.text.trim());
                          if (index != null) {
                            _timeSlots[index] = slot;
                          } else {
                            _timeSlots.add(slot);
                          }
                        });
                        Navigator.pop(ctx);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.caramel,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    child: Text('Save',
                        style: GoogleFonts.jost(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.white)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addOffDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: ColorScheme.light(
            primary: AppColors.caramel,
            onPrimary: Colors.white,
            surface: AppColors.surfaceLight,
            onSurface: AppColors.inkLight,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null && !_offDates.contains(picked)) {
      setState(() => _offDates.add(picked));
    }
  }

  Future<String?> _pickTime(BuildContext context, String current) async {
    final parts = current.split(':');
    final initial = TimeOfDay(
      hour: int.tryParse(parts[0]) ?? 9,
      minute: int.tryParse(parts[1]) ?? 0,
    );
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: ColorScheme.light(
            primary: AppColors.caramel,
            onPrimary: Colors.white,
            surface: AppColors.surfaceLight,
            onSurface: AppColors.inkLight,
          ),
        ),
        child: child!,
      ),
    );
    if (picked == null) return null;
    return '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
  }

  String _formatDate(DateTime d) {
    const months = [
      'Jan','Feb','Mar','Apr','May','Jun',
      'Jul','Aug','Sep','Oct','Nov','Dec'
    ];
    return '${d.day} ${months[d.month - 1]}';
  }
}

// =============================================================================
// REUSABLE WIDGETS
// =============================================================================

class _ScheduleCard extends StatelessWidget {
  final String title, subtitle;
  final Widget child;
  final Widget? trailing;
  const _ScheduleCard({
    required this.title,
    required this.subtitle,
    required this.child,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderLight, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: GoogleFonts.cormorantGaramond(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.inkLight)),
                    Text(subtitle,
                        style: GoogleFonts.jost(
                            fontSize: 11, color: AppColors.mutedLight)),
                  ],
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _TimePickerTile extends StatelessWidget {
  final String label, time;
  final VoidCallback onTap;
  const _TimePickerTile(
      {required this.label, required this.time, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: AppColors.bgLight,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.borderLight, width: 0.8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: GoogleFonts.jost(
                    fontSize: 9, color: AppColors.mutedLight)),
            Text(time,
                style: GoogleFonts.jost(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.inkLight)),
          ],
        ),
      ),
    );
  }
}

class _SettingRow extends StatelessWidget {
  final String label, sublabel;
  final Widget child;
  const _SettingRow(
      {required this.label, required this.sublabel, required this.child});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: GoogleFonts.jost(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.inkLight)),
              Text(sublabel,
                  style: GoogleFonts.jost(
                      fontSize: 11, color: AppColors.mutedLight)),
            ],
          ),
        ),
        child,
      ],
    );
  }
}

class _StepperWidget extends StatelessWidget {
  final int value, min, max, step;
  final ValueChanged<int> onChanged;
  final String suffix;

  const _StepperWidget({
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.step = 1,
    this.suffix = '',
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _StepBtn(
          icon: Icons.remove_rounded,
          onTap:
          value > min ? () => onChanged(value - step) : null,
        ),
        const SizedBox(width: 6),
        Container(
          width: 46,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.bgLight,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.borderLight, width: 0.8),
          ),
          child: Center(
            child: Text(
              '$value$suffix',
              style: GoogleFonts.jost(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.inkLight,
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        _StepBtn(
          icon: Icons.add_rounded,
          onTap:
          value < max ? () => onChanged(value + step) : null,
        ),
      ],
    );
  }
}

class _StepBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  const _StepBtn({required this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: onTap != null
              ? AppColors.surfaceAltLight
              : AppColors.borderLight,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.borderLight, width: 0.8),
        ),
        child: Icon(icon,
            size: 16,
            color: onTap != null
                ? AppColors.caramel
                : AppColors.hintLight),
      ),
    );
  }
}

class _BottomSheetField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  const _BottomSheetField(
      {required this.controller, required this.hint});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      style:
      GoogleFonts.jost(fontSize: 14, color: AppColors.inkLight),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle:
        GoogleFonts.jost(fontSize: 13, color: AppColors.hintLight),
        filled: true,
        fillColor: AppColors.bgLight,
        contentPadding:
        const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide:
            const BorderSide(color: AppColors.borderLight, width: 0.8)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide:
            const BorderSide(color: AppColors.borderLight, width: 0.8)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide:
            const BorderSide(color: AppColors.caramel, width: 1.5)),
      ),
    );
  }
}

class _EmptySlotState extends StatelessWidget {
  final VoidCallback onAdd;
  const _EmptySlotState({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text('No time slots yet',
            style: GoogleFonts.jost(
                fontSize: 13, color: AppColors.mutedLight)),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: onAdd,
          child: Text('Add your first slot',
              style: GoogleFonts.jost(
                  fontSize: 13,
                  color: AppColors.caramel,
                  fontWeight: FontWeight.w500)),
        ),
      ],
    );
  }
}

// ── Data models ───────────────────────────────────────────────────────────────
class _DayHours {
  final String open, close;
  const _DayHours({required this.open, required this.close});
}

class _TimeSlot {
  final String label, time;
  const _TimeSlot({required this.label, required this.time});
}