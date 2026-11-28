import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../state/app_state.dart';
import '../theme/sumutgo_theme.dart';
import 'auth_modal.dart';
import 'blur_gate_box.dart';
import 'my_bookings_sheet.dart';

Future<void> showGuideDetailSheet(
  BuildContext context,
  SumutGoState appState,
  TourGuide guide, {
  bool scrollToBooking = false,
  int? prefillDays,
  int? prefillGuests,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => _GuideDetailSheet(
      appState: appState,
      initialGuide: guide,
      scrollToBooking: scrollToBooking,
      prefillDays: prefillDays,
      prefillGuests: prefillGuests,
    ),
  );
}

class _GuideDetailSheet extends StatefulWidget {
  final SumutGoState appState;
  final TourGuide initialGuide;
  final bool scrollToBooking;
  final int? prefillDays;
  final int? prefillGuests;

  const _GuideDetailSheet({
    required this.appState,
    required this.initialGuide,
    this.scrollToBooking = false,
    this.prefillDays,
    this.prefillGuests,
  });

  @override
  State<_GuideDetailSheet> createState() => _GuideDetailSheetState();
}

class _GuideDetailSheetState extends State<_GuideDetailSheet> {
  late TourGuide guide;
  final ScrollController _scrollCtrl = ScrollController();
  final GlobalKey _bookingSectionKey = GlobalKey();

  // Booking State
  String step = 'form'; // 'form' | 'confirm' | 'success'
  late String startDate;
  late String endDate;
  late int days;
  late int guests;
  int? destinationId;
  int? transportId;
  final TextEditingController meetingCtrl = TextEditingController();
  final TextEditingController notesCtrl = TextEditingController();
  String? formError;
  String? confirmError;
  bool isSubmitting = false;
  BookingRecord? receipt;

  // Step 3 contact form
  String contactChannel = 'whatsapp';
  final TextEditingController contactPhoneCtrl = TextEditingController();
  final TextEditingController contactMsgCtrl = TextEditingController();
  bool isSendingContact = false;
  String? contactFeedback;
  bool contactFeedbackError = false;

  @override
  void initState() {
    super.initState();
    guide = widget.initialGuide;
    final tomorrow = SumutFormatters.addDaysYmd(SumutFormatters.todayYmd(), 1);
    startDate = tomorrow;
    days = (widget.prefillDays ?? 2).clamp(1, 30);
    endDate = SumutFormatters.addDaysYmd(startDate, days - 1);
    guests = (widget.prefillGuests ?? 2).clamp(1, 45);
    destinationId = guide.destId;
    transportId = guide.transportId;

    widget.appState.addListener(_onAppStateChanged);
    _refreshDetail();

    if (widget.scrollToBooking) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = _bookingSectionKey.currentContext;
        if (ctx != null) {
          Scrollable.ensureVisible(
            ctx,
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  void _onAppStateChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _refreshDetail() async {
    final fresh = await widget.appState.fetchGuideDetail(guide.id);
    if (mounted && fresh != null) {
      setState(() {
        guide = fresh;
        destinationId ??= fresh.destId;
        transportId ??= fresh.transportId;
      });
    }
  }

  @override
  void dispose() {
    widget.appState.removeListener(_onAppStateChanged);
    _scrollCtrl.dispose();
    meetingCtrl.dispose();
    notesCtrl.dispose();
    contactPhoneCtrl.dispose();
    contactMsgCtrl.dispose();
    super.dispose();
  }

  void _setDurationDays(int newDays) {
    final d = newDays.clamp(1, 30);
    setState(() {
      days = d;
      endDate = SumutFormatters.addDaysYmd(startDate, d - 1);
      formError = null;
    });
  }

  Future<void> _pickStartDate() async {
    final now = DateTime.now();
    final initial = SumutFormatters.parseYmd(startDate) ?? now.add(const Duration(days: 1));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(DateTime(now.year, now.month, now.day)) ? now : initial,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        startDate = SumutFormatters.toYmd(picked);
        endDate = SumutFormatters.addDaysYmd(startDate, days - 1);
        formError = null;
      });
    }
  }

  Future<void> _pickEndDate() async {
    final startDt = SumutFormatters.parseYmd(startDate) ?? DateTime.now();
    final endDt = SumutFormatters.parseYmd(endDate) ?? startDt;
    final picked = await showDatePicker(
      context: context,
      initialDate: endDt.isBefore(startDt) ? startDt : endDt,
      firstDate: startDt,
      lastDate: startDt.add(const Duration(days: 30)),
    );
    if (picked != null) {
      final newEnd = SumutFormatters.toYmd(picked);
      final diff = SumutFormatters.diffDaysYmd(startDate, newEnd);
      setState(() {
        endDate = newEnd;
        days = (diff < 0 ? 0 : diff) + 1;
        formError = null;
      });
    }
  }

  void _proceedToConfirm() {
    if (startDate.compareTo(SumutFormatters.todayYmd()) < 0) {
      setState(() => formError = 'Tanggal mulai tur tidak boleh lebih awal dari hari ini.');
      return;
    }
    final diff = SumutFormatters.diffDaysYmd(startDate, endDate);
    if (diff < 0) {
      setState(() => formError = 'Tanggal selesai tur harus sama atau lebih besar dari tanggal mulai.');
      return;
    }
    setState(() {
      days = diff + 1;
      formError = null;
      confirmError = null;
      step = 'confirm';
    });
  }

  Future<void> _submitBooking() async {
    setState(() {
      isSubmitting = true;
      confirmError = null;
    });
    try {
      final created = await widget.appState.createBooking(
        guide: guide,
        startDate: startDate,
        endDate: endDate,
        guests: guests,
        destinationId: destinationId,
        transportId: transportId,
        meetingPoint: meetingCtrl.text,
        notes: notesCtrl.text,
      );
      if (!mounted) return;
      final userPhone = SumutFormatters.formatDisplayPhone(widget.appState.currentUser?.phoneNumber);
      setState(() {
        isSubmitting = false;
        receipt = created;
        step = 'success';
        contactPhoneCtrl.text = userPhone == '-' ? '' : userPhone;
        contactMsgCtrl.clear();
        contactFeedback = null;
      });
      showSumutToast(context, 'Booking ${created.bookingCode} berhasil diajukan!');
      _refreshDetail();
    } on ApiException catch (e) {
      if (!mounted) return;
      var hint = '';
      if (e.statusCode == 409) {
        hint = ' Klik "Ubah Detail" untuk memilih tanggal lain yang tersedia.';
      }
      setState(() {
        isSubmitting = false;
        confirmError = '${e.message}$hint';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isSubmitting = false;
        confirmError = e.toString();
      });
    }
  }

  Future<void> _sendReceiptContact() async {
    if (receipt == null) return;
    final msg = contactMsgCtrl.text.trim();
    if (msg.length < 5) {
      setState(() {
        contactFeedback = 'Pesan minimal 5 karakter.';
        contactFeedbackError = true;
      });
      return;
    }
    setState(() {
      isSendingContact = true;
      contactFeedback = null;
    });
    try {
      await widget.appState.createBookingContact(
        bookingId: receipt!.bookingId,
        preferredChannel: contactChannel,
        contactPhone: contactPhoneCtrl.text.trim(),
        inquiryMessage: msg,
      );
      if (!mounted) return;
      setState(() {
        isSendingContact = false;
        contactMsgCtrl.clear();
        contactFeedback = 'Pesan & kontak berhasil dikirim. Menunggu konfirmasi Admin/Pemandu.';
        contactFeedbackError = false;
      });
      showSumutToast(context, 'Pesan kontak berhasil dikirim!');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isSendingContact = false;
        contactFeedback = e.toString();
        contactFeedbackError = true;
      });
    }
  }

  Future<void> _copyPhone(String raw) async {
    final formatted = SumutFormatters.formatDisplayPhone(raw);
    if (formatted == '-') return;
    await Clipboard.setData(ClipboardData(text: formatted));
    if (!mounted) return;
    showSumutToast(context, 'Nomor HP disalin: $formatted');
  }

  Future<void> _openAuth(String mode) async {
    await showAuthModal(
      context,
      widget.appState,
      initialMode: mode,
      notice: 'Masuk atau daftar untuk membuka detail lengkap & memesan ${guide.name} (${guide.id}).',
    );
  }

  @override
  Widget build(BuildContext context) {
    final authed = widget.appState.isAuthenticated;
    final user = widget.appState.currentUser;
    final isGuideRole = user?.isGuide ?? false;
    final statusStyle = StatusBadgeStyle.forGuideStatus(guide.status);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.92,
      minChildSize: 0.55,
      maxChildSize: 0.97,
      builder: (ctx, sheetScrollCtrl) {
        return Column(
          children: [
            // Sticky Header
            Container(
              padding: const EdgeInsets.fromLTRB(20, 14, 14, 14),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              guide.id,
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: SumutColors.lokale,
                              ),
                            ),
                            const SizedBox(width: 8),
                            StatusPill(label: guide.status, style: statusStyle, fontSize: 9.5),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          guide.name,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: SumutColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: IconButton.styleFrom(
                      backgroundColor: SumutColors.lokaleSoft,
                      foregroundColor: SumutColors.lokale,
                    ),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                controller: sheetScrollCtrl,
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Public Summary Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: SumutColors.lokaleSoft.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: SumutColors.lokaleBorder),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  guide.agency,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    color: SumutColors.ink,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(999),
                                        border: Border.all(color: SumutColors.lokaleBorder),
                                      ),
                                      child: Text(
                                        guide.specialization,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: SumutColors.lokale,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      guide.languageNames.join(', '),
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: SumutColors.ink,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '${SumutFormatters.formatIdr(guide.price)} / hari',
                                style: const TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: SumutColors.lokale,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '★ ${guide.rating.toStringAsFixed(1)} (${SumutFormatters.formatInt(guide.reviews)} ulasan)',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFF59E0B),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Protected Blur Gate Section
                    Container(
                      decoration: BoxDecoration(
                        color: SumutColors.sand.withValues(alpha: 0.38),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: SumutColors.lokaleBorder),
                      ),
                      child: BlurGateBox(
                        isUnlocked: authed,
                        compact: false,
                        title: 'Detail Lengkap Pemandu Terkunci',
                        subtitle:
                            'Masuk atau daftar akun SumutGO untuk melihat kontak WhatsApp, alamat basecamp, mitra hotel & armada, serta ulasan tamu.',
                        onLoginTap: () => _openAuth('login'),
                        onRegisterTap: () => _openAuth('register'),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Basecamp & Contact Card
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: SumutColors.lokaleBorder),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'ALAMAT BASECAMP',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        color: SumutColors.lokale,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      guide.address,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: SumutColors.ink,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      'Koordinat: ${guide.lat.toStringAsFixed(4)}, ${guide.lng.toStringAsFixed(4)}',
                                      style: const TextStyle(
                                        fontFamily: 'monospace',
                                        fontSize: 10.5,
                                        color: SumutColors.muted,
                                      ),
                                    ),
                                    const Divider(height: 20, color: Color(0xFFF1F5F9)),
                                    Wrap(
                                      alignment: WrapAlignment.spaceBetween,
                                      crossAxisAlignment: WrapCrossAlignment.center,
                                      spacing: 10,
                                      runSpacing: 8,
                                      children: [
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'KONTAK PEMANDU',
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w800,
                                                color: SumutColors.lokale,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              SumutFormatters.formatDisplayPhone(guide.phone),
                                              style: const TextStyle(
                                                fontFamily: 'monospace',
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w800,
                                                color: SumutColors.ink,
                                              ),
                                            ),
                                          ],
                                        ),
                                        Wrap(
                                          spacing: 6,
                                          runSpacing: 6,
                                          children: [
                                            _ContactChip(
                                              label: 'Chat WA',
                                              bg: SumutColors.emeraldBg,
                                              fg: SumutColors.emeraldText,
                                              border: SumutColors.emeraldBorder,
                                              onTap: () => SumutGoState.openWhatsApp(
                                                guide.phone,
                                                message:
                                                    'Halo ${guide.name}, saya tertarik dengan layanan pemandu wisata SumutGO (${guide.id}).',
                                              ),
                                            ),
                                            _ContactChip(
                                              label: 'Telepon',
                                              bg: SumutColors.lokaleSoft,
                                              fg: SumutColors.lokale,
                                              border: SumutColors.lokaleBorder,
                                              onTap: () => SumutGoState.openDialer(guide.phone),
                                            ),
                                            _ContactChip(
                                              label: 'Salin',
                                              bg: Colors.white,
                                              fg: SumutColors.ink,
                                              border: const Color(0xFFE2E8F0),
                                              onTap: () => _copyPhone(guide.phone),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              // 4 Partner Cards
                              if (MediaQuery.of(context).size.width > 520)
                                GridView.count(
                                  crossAxisCount: 2,
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  crossAxisSpacing: 10,
                                  mainAxisSpacing: 10,
                                  childAspectRatio: 3.5,
                                  children: [
                                    _PartnerTile(label: 'DESTINASI UTAMA', value: guide.destName),
                                    _PartnerTile(label: 'KULINER REKOMENDASI', value: guide.culinaryName),
                                    _PartnerTile(label: 'HOTEL MITRA', value: guide.hotelName),
                                    _PartnerTile(label: 'ARMADA TRANSPORTASI', value: guide.transportName),
                                  ],
                                )
                              else
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    _PartnerTile(label: 'DESTINASI UTAMA', value: guide.destName),
                                    const SizedBox(height: 8),
                                    _PartnerTile(label: 'KULINER REKOMENDASI', value: guide.culinaryName),
                                    const SizedBox(height: 8),
                                    _PartnerTile(label: 'HOTEL MITRA', value: guide.hotelName),
                                    const SizedBox(height: 8),
                                    _PartnerTile(label: 'ARMADA TRANSPORTASI', value: guide.transportName),
                                  ],
                                ),
                              const SizedBox(height: 14),
                              const Text(
                                'ULASAN WISATAWAN TERBARU',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: SumutColors.lokale,
                                ),
                              ),
                              const SizedBox(height: 8),
                              if (guide.recentReviews.isEmpty)
                                const Text(
                                  'Belum ada ulasan internal terbaru untuk pemandu ini.',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontStyle: FontStyle.italic,
                                    color: SumutColors.muted,
                                  ),
                                )
                              else
                                Column(
                                  children: guide.recentReviews.take(3).map((r) {
                                    return Container(
                                      width: double.infinity,
                                      margin: const EdgeInsets.only(bottom: 8),
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(color: const Color(0xFFF1F5F9)),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                r.reviewerName,
                                                style: const TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: SumutColors.ink,
                                                ),
                                              ),
                                              Text(
                                                '★ ${r.rating}/5',
                                                style: const TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: Color(0xFFF59E0B),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            r.reviewText,
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              color: SumutColors.muted,
                                              height: 1.35,
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  }).toList(),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Divider(height: 1, color: Color(0xFFF1F5F9)),
                    const SizedBox(height: 16),
                    // BOOKING SECTION
                    Container(
                      key: _bookingSectionKey,
                      child: !authed
                          ? _buildGuestBookingGate()
                          : isGuideRole
                              ? _buildGuideRoleNotice()
                              : _buildBookingFlow(),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildGuestBookingGate() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SumutColors.lokaleSoft.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: SumutColors.lokaleBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Ingin memesan pemandu wisata ini?',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: SumutColors.ink),
          ),
          const SizedBox(height: 4),
          const Text(
            'Silakan masuk atau daftar akun wisatawan untuk memilih tanggal tur multi-hari dan menerima kode booking resmi.',
            style: TextStyle(fontSize: 11.5, color: SumutColors.muted, height: 1.4),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ElevatedButton(
                onPressed: () => _openAuth('login'),
                child: const Text('Masuk untuk Booking', style: TextStyle(fontSize: 12)),
              ),
              OutlinedButton(
                onPressed: () => _openAuth('register'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: SumutColors.lokale,
                  side: const BorderSide(color: SumutColors.lokaleBorder),
                  backgroundColor: Colors.white,
                  shape: const StadiumBorder(),
                ),
                child: const Text('Daftar', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGuideRoleNotice() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SumutColors.amberBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: SumutColors.amberBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Anda masuk sebagai akun Pemandu (Guide).',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: SumutColors.amberText),
          ),
          const SizedBox(height: 4),
          const Text(
            'Pembuatan booking baru hanya tersedia untuk akun wisatawan atau admin. Anda dapat mengelola permintaan tur masuk melalui menu Jadwal Tur.',
            style: TextStyle(fontSize: 11.5, color: SumutColors.amberText, height: 1.4),
          ),
          const SizedBox(height: 10),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              showMyBookingsSheet(context, widget.appState);
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFD97706)),
            child: const Text('Buka Jadwal Tur Saya', style: TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Widget _buildBookingFlow() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          runSpacing: 8,
          children: [
            const Text(
              'Pemesanan Tur Multi-Hari',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: SumutColors.ink),
            ),
            Wrap(
              spacing: 6,
              children: [
                _StepChip('1. Tanggal & Hari', active: step == 'form', done: step != 'form'),
                _StepChip('2. Konfirmasi', active: step == 'confirm', done: step == 'success'),
                _StepChip('3. Bukti Resmi', active: step == 'success', done: false),
              ],
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (step == 'form') _buildStep1Form(),
        if (step == 'confirm') _buildStep2Confirm(),
        if (step == 'success') _buildStep3Success(),
      ],
    );
  }

  Widget _buildStep1Form() {
    final destItems = widget.appState.master.destinations;
    final transItems = widget.appState.master.transports;
    final total = guide.price * days;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _DateButtonField(
                label: 'Tanggal Mulai Tur',
                value: SumutFormatters.formatDateId(startDate),
                onTap: _pickStartDate,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _DateButtonField(
                label: 'Tanggal Selesai Tur',
                value: SumutFormatters.formatDateId(endDate),
                onTap: _pickEndDate,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // Duration Stepper & Presets
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: SumutColors.lokaleSoft.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: SumutColors.lokaleBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Durasi Pemesanan (Jumlah Hari)',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: SumutColors.ink),
                        ),
                        Text(
                          'Tersinkronisasi dua arah dengan Tanggal Selesai',
                          style: TextStyle(fontSize: 10.5, color: SumutColors.muted),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: SumutColors.lokaleBorder),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _StepperBtn(icon: Icons.remove, onTap: () => _setDurationDays(days - 1)),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Text(
                            '$days Hari',
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: SumutColors.ink,
                            ),
                          ),
                        ),
                        _StepperBtn(icon: Icons.add, onTap: () => _setDurationDays(days + 1)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text(
                    'Preset cepat:',
                    style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: SumutColors.muted),
                  ),
                  for (final p in [1, 2, 3, 5, 7])
                    InkWell(
                      onTap: () => _setDurationDays(p),
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: days == p ? SumutColors.lokale : Colors.white,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: days == p ? SumutColors.lokale : SumutColors.lokaleBorder,
                          ),
                        ),
                        child: Text(
                          '$p Hari',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: days == p ? Colors.white : SumutColors.lokale,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // Guests stepper
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Jumlah Tamu (Orang)',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: SumutColors.ink),
            ),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: SumutColors.lokaleSoft.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: SumutColors.lokaleBorder),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _StepperBtn(
                    icon: Icons.remove,
                    onTap: () => setState(() => guests = (guests - 1).clamp(1, 45)),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      '$guests Orang',
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  _StepperBtn(
                    icon: Icons.add,
                    onTap: () => setState(() => guests = (guests + 1).clamp(1, 45)),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<int?>(
          initialValue: destItems.any((d) => d.id == destinationId) ? destinationId : null,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Destinasi Tujuan (Opsional)'),
          items: [
            const DropdownMenuItem<int?>(
              value: null,
              child: Text('Sesuai Destinasi Utama Pemandu', style: TextStyle(fontSize: 12)),
            ),
            ...destItems.map(
              (d) => DropdownMenuItem<int?>(
                value: d.id,
                child: Text('${d.code} — ${d.name}', overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
              ),
            ),
          ],
          onChanged: (val) => setState(() => destinationId = val),
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<int?>(
          initialValue: transItems.any((t) => t.id == transportId) ? transportId : null,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Armada Transportasi (Opsional)'),
          items: [
            const DropdownMenuItem<int?>(
              value: null,
              child: Text('Sesuai Armada Default Pemandu', style: TextStyle(fontSize: 12)),
            ),
            ...transItems.map(
              (t) => DropdownMenuItem<int?>(
                value: t.id,
                child: Text('${t.code} — ${t.name}', overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
              ),
            ),
          ],
          onChanged: (val) => setState(() => transportId = val),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: meetingCtrl,
          decoration: InputDecoration(
            labelText: 'Titik Kumpul / Penjemputan',
            hintText: guide.address,
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: notesCtrl,
          decoration: const InputDecoration(
            labelText: 'Catatan Tambahan (Opsional)',
            hintText: 'Misal: Jemput pukul 08.00 WIB, fokus kuliner halal',
          ),
        ),
        if (formError != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: SumutColors.roseBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: SumutColors.roseBorder),
            ),
            child: Text(
              formError!,
              style: const TextStyle(color: SumutColors.roseText, fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ],
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: SumutColors.lokale,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 12,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    days == 1
                        ? '${SumutFormatters.formatDateId(startDate)} (1 Hari)'
                        : '${SumutFormatters.formatDateId(startDate)} – ${SumutFormatters.formatDateId(endDate)} ($days Hari)',
                    style: const TextStyle(fontSize: 11, color: Color(0xFFE0F2FE)),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Estimasi (${SumutFormatters.formatIdr(guide.price)} × $days hari)',
                    style: const TextStyle(fontSize: 11.5, color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    SumutFormatters.formatIdr(total),
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white),
                  ),
                ],
              ),
              ElevatedButton(
                onPressed: _proceedToConfirm,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: SumutColors.lokale,
                ),
                child: const Text('Lanjut ke Konfirmasi →', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStep2Confirm() {
    final destLabel = destinationId != null
        ? widget.appState.master.destinations
            .firstWhere((d) => d.id == destinationId, orElse: () => MasterItem(id: 0, code: '', name: guide.destName))
            .name
        : guide.destName;
    final transLabel = transportId != null
        ? widget.appState.master.transports
            .firstWhere((t) => t.id == transportId, orElse: () => MasterItem(id: 0, code: '', name: guide.transportName))
            .name
        : guide.transportName;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: SumutColors.sand.withValues(alpha: 0.75),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: SumutColors.lokaleBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'TAHAP KONFIRMASI PEMESANAN',
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: SumutColors.lokale),
                      ),
                      Text(
                        'Periksa Kembali Detail Booking Anda',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: SumutColors.ink),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: SumutColors.lokale,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$days Hari',
                      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _ConfirmInfoRow('Pemandu Wisata', '${guide.name} (${guide.id})'),
              _ConfirmInfoRow(
                'Rentang Tanggal Tur',
                '${SumutFormatters.formatDateId(startDate)} s.d. ${SumutFormatters.formatDateId(endDate)}',
              ),
              _ConfirmInfoRow('Jumlah Tamu', '$guests Orang'),
              _ConfirmInfoRow('Destinasi Tujuan', destLabel),
              _ConfirmInfoRow('Armada Transportasi', transLabel),
              _ConfirmInfoRow(
                'Titik Kumpul',
                meetingCtrl.text.trim().isNotEmpty
                    ? meetingCtrl.text.trim()
                    : '${guide.address} (Default Basecamp)',
              ),
              _ConfirmInfoRow(
                'Catatan Tambahan',
                notesCtrl.text.trim().isNotEmpty ? notesCtrl.text.trim() : 'Tidak ada catatan khusus',
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: SumutColors.lokaleSoft,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: SumutColors.lokaleBorder),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tarif (${SumutFormatters.formatIdr(guide.price)} × $days hari)',
                          style: const TextStyle(fontSize: 11, color: SumutColors.muted),
                        ),
                        const Text(
                          'Total Estimasi Biaya',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: SumutColors.lokaleDeep),
                        ),
                      ],
                    ),
                    Text(
                      SumutFormatters.formatIdr(guide.price * days),
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: SumutColors.lokale),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (confirmError != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: SumutColors.roseBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: SumutColors.roseBorder),
            ),
            child: Text(
              confirmError!,
              style: const TextStyle(color: SumutColors.roseText, fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ],
        const SizedBox(height: 14),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton(
              onPressed: isSubmitting ? null : () => setState(() => step = 'form'),
              style: OutlinedButton.styleFrom(
                foregroundColor: SumutColors.ink,
                side: const BorderSide(color: Color(0xFFE2E8F0)),
                backgroundColor: const Color(0xFFF1F5F9),
                shape: const StadiumBorder(),
              ),
              child: const Text('← Ubah Detail', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            ),
            ElevatedButton(
              onPressed: isSubmitting ? null : _submitBooking,
              child: Text(
                isSubmitting ? 'Mengirim ke Server...' : 'Konfirmasi & Ajukan Booking',
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStep3Success() {
    final rec = receipt;
    if (rec == null) return const SizedBox.shrink();
    final guidePhone = rec.guidePhone.isNotEmpty ? rec.guidePhone : guide.phone;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: SumutColors.emeraldBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: SumutColors.emeraldBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(
                      color: Color(0xFF059669),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.check_rounded, color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Permintaan Booking Berhasil Diajukan!',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF064E3B)),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Tercatat aman dengan proteksi anti double-booking.',
                          style: TextStyle(fontSize: 11, color: SumutColors.emeraldText),
                        ),
                      ],
                    ),
                  ),
                  StatusPill(
                    label: rec.status.toUpperCase(),
                    style: StatusBadgeStyle.forBookingStatus(rec.status),
                    fontSize: 10,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: SumutColors.emeraldBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Kode Booking Resmi', style: TextStyle(fontSize: 10.5, color: SumutColors.muted)),
                            Text(
                              rec.bookingCode,
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                color: SumutColors.lokale,
                              ),
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Text('Total Biaya Resmi', style: TextStyle(fontSize: 10.5, color: SumutColors.muted)),
                            Text(
                              SumutFormatters.formatIdr(rec.totalPriceIdr),
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                color: SumutColors.emeraldText,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const Divider(height: 18, color: Color(0xFFECFDF5)),
                    _ConfirmInfoRow('Pemandu Wisata', '${rec.guideName} (${rec.guideCode})'),
                    _ConfirmInfoRow('Durasi Resmi', '${rec.durationDays} Hari • ${rec.numberOfGuests} Orang'),
                    _ConfirmInfoRow(
                      'Rentang Tanggal',
                      '${SumutFormatters.formatDateId(rec.startDate)} s.d. ${SumutFormatters.formatDateId(rec.endDate)}',
                    ),
                    _ConfirmInfoRow('Titik Kumpul', rec.meetingPoint.isNotEmpty ? rec.meetingPoint : guide.address),
                    const Divider(height: 18, color: Color(0xFFECFDF5)),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Nomor HP Pemandu', style: TextStyle(fontSize: 10.5, color: SumutColors.muted)),
                            Text(
                              SumutFormatters.formatDisplayPhone(guidePhone),
                              style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5, fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            _ContactChip(
                              label: 'Chat WA',
                              bg: const Color(0xFF059669),
                              fg: Colors.white,
                              border: const Color(0xFF059669),
                              onTap: () => SumutGoState.openWhatsApp(
                                guidePhone,
                                message:
                                    'Halo ${rec.guideName}, saya sudah mengajukan booking ${rec.bookingCode} pada SumutGO untuk tanggal ${rec.startDate}.',
                              ),
                            ),
                            _ContactChip(
                              label: 'Telepon',
                              bg: SumutColors.lokaleSoft,
                              fg: SumutColors.lokale,
                              border: SumutColors.lokaleBorder,
                              onTap: () => SumutGoState.openDialer(guidePhone),
                            ),
                            _ContactChip(
                              label: 'Salin',
                              bg: const Color(0xFFF1F5F9),
                              fg: SumutColors.ink,
                              border: const Color(0xFFE2E8F0),
                              onTap: () => _copyPhone(guidePhone),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              // Quick Contact Form
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: SumutColors.emeraldBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Kirim Pesan / Konfirmasi Jadwal ke Pemandu & Admin',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: SumutColors.ink),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: contactChannel,
                            decoration: const InputDecoration(labelText: 'Saluran'),
                            items: const [
                              DropdownMenuItem(value: 'whatsapp', child: Text('WhatsApp', style: TextStyle(fontSize: 12))),
                              DropdownMenuItem(value: 'phone', child: Text('Telepon', style: TextStyle(fontSize: 12))),
                              DropdownMenuItem(value: 'email', child: Text('Email', style: TextStyle(fontSize: 12))),
                            ],
                            onChanged: (v) => setState(() => contactChannel = v ?? 'whatsapp'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: contactPhoneCtrl,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(labelText: 'Nomor HP Pemesan', hintText: '081234567890'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: contactMsgCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Pesan untuk Pemandu / Admin',
                        hintText: 'Halo, saya ingin mengonfirmasi titik kumpul dan jam penjemputan...',
                      ),
                    ),
                    if (contactFeedback != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: contactFeedbackError ? SumutColors.roseBg : SumutColors.emeraldBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: contactFeedbackError ? SumutColors.roseBorder : SumutColors.emeraldBorder,
                          ),
                        ),
                        child: Text(
                          contactFeedback!,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: contactFeedbackError ? SumutColors.roseText : SumutColors.emeraldText,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerRight,
                      child: ElevatedButton(
                        onPressed: isSendingContact ? null : _sendReceiptContact,
                        child: Text(
                          isSendingContact ? 'Mengirim...' : 'Kirim Pesan Kontak',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton(
              onPressed: () => setState(() => step = 'form'),
              style: OutlinedButton.styleFrom(
                foregroundColor: SumutColors.ink,
                side: const BorderSide(color: Color(0xFFE2E8F0)),
                backgroundColor: const Color(0xFFF1F5F9),
                shape: const StadiumBorder(),
              ),
              child: const Text('Buat Jadwal Lain', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                showMyBookingsSheet(context, widget.appState);
              },
              child: const Text('Lihat Daftar Booking Saya →', style: TextStyle(fontSize: 12)),
            ),
          ],
        ),
      ],
    );
  }
}

class _ContactChip extends StatelessWidget {
  final String label;
  final Color bg;
  final Color fg;
  final Color border;
  final VoidCallback onTap;

  const _ContactChip({
    required this.label,
    required this.bg,
    required this.fg,
    required this.border,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: border),
        ),
        child: Text(
          label,
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg),
        ),
      ),
    );
  }
}

class _PartnerTile extends StatelessWidget {
  final String label;
  final String value;

  const _PartnerTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: SumutColors.lokaleBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: SumutColors.lokale),
          ),
          const SizedBox(height: 2),
          Text(
            value.isEmpty ? '-' : value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: SumutColors.ink),
          ),
        ],
      ),
    );
  }
}

class _StepChip extends StatelessWidget {
  final String label;
  final bool active;
  final bool done;

  const _StepChip(this.label, {required this.active, required this.done});

  @override
  Widget build(BuildContext context) {
    final bg = active
        ? SumutColors.lokale
        : done
            ? SumutColors.emeraldBg
            : const Color(0xFFF1F5F9);
    final fg = active
        ? Colors.white
        : done
            ? SumutColors.emeraldText
            : SumutColors.muted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: done && !active ? Border.all(color: SumutColors.emeraldBorder) : null,
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}

class _DateButtonField extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;

  const _DateButtonField({required this.label, required this.value, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: SumutColors.lokaleSoft.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: SumutColors.lokaleBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: SumutColors.muted)),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.calendar_today_rounded, size: 13, color: SumutColors.lokale),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: SumutColors.ink),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StepperBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _StepperBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        width: 28,
        height: 28,
        decoration: const BoxDecoration(
          color: SumutColors.lokaleSoft,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 15, color: SumutColors.lokale),
      ),
    );
  }
}

class _ConfirmInfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _ConfirmInfoRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(label, style: const TextStyle(fontSize: 11, color: SumutColors.muted)),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '-' : value,
              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: SumutColors.ink),
            ),
          ),
        ],
      ),
    );
  }
}
