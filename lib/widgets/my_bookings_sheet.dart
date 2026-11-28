import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/sumutgo_theme.dart';
import 'admin_portal_sheet.dart';
import 'auth_modal.dart';
import 'blur_gate_box.dart';

Future<void> showMyBookingsSheet(BuildContext context, SumutGoState appState) async {
  if (!appState.isAuthenticated) {
    final ok = await showAuthModal(
      context,
      appState,
      notice: 'Silakan masuk untuk melihat daftar reservasi Anda.',
    );
    if (!ok || !context.mounted) return;
  }

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => _MyBookingsSheet(appState: appState),
  );
}

class _MyBookingsSheet extends StatefulWidget {
  final SumutGoState appState;

  const _MyBookingsSheet({required this.appState});

  @override
  State<_MyBookingsSheet> createState() => _MyBookingsSheetState();
}

class _MyBookingsSheetState extends State<_MyBookingsSheet> {
  String statusFilter = 'ALL';
  bool isLoading = true;
  String? errorMsg;
  List<BookingRecord> bookings = [];
  final Set<int> expandedContacts = {};
  final Set<int> expandedReviewForms = {};

  @override
  void initState() {
    super.initState();
    _loadBookings();
  }

  Future<void> _loadBookings() async {
    setState(() {
      isLoading = true;
      errorMsg = null;
    });
    try {
      final list = await widget.appState.fetchBookings(status: statusFilter);
      if (!mounted) return;
      setState(() {
        bookings = list;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        errorMsg = e.toString();
        isLoading = false;
      });
    }
  }

  Future<void> _cancelBooking(BookingRecord b) async {
    final ctrl = TextEditingController(text: 'Perubahan jadwal perjalanan');
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Batalkan Reservasi', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            labelText: 'Alasan pembatalan (opsional)',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tutup')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE11D48)),
            child: const Text('Batalkan'),
          ),
        ],
      ),
    );
    if (reason == null) return;
    try {
      await widget.appState.updateBookingStatus(
        bookingId: b.bookingId,
        status: 'cancelled',
        version: b.version,
        cancelReason: reason.isEmpty ? 'Dibatalkan oleh pengguna' : reason,
      );
      if (!mounted) return;
      showSumutToast(context, 'Reservasi berhasil dibatalkan.', tone: 'info');
      await _loadBookings();
    } catch (e) {
      if (!mounted) return;
      showSumutToast(context, e.toString(), tone: 'error');
    }
  }

  Future<void> _changeStatus(BookingRecord b, String nextStatus) async {
    try {
      await widget.appState.updateBookingStatus(
        bookingId: b.bookingId,
        status: nextStatus,
        version: b.version,
      );
      if (!mounted) return;
      showSumutToast(context, 'Status booking diperbarui menjadi $nextStatus.');
      await _loadBookings();
    } catch (e) {
      if (!mounted) return;
      showSumutToast(context, e.toString(), tone: 'error');
    }
  }

  Future<void> _copyPhone(String raw) async {
    final formatted = SumutFormatters.formatDisplayPhone(raw);
    if (formatted == '-') return;
    await Clipboard.setData(ClipboardData(text: formatted));
    if (!mounted) return;
    showSumutToast(context, 'Nomor HP disalin: $formatted');
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.appState.currentUser;
    final role = user?.role ?? 'wisatawan';
    final isAdmin = user?.isAdmin ?? false;
    final filters = ['ALL', 'pending', 'confirmed', 'ongoing', 'completed', 'cancelled'];

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.9,
      minChildSize: 0.55,
      maxChildSize: 0.96,
      builder: (ctx, scrollCtrl) {
        return Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 14),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'RIWAYAT & STATUS RESERVASI',
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: SumutColors.lokale),
                        ),
                        Text(
                          'Daftar Booking Anda',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: SumutColors.ink),
                        ),
                      ],
                    ),
                  ),
                  if (isAdmin)
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).pop();
                        showAdminPortalSheet(context, widget.appState);
                      },
                      child: const Text('Panel Admin', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                    ),
                  IconButton(
                    onPressed: _loadBookings,
                    style: IconButton.styleFrom(backgroundColor: SumutColors.lokaleSoft, foregroundColor: SumutColors.lokale),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: IconButton.styleFrom(backgroundColor: SumutColors.lokaleSoft, foregroundColor: SumutColors.lokale),
                    icon: const Icon(Icons.close_rounded, size: 18),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                controller: scrollCtrl,
                padding: const EdgeInsets.all(16),
                children: [
                  if (user != null)
                    Container(
                      padding: const EdgeInsets.all(14),
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: SumutColors.lokaleSoft.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: SumutColors.lokaleBorder),
                      ),
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        runSpacing: 8,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${user.fullName} (${user.email})',
                                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: SumutColors.ink),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Nomor HP: ${SumutFormatters.formatDisplayPhone(user.phoneNumber)}',
                                style: const TextStyle(fontFamily: 'monospace', fontSize: 11, color: SumutColors.muted),
                              ),
                            ],
                          ),
                          StatusPill(
                            label: user.isVerified ? '✓ Terkonfirmasi Admin' : '⏳ Menunggu Verifikasi',
                            style: user.isVerified
                                ? const StatusBadgeStyle(
                                    bg: SumutColors.emeraldBg,
                                    text: SumutColors.emeraldText,
                                    border: SumutColors.emeraldBorder,
                                  )
                                : const StatusBadgeStyle(
                                    bg: SumutColors.amberBg,
                                    text: SumutColors.amberText,
                                    border: SumutColors.amberBorder,
                                  ),
                          ),
                        ],
                      ),
                    ),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: filters.map((f) {
                        final active = statusFilter == f;
                        final label = f == 'ALL' ? 'Semua' : '${f[0].toUpperCase()}${f.substring(1)}';
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(label),
                            selected: active,
                            onSelected: (_) {
                              setState(() => statusFilter = f);
                              _loadBookings();
                            },
                            selectedColor: SumutColors.lokale,
                            backgroundColor: SumutColors.lokaleSoft,
                            labelStyle: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: active ? Colors.white : SumutColors.lokale,
                            ),
                            side: BorderSide.none,
                            shape: const StadiumBorder(),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (isLoading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: Center(child: CircularProgressIndicator(color: SumutColors.lokale)),
                    )
                  else if (errorMsg != null)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: SumutColors.roseBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: SumutColors.roseBorder),
                      ),
                      child: Text(errorMsg!, style: const TextStyle(color: SumutColors.roseText, fontSize: 12)),
                    )
                  else if (bookings.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(28),
                      decoration: BoxDecoration(
                        color: SumutColors.lokaleSoft.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: SumutColors.lokaleBorder),
                      ),
                      child: const Column(
                        children: [
                          Text(
                            'Belum ada reservasi pada filter ini.',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: SumutColors.ink),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Pilih pemandu di direktori untuk mulai memesan tur multi-hari.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 11.5, color: SumutColors.muted),
                          ),
                        ],
                      ),
                    )
                  else
                    Column(
                      children: bookings.map((b) => _buildBookingCard(b, role)).toList(),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildBookingCard(BookingRecord b, String role) {
    final st = b.status.toLowerCase();
    final canTouristCancel = role == 'wisatawan' && (st == 'pending' || st == 'confirmed');
    final canTouristReview = role == 'wisatawan' && st == 'completed' && b.reviewId == null;
    final canOperatorManage = role == 'guide' || role == 'admin';
    final isContactsOpen = expandedContacts.contains(b.bookingId);
    final isReviewOpen = expandedReviewForms.contains(b.bookingId);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: SumutColors.lokaleBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: SumutColors.lokaleSoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      b.bookingCode,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: SumutColors.lokale,
                      ),
                    ),
                  ),
                  StatusPill(
                    label: b.status.toUpperCase(),
                    style: StatusBadgeStyle.forBookingStatus(b.status),
                    fontSize: 9.5,
                  ),
                  Text('v${b.version}', style: const TextStyle(fontFamily: 'monospace', fontSize: 10, color: SumutColors.muted)),
                ],
              ),
              Text(
                SumutFormatters.formatIdr(b.totalPriceIdr),
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: SumutColors.lokale,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '${b.guideName} (${b.guideCode})',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: SumutColors.ink),
          ),
          const SizedBox(height: 2),
          Text(
            'Pemesan: ${b.touristName} • Tujuan: ${b.destinationName}',
            style: const TextStyle(fontSize: 11.5, color: SumutColors.muted),
          ),
          const SizedBox(height: 4),
          Text(
            '${SumutFormatters.formatDateId(b.startDate)} – ${SumutFormatters.formatDateId(b.endDate)} (${b.durationDays} Hari • ${b.numberOfGuests} Tamu)',
            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: SumutColors.lokale),
          ),
          if (b.meetingPoint.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text('Kumpul: ${b.meetingPoint}', style: const TextStyle(fontSize: 11, color: SumutColors.muted)),
          ],
          const SizedBox(height: 10),
          // Phone Strip
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: SumutColors.sand.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: SumutColors.lokaleBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'HP Pemandu: ${SumutFormatters.formatDisplayPhone(b.guidePhone)}  •  HP Pemesan: ${SumutFormatters.formatDisplayPhone(b.touristPhone)}',
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 11, color: SumutColors.ink),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (b.guidePhone.isNotEmpty)
                      _SmallPillBtn(
                        label: 'WA Pemandu',
                        bg: SumutColors.emeraldBg,
                        fg: SumutColors.emeraldText,
                        border: SumutColors.emeraldBorder,
                        onTap: () => SumutGoState.openWhatsApp(
                          b.guidePhone,
                          message: 'Halo ${b.guideName}, terkait booking ${b.bookingCode} (${b.startDate}).',
                        ),
                      ),
                    if (b.guidePhone.isNotEmpty)
                      _SmallPillBtn(
                        label: 'Telp Pemandu',
                        bg: Colors.white,
                        fg: SumutColors.ink,
                        border: const Color(0xFFE2E8F0),
                        onTap: () => SumutGoState.openDialer(b.guidePhone),
                      ),
                    if (b.guidePhone.isNotEmpty)
                      _SmallPillBtn(
                        label: 'Salin HP',
                        bg: Colors.white,
                        fg: SumutColors.ink,
                        border: const Color(0xFFE2E8F0),
                        onTap: () => _copyPhone(b.guidePhone),
                      ),
                    if (canOperatorManage && b.touristPhone.isNotEmpty)
                      _SmallPillBtn(
                        label: 'WA Pemesan',
                        bg: SumutColors.skyBg,
                        fg: SumutColors.skyText,
                        border: SumutColors.skyBorder,
                        onTap: () => SumutGoState.openWhatsApp(
                          b.touristPhone,
                          message: 'Halo ${b.touristName}, konfirmasi booking SumutGO ${b.bookingCode}.',
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (b.notes.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text('Catatan: ${b.notes}', style: const TextStyle(fontSize: 11, color: SumutColors.muted)),
          ],
          if (b.cancelReason.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text('Alasan batal: ${b.cancelReason}', style: const TextStyle(fontSize: 11, color: SumutColors.roseText)),
          ],
          if (b.reviewId != null) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: SumutColors.amberBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: SumutColors.amberBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ulasan Anda: ★ ${b.reviewRating ?? 5}/5',
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: SumutColors.amberText),
                  ),
                  Text(b.reviewText, style: const TextStyle(fontSize: 11.5, color: SumutColors.ink)),
                ],
              ),
            ),
          ],
          if (isReviewOpen && canTouristReview)
            _InlineReviewForm(
              bookingId: b.bookingId,
              appState: widget.appState,
              onSubmitted: () {
                expandedReviewForms.remove(b.bookingId);
                _loadBookings();
              },
            ),
          if (isContactsOpen)
            _BookingContactsThread(
              bookingId: b.bookingId,
              appState: widget.appState,
            ),
          const SizedBox(height: 10),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            alignment: WrapAlignment.end,
            children: [
              _SmallPillBtn(
                label: 'Pesan & Kontak (${b.contactCount})',
                bg: SumutColors.lokaleSoft,
                fg: SumutColors.lokale,
                border: SumutColors.lokaleBorder,
                onTap: () {
                  setState(() {
                    if (isContactsOpen) {
                      expandedContacts.remove(b.bookingId);
                    } else {
                      expandedContacts.add(b.bookingId);
                    }
                  });
                },
              ),
              if (canTouristCancel)
                _SmallPillBtn(
                  label: 'Batalkan',
                  bg: SumutColors.roseBg,
                  fg: SumutColors.roseText,
                  border: SumutColors.roseBorder,
                  onTap: () => _cancelBooking(b),
                ),
              if (canOperatorManage && st == 'pending') ...[
                _SmallPillBtn(
                  label: 'Konfirmasi',
                  bg: SumutColors.lokale,
                  fg: Colors.white,
                  border: SumutColors.lokale,
                  onTap: () => _changeStatus(b, 'confirmed'),
                ),
                _SmallPillBtn(
                  label: 'Tolak',
                  bg: SumutColors.roseBg,
                  fg: SumutColors.roseText,
                  border: SumutColors.roseBorder,
                  onTap: () => _cancelBooking(b),
                ),
              ],
              if (canOperatorManage && st == 'confirmed') ...[
                _SmallPillBtn(
                  label: 'Mulai Tur',
                  bg: const Color(0xFF4F46E5),
                  fg: Colors.white,
                  border: const Color(0xFF4F46E5),
                  onTap: () => _changeStatus(b, 'ongoing'),
                ),
                _SmallPillBtn(
                  label: 'Batalkan',
                  bg: SumutColors.roseBg,
                  fg: SumutColors.roseText,
                  border: SumutColors.roseBorder,
                  onTap: () => _cancelBooking(b),
                ),
              ],
              if (canOperatorManage && st == 'ongoing')
                _SmallPillBtn(
                  label: 'Selesaikan Tur',
                  bg: const Color(0xFF059669),
                  fg: Colors.white,
                  border: const Color(0xFF059669),
                  onTap: () => _changeStatus(b, 'completed'),
                ),
              if (canTouristReview)
                _SmallPillBtn(
                  label: '★ Beri Ulasan',
                  bg: SumutColors.amberBg,
                  fg: SumutColors.amberText,
                  border: SumutColors.amberBorder,
                  onTap: () {
                    setState(() {
                      if (isReviewOpen) {
                        expandedReviewForms.remove(b.bookingId);
                      } else {
                        expandedReviewForms.add(b.bookingId);
                      }
                    });
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BookingContactsThread extends StatefulWidget {
  final int bookingId;
  final SumutGoState appState;

  const _BookingContactsThread({required this.bookingId, required this.appState});

  @override
  State<_BookingContactsThread> createState() => _BookingContactsThreadState();
}

class _BookingContactsThreadState extends State<_BookingContactsThread> {
  bool loading = true;
  bool sending = false;
  List<BookingContact> items = [];
  String channel = 'whatsapp';
  late final TextEditingController phoneCtrl;
  final TextEditingController msgCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final ph = SumutFormatters.formatDisplayPhone(widget.appState.currentUser?.phoneNumber);
    phoneCtrl = TextEditingController(text: ph == '-' ? '' : ph);
    _load();
  }

  @override
  void dispose() {
    phoneCtrl.dispose();
    msgCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    try {
      final rows = await widget.appState.fetchBookingContacts(bookingId: widget.bookingId);
      if (!mounted) return;
      setState(() {
        items = rows;
        loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _send() async {
    final msg = msgCtrl.text.trim();
    if (msg.length < 3) {
      showSumutToast(context, 'Pesan minimal 3 karakter.', tone: 'error');
      return;
    }
    setState(() => sending = true);
    try {
      await widget.appState.createBookingContact(
        bookingId: widget.bookingId,
        preferredChannel: channel,
        contactPhone: phoneCtrl.text.trim(),
        inquiryMessage: msg,
      );
      if (!mounted) return;
      msgCtrl.clear();
      setState(() => sending = false);
      showSumutToast(context, 'Pesan kontak berhasil dikirim!');
      await _load();
    } catch (e) {
      if (!mounted) return;
      setState(() => sending = false);
      showSumutToast(context, e.toString(), tone: 'error');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: SumutColors.lokaleSoft.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: SumutColors.lokaleBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Riwayat Kontak & Pesan Booking',
            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: SumutColors.ink),
          ),
          const SizedBox(height: 8),
          if (loading)
            const Text('Memuat riwayat pesan...', style: TextStyle(fontSize: 11, color: SumutColors.muted))
          else if (items.isEmpty)
            const Text(
              'Belum ada pesan komunikasi untuk booking ini.',
              style: TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: SumutColors.muted),
            )
          else
            Column(
              children: items.map((c) {
                return Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: SumutColors.lokaleBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        children: [
                          Text(
                            c.senderRole.toUpperCase(),
                            style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: SumutColors.lokale),
                          ),
                          Text(
                            c.preferredChannel.toUpperCase(),
                            style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: SumutColors.muted),
                          ),
                          Text(
                            c.confirmationStatus.toUpperCase(),
                            style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: SumutColors.emeraldText),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(c.inquiryMessage, style: const TextStyle(fontSize: 11.5, color: SumutColors.ink)),
                      if (c.adminNote != null && c.adminNote!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            'Catatan Admin: ${c.adminNote}',
                            style: const TextStyle(fontSize: 10.5, color: SumutColors.emeraldText),
                          ),
                        ),
                    ],
                  ),
                );
              }).toList(),
            ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: channel,
                  decoration: const InputDecoration(labelText: 'Saluran'),
                  items: const [
                    DropdownMenuItem(value: 'whatsapp', child: Text('WhatsApp', style: TextStyle(fontSize: 11.5))),
                    DropdownMenuItem(value: 'phone', child: Text('Telepon', style: TextStyle(fontSize: 11.5))),
                    DropdownMenuItem(value: 'email', child: Text('Email', style: TextStyle(fontSize: 11.5))),
                  ],
                  onChanged: (v) => setState(() => channel = v ?? 'whatsapp'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: phoneCtrl,
                  decoration: const InputDecoration(labelText: 'No. HP', hintText: '081234567890'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: msgCtrl,
            maxLines: 2,
            decoration: const InputDecoration(
              hintText: 'Kirim pesan ke pemandu/pemboking atau catatan untuk admin...',
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton(
              onPressed: sending ? null : _send,
              child: Text(sending ? 'Mengirim...' : 'Kirim Pesan Kontak', style: const TextStyle(fontSize: 11.5)),
            ),
          ),
        ],
      ),
    );
  }
}

class _InlineReviewForm extends StatefulWidget {
  final int bookingId;
  final SumutGoState appState;
  final VoidCallback onSubmitted;

  const _InlineReviewForm({
    required this.bookingId,
    required this.appState,
    required this.onSubmitted,
  });

  @override
  State<_InlineReviewForm> createState() => _InlineReviewFormState();
}

class _InlineReviewFormState extends State<_InlineReviewForm> {
  int rating = 5;
  final TextEditingController textCtrl = TextEditingController();
  bool submitting = false;

  @override
  void dispose() {
    textCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final txt = textCtrl.text.trim();
    if (txt.length < 5) {
      showSumutToast(context, 'Ulasan minimal 5 karakter.', tone: 'error');
      return;
    }
    setState(() => submitting = true);
    try {
      await widget.appState.submitReview(
        bookingId: widget.bookingId,
        rating: rating,
        reviewText: txt,
      );
      if (!mounted) return;
      showSumutToast(context, 'Terima kasih! Ulasan Anda berhasil disimpan.');
      widget.onSubmitted();
    } catch (e) {
      if (!mounted) return;
      setState(() => submitting = false);
      showSumutToast(context, e.toString(), tone: 'error');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: SumutColors.lokaleSoft.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: SumutColors.lokaleBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Beri Rating & Ulasan',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: SumutColors.ink),
              ),
              DropdownButton<int>(
                value: rating,
                items: [5, 4, 3, 2, 1]
                    .map((r) => DropdownMenuItem(value: r, child: Text('★ $r', style: const TextStyle(fontSize: 12))))
                    .toList(),
                onChanged: (v) => setState(() => rating = v ?? 5),
              ),
            ],
          ),
          TextField(
            controller: textCtrl,
            maxLines: 2,
            decoration: const InputDecoration(
              hintText: 'Ceritakan pengalaman perjalanan Anda (min. 5 karakter)...',
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton(
              onPressed: submitting ? null : _submit,
              child: Text(submitting ? 'Menyimpan...' : 'Kirim Ulasan', style: const TextStyle(fontSize: 11.5)),
            ),
          ),
        ],
      ),
    );
  }
}

class _SmallPillBtn extends StatelessWidget {
  final String label;
  final Color bg;
  final Color fg;
  final Color border;
  final VoidCallback onTap;

  const _SmallPillBtn({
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
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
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
