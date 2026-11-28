import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/sumutgo_theme.dart';
import 'blur_gate_box.dart';

Future<void> showAdminPortalSheet(BuildContext context, SumutGoState appState) async {
  if (!appState.isAuthenticated || !(appState.currentUser?.isAdmin ?? false)) {
    showSumutToast(context, 'Hanya Admin yang dapat mengakses Portal Admin.', tone: 'error');
    return;
  }

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => _AdminPortalSheet(appState: appState),
  );
}

class _AdminPortalSheet extends StatefulWidget {
  final SumutGoState appState;

  const _AdminPortalSheet({required this.appState});

  @override
  State<_AdminPortalSheet> createState() => _AdminPortalSheetState();
}

class _AdminPortalSheetState extends State<_AdminPortalSheet> {
  String tab = 'users'; // 'users' | 'contacts' | 'bookings' | 'api'
  String statusFilter = 'ALL';
  final TextEditingController searchCtrl = TextEditingController();
  bool loading = false;
  String? errorMsg;

  List<UserAccount> users = [];
  List<BookingContact> contacts = [];
  List<BookingRecord> bookings = [];
  String apiOutput = 'Pilih endpoint di atas untuk menguji RESTful API CodeIgniter 4...';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    if (tab == 'api') return;
    setState(() {
      loading = true;
      errorMsg = null;
    });
    try {
      final q = searchCtrl.text.trim();
      if (tab == 'users') {
        users = await widget.appState.fetchAdminUsers(
          isVerified: statusFilter == 'ALL' ? null : statusFilter,
          q: q,
        );
      } else if (tab == 'contacts') {
        contacts = await widget.appState.fetchBookingContacts(
          confirmationStatus: statusFilter == 'ALL' ? null : statusFilter,
          q: q,
        );
      } else if (tab == 'bookings') {
        final list = await widget.appState.fetchBookings(status: statusFilter);
        if (q.isNotEmpty) {
          final ql = q.toLowerCase();
          bookings = list
              .where((b) => '${b.bookingCode} ${b.touristName} ${b.guideName} ${b.touristPhone} ${b.guidePhone}'
                  .toLowerCase()
                  .contains(ql))
              .toList();
        } else {
          bookings = list;
        }
      }
      if (mounted) setState(() => loading = false);
    } catch (e) {
      if (mounted) {
        setState(() {
          loading = false;
          errorMsg = e.toString();
        });
      }
    }
  }

  Future<void> _runApiTest(String mode) async {
    setState(() => apiOutput = 'Memuat respons API...');
    try {
      Map<String, dynamic> resp;
      if (mode == 'stats') {
        resp = await widget.appState.api.getStats();
      } else if (mode == 'detail') {
        resp = await widget.appState.api.getGuideDetail('TG-001');
      } else {
        resp = await widget.appState.api.listGuides(page: 1, perPage: 5);
      }
      if (!mounted) return;
      const encoder = JsonEncoder.withIndent('  ');
      setState(() => apiOutput = encoder.convert(resp));
    } catch (e) {
      if (!mounted) return;
      setState(() => apiOutput = 'Error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final allGuides = widget.appState.guides;
    final availCount = allGuides.where((g) => g.status == 'Tersedia').length;
    final dutyCount = allGuides.where((g) => g.status == 'Sedang Bertugas').length;
    final bookedCount = allGuides.where((g) => g.status == 'Booked').length;
    final busyGuides = allGuides.where((g) => g.status != 'Tersedia').toList();

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.92,
      minChildSize: 0.6,
      maxChildSize: 0.97,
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
                          'PORTAL ADMIN & KONFIRMASI API V1',
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: SumutColors.amberText),
                        ),
                        Text(
                          'Verifikasi, Booking & Live API',
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: SumutColors.ink),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _loadData,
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
                  // KPI Strip
                  GridView.count(
                    crossAxisCount: 4,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 1.35,
                    children: [
                      _KpiBox('Total', '${allGuides.length}', SumutColors.lokale),
                      _KpiBox('Tersedia', '$availCount', SumutColors.emeraldText),
                      _KpiBox('Bertugas', '$dutyCount', SumutColors.amberText),
                      _KpiBox('Booked', '$bookedCount', SumutColors.roseText),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Tab Switcher
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _AdminTabChip('Verifikasi HP', 'users', tab == 'users', (t) {
                          setState(() {
                            tab = t;
                            statusFilter = 'ALL';
                          });
                          _loadData();
                        }),
                        const SizedBox(width: 6),
                        _AdminTabChip('Kontak & Pesan', 'contacts', tab == 'contacts', (t) {
                          setState(() {
                            tab = t;
                            statusFilter = 'ALL';
                          });
                          _loadData();
                        }),
                        const SizedBox(width: 6),
                        _AdminTabChip('Konfirmasi Booking', 'bookings', tab == 'bookings', (t) {
                          setState(() {
                            tab = t;
                            statusFilter = 'ALL';
                          });
                          _loadData();
                        }),
                        const SizedBox(width: 6),
                        _AdminTabChip('Status Cepat & API', 'api', tab == 'api', (t) {
                          setState(() => tab = t);
                          _runApiTest('v1');
                        }),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (tab != 'api') ...[
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: searchCtrl,
                            decoration: const InputDecoration(
                              hintText: 'Cari nama, kode, email, atau nomor HP...',
                              prefixIcon: Icon(Icons.search_rounded, size: 18),
                            ),
                            onSubmitted: (_) => _loadData(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: _loadData,
                          child: const Text('Cari', style: TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (loading)
                      const Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(child: CircularProgressIndicator(color: SumutColors.lokale)),
                      )
                    else if (errorMsg != null)
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: SumutColors.roseBg,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: SumutColors.roseBorder),
                        ),
                        child: Text(errorMsg!, style: const TextStyle(color: SumutColors.roseText, fontSize: 12)),
                      )
                    else if (tab == 'users')
                      ...users.map((u) => _buildUserCard(u))
                    else if (tab == 'contacts')
                      ...contacts.map((c) => _buildContactCard(c))
                    else
                      ...bookings.map((b) => _buildAdminBookingCard(b)),
                  ] else ...[
                    const Text(
                      'Update Cepat Status Pemandu (Set Tersedia)',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: SumutColors.ink),
                    ),
                    const SizedBox(height: 8),
                    if (busyGuides.isEmpty)
                      const Text('Semua pemandu berstatus Tersedia.', style: TextStyle(fontSize: 12, color: SumutColors.muted))
                    else
                      ...busyGuides.take(10).map((g) => Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: SumutColors.lokaleBorder),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('${g.id} • ${g.name}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                                      Text('${g.status} • ${g.destName}', style: const TextStyle(fontSize: 11, color: SumutColors.muted)),
                                    ],
                                  ),
                                ),
                                OutlinedButton(
                                  onPressed: () async {
                                    await widget.appState.releaseGuideStatus(g.id);
                                    if (!context.mounted) return;
                                    setState(() {});
                                    showSumutToast(context, 'Status ${g.id} diperbarui menjadi Tersedia.');
                                  },
                                  child: const Text('Set Tersedia', style: TextStyle(fontSize: 11)),
                                ),
                              ],
                            ),
                          )),
                    const SizedBox(height: 16),
                    const Text(
                      'Live RESTful API CodeIgniter 4 Tester',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: SumutColors.ink),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        ElevatedButton(
                          onPressed: () => _runApiTest('v1'),
                          child: const Text('GET /api/v1/guides', style: TextStyle(fontSize: 11)),
                        ),
                        OutlinedButton(
                          onPressed: () => _runApiTest('stats'),
                          child: const Text('GET /api/v1/stats', style: TextStyle(fontSize: 11)),
                        ),
                        OutlinedButton(
                          onPressed: () => _runApiTest('detail'),
                          child: const Text('GET /guides/TG-001', style: TextStyle(fontSize: 11)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: SelectableText(
                        apiOutput,
                        style: const TextStyle(fontFamily: 'monospace', fontSize: 10.5, color: Color(0xFFBAE6FD)),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildUserCard(UserAccount u) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: SumutColors.lokaleBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Wrap(
                  spacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(u.fullName, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
                    StatusPill(
                      label: u.role.toUpperCase(),
                      style: const StatusBadgeStyle(bg: SumutColors.lokaleSoft, text: SumutColors.lokale, border: SumutColors.lokaleBorder),
                      fontSize: 9.5,
                    ),
                    StatusPill(
                      label: u.isVerified ? '✓ Terkonfirmasi' : '⏳ Belum Verifikasi',
                      style: u.isVerified
                          ? const StatusBadgeStyle(bg: SumutColors.emeraldBg, text: SumutColors.emeraldText, border: SumutColors.emeraldBorder)
                          : const StatusBadgeStyle(bg: SumutColors.amberBg, text: SumutColors.amberText, border: SumutColors.amberBorder),
                      fontSize: 9.5,
                    ),
                  ],
                ),
              ),
              Text('ID #${u.userId}', style: const TextStyle(fontFamily: 'monospace', fontSize: 10.5, color: SumutColors.muted)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${u.email} • ${SumutFormatters.formatDisplayPhone(u.phoneNumber)}',
            style: const TextStyle(fontSize: 11.5, color: SumutColors.muted),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (u.phoneNumber.isNotEmpty)
                OutlinedButton(
                  onPressed: () => SumutGoState.openWhatsApp(u.phoneNumber),
                  child: const Text('Chat WA', style: TextStyle(fontSize: 11)),
                ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () async {
                  await widget.appState.verifyUser(u.userId, !u.isVerified, null);
                  if (mounted) {
                    showSumutToast(context, 'Status verifikasi ${u.fullName} diperbarui.');
                    _loadData();
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: u.isVerified ? const Color(0xFF64748B) : const Color(0xFF059669),
                ),
                child: Text(
                  u.isVerified ? 'Batalkan Verifikasi' : 'Konfirmasi Pendaftar & HP',
                  style: const TextStyle(fontSize: 11),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildContactCard(BookingContact c) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: SumutColors.lokaleBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('${c.bookingCode} • ${c.confirmationStatus.toUpperCase()}',
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 11.5, fontWeight: FontWeight.w800, color: SumutColors.lokale)),
              Text('#${c.contactId}', style: const TextStyle(fontFamily: 'monospace', fontSize: 10.5, color: SumutColors.muted)),
            ],
          ),
          const SizedBox(height: 4),
          Text('${c.touristName} ↔ ${c.guideName}', style: const TextStyle(fontSize: 11.5, color: SumutColors.muted)),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: SumutColors.lokaleSoft.withValues(alpha: 0.4), borderRadius: BorderRadius.circular(12)),
            child: Text(c.inquiryMessage, style: const TextStyle(fontSize: 12)),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            alignment: WrapAlignment.end,
            children: [
              OutlinedButton(
                onPressed: () async {
                  await widget.appState.confirmContact(c.contactId, 'contacted', null);
                  if (mounted) {
                    showSumutToast(context, 'Kontak ditandai sedang dihubungi.');
                    _loadData();
                  }
                },
                child: const Text('Tandai Dihubungi', style: TextStyle(fontSize: 11)),
              ),
              ElevatedButton(
                onPressed: () async {
                  await widget.appState.confirmContact(c.contactId, 'confirmed', null);
                  if (mounted) {
                    showSumutToast(context, 'Kontak dikonfirmasi.');
                    _loadData();
                  }
                },
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF059669)),
                child: const Text('Konfirmasi', style: TextStyle(fontSize: 11)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAdminBookingCard(BookingRecord b) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: SumutColors.lokaleBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Wrap(
                spacing: 6,
                children: [
                  Text(b.bookingCode, style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w800, color: SumutColors.lokale)),
                  StatusPill(label: b.status.toUpperCase(), style: StatusBadgeStyle.forBookingStatus(b.status), fontSize: 9.5),
                ],
              ),
              Text(SumutFormatters.formatIdr(b.totalPriceIdr), style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 6),
          Text('${b.touristName} • Pemandu: ${b.guideName}', style: const TextStyle(fontSize: 11.5, color: SumutColors.muted)),
          Text('${b.startDate} s.d. ${b.endDate} (${b.durationDays} Hari)', style: const TextStyle(fontSize: 11.5)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            children: [
              if (b.status == 'pending') ...[
                ElevatedButton(
                  onPressed: () async {
                    await widget.appState.updateBookingStatus(bookingId: b.bookingId, status: 'confirmed', version: b.version);
                    if (mounted) _loadData();
                  },
                  child: const Text('Konfirmasi Booking', style: TextStyle(fontSize: 11)),
                ),
                OutlinedButton(
                  onPressed: () async {
                    await widget.appState.updateBookingStatus(
                      bookingId: b.bookingId,
                      status: 'cancelled',
                      version: b.version,
                      cancelReason: 'Dibatalkan oleh Admin',
                    );
                    if (mounted) _loadData();
                  },
                  child: const Text('Batalkan', style: TextStyle(fontSize: 11, color: SumutColors.roseText)),
                ),
              ],
              if (b.status == 'confirmed')
                ElevatedButton(
                  onPressed: () async {
                    await widget.appState.updateBookingStatus(bookingId: b.bookingId, status: 'ongoing', version: b.version);
                    if (mounted) _loadData();
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF4F46E5)),
                  child: const Text('Mulai Tur', style: TextStyle(fontSize: 11)),
                ),
              if (b.status == 'ongoing')
                ElevatedButton(
                  onPressed: () async {
                    await widget.appState.updateBookingStatus(bookingId: b.bookingId, status: 'completed', version: b.version);
                    if (mounted) _loadData();
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF059669)),
                  child: const Text('Selesaikan Tur', style: TextStyle(fontSize: 11)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _KpiBox extends StatelessWidget {
  final String title;
  final String value;
  final Color color;

  const _KpiBox(this.title, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: SumutColors.lokaleSoft.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: SumutColors.lokaleBorder),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: color)),
          Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, color: SumutColors.muted)),
        ],
      ),
    );
  }
}

class _AdminTabChip extends StatelessWidget {
  final String label;
  final String keyName;
  final bool active;
  final ValueChanged<String> onTap;

  const _AdminTabChip(this.label, this.keyName, this.active, this.onTap);

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: active,
      onSelected: (_) => onTap(keyName),
      selectedColor: SumutColors.lokale,
      backgroundColor: SumutColors.lokaleSoft,
      labelStyle: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: active ? Colors.white : SumutColors.lokale),
      side: BorderSide.none,
      shape: const StadiumBorder(),
    );
  }
}
