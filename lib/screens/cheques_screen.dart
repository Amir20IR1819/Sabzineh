
import 'package:flutter/material.dart';
import '../data/cheque_repository.dart';

class ChequesScreen extends StatefulWidget {
  const ChequesScreen({super.key});

  @override
  State<ChequesScreen> createState() => _ChequesScreenState();
}

class _ChequesScreenState extends State<ChequesScreen> {
  final _repository = ChequeRepository.instance;
  final _searchController = TextEditingController();

  List<Map<String, dynamic>> _cheques = [];
  Map<String, int> _summary = {
    ChequeRepository.pending: 0,
    ChequeRepository.cleared: 0,
    ChequeRepository.returned: 0,
  };

  String _filter = '';
  bool _loading = true;
  int _requestToken = 0;

  // جلوگیری از تغییر وضعیت تکراری یک چک
  final Set<int> _changingChequeIds = {};

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // =========================================================
  // LOAD DATA
  // =========================================================

  Future<void> _loadData() async {
    await _applyFilter(_filter, showLoading: true);
  }

  Future<void> _applyFilter(
    String status, {
    bool showLoading = true,
  }) async {
    if (!mounted) return;

    final token = ++_requestToken;

    setState(() {
      _filter = status;
      if (showLoading) _loading = true;
    });

    try {
      final results = await Future.wait([
        _repository.getCheques(
          search: _searchController.text.trim(),
          status: status.isEmpty ? null : status,
        ),
        _repository.getChequeSummary(),
      ]);

      if (!mounted || token != _requestToken) return;

      setState(() {
        _cheques = results[0] as List<Map<String, dynamic>>;
        _summary = results[1] as Map<String, int>;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || token != _requestToken) return;

      setState(() => _loading = false);
      _message('خطا در دریافت اطلاعات چک‌ها.');
    }
  }

  Future<void> _refresh() async {
    await _applyFilter(_filter, showLoading: false);
  }

  void _message(String text) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  // =========================================================
  // FORMATTERS
  // =========================================================

  String _money(dynamic value) {
    final amount = (value as num?)?.toInt() ?? 0;
    final digits = amount.toString();
    final buffer = StringBuffer();

    for (int i = 0; i < digits.length; i++) {
      buffer.write(digits[i]);
      final remaining = digits.length - i - 1;

      if (remaining > 0 && remaining % 3 == 0) {
        buffer.write(',');
      }
    }

    return buffer.toString();
  }

  String _date(dynamic value) {
    if (value == null || value.toString().isEmpty) {
      return 'بدون سررسید';
    }

    final text = value.toString();

    if (text.length >= 10) {
      return text.substring(0, 10);
    }

    return text;
  }

  bool _isOverdue(Map<String, dynamic> cheque) {
    final status = cheque['chequeStatus']?.toString() ??
        ChequeRepository.pending;

    if (status != ChequeRepository.pending) return false;

    final due = cheque['dueDate']?.toString();

    if (due == null || due.length < 10) return false;

    final dueDate = DateTime.tryParse(due.substring(0, 10));

    if (dueDate == null) return false;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return dueDate.isBefore(today);
  }

  // =========================================================
  // STATUS HELPERS
  // =========================================================

  String _statusLabel(String status) {
    switch (status) {
      case ChequeRepository.pending:
        return 'در انتظار';
      case ChequeRepository.cleared:
        return 'وصول‌شده';
      case ChequeRepository.returned:
        return 'برگشتی';
      default:
        return 'نامشخص';
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case ChequeRepository.pending:
        return Colors.orange;
      case ChequeRepository.cleared:
        return Colors.green;
      case ChequeRepository.returned:
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  // =========================================================
  // CHANGE CHEQUE STATUS
  // =========================================================

  Future<void> _changeStatus(Map<String, dynamic> cheque) async {
    final transactionId = (cheque['id'] as num?)?.toInt();

    if (transactionId == null ||
        _changingChequeIds.contains(transactionId)) {
      return;
    }

    String selectedStatus =
        cheque['chequeStatus']?.toString() ?? ChequeRepository.pending;

    final noteController = TextEditingController(
      text: cheque['chequeStatusNote']?.toString() ?? '',
    );

    Map<String, String>? result;

    try {
      result = await showDialog<Map<String, String>>(
        context: context,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                title: const Text('تغییر وضعیت چک'),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DropdownButtonFormField<String>(
                          value: selectedStatus,
                          decoration: const InputDecoration(
                            labelText: 'وضعیت چک',
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: ChequeRepository.pending,
                              child: Text('در انتظار'),
                            ),
                            DropdownMenuItem(
                              value: ChequeRepository.cleared,
                              child: Text('وصول‌شده'),
                            ),
                            DropdownMenuItem(
                              value: ChequeRepository.returned,
                              child: Text('برگشتی'),
                            ),
                          ],
                          onChanged: (value) {
                            if (value == null) return;

                            setDialogState(() {
                              selectedStatus = value;
                            });
                          },
                        ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: noteController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'توضیحات',
                          hintText: 'توضیح تغییر وضعیت (اختیاری)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text('لغو'),
                  ),
                  FilledButton(
                    onPressed: () {
                      Navigator.pop(dialogContext, {
                        'status': selectedStatus,
                        'note': noteController.text.trim(),
                      });
                    },
                    child: const Text('ثبت'),
                  ),
                ],
              );
            },
          );
        },
      );
    } finally {
      noteController.dispose();
    }

    if (result == null || !mounted) return;

    if (result['status'] == cheque['chequeStatus'] &&
        (result['note'] ?? '') ==
            (cheque['chequeStatusNote']?.toString() ?? '')) {
      return;
    }

    setState(() {
      _changingChequeIds.add(transactionId);
    });

    try {
      await _repository.updateChequeStatus(
        transactionId: transactionId,
        status: result['status']!,
        note: result['note'] ?? '',
      );

      if (!mounted) return;

      _message('وضعیت چک به‌روزرسانی شد.');
    } catch (e) {
      if (!mounted) return;
      _message('خطا در تغییر وضعیت چک: $e');
    } finally {
      if (mounted) {
        setState(() {
          _changingChequeIds.remove(transactionId);
        });
      }
    }

    // پس از تغییر، فهرست و جمع مبلغ‌ها مجدداً دریافت شوند.
    if (mounted) {
      await _applyFilter(_filter, showLoading: false);
    }
  }

  // =========================================================
  // SUMMARY CARDS
  // =========================================================

  Widget _summaryCard(
    String title,
    int amount,
    Color color,
    IconData icon,
  ) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Icon(icon, color: color, size: 25),
              const SizedBox(height: 8),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 5),
              FittedBox(
                child: Text(
                  '${_money(amount)} تومان',
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _filterChip(String title, String value) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: ChoiceChip(
        label: Text(title),
        selected: _filter == value,
        onSelected: (selected) {
          if (selected) _applyFilter(value);
        },
      ),
    );
  }

  // =========================================================
  // CHEQUE CARD
  // =========================================================

  Widget _chequeCard(Map<String, dynamic> cheque) {
    final status =
        cheque['chequeStatus']?.toString() ?? ChequeRepository.pending;

    final overdue = _isOverdue(cheque);
    final color = overdue ? Colors.red : _statusColor(status);

    final supplierName =
        cheque['supplierName']?.toString() ?? 'تأمین‌کننده';

    final chequeNumber = cheque['chequeNumber']?.toString();
    final bank = cheque['chequeBank']?.toString();
    final note = cheque['chequeStatusNote']?.toString() ?? '';

    final amount = (cheque['amount'] as num?)?.toInt() ?? 0;
    final transactionId = (cheque['id'] as num?)?.toInt();

    final isChanging = transactionId != null &&
        _changingChequeIds.contains(transactionId);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    supplierName,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: color.withAlpha(28),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    overdue ? 'سررسید گذشته' : _statusLabel(status),
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '${_money(amount)} تومان',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: Colors.green,
              ),
            ),
            const SizedBox(height: 8),
            _infoRow(
              'شماره چک',
              chequeNumber?.isNotEmpty == true
                  ? chequeNumber!
                  : 'ثبت نشده',
            ),
            _infoRow(
              'بانک',
              bank?.isNotEmpty == true ? bank! : 'ثبت نشده',
            ),
            _infoRow('سررسید', _date(cheque['dueDate'])),
            if (note.isNotEmpty) _infoRow('توضیحات', note),
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: OutlinedButton.icon(
                onPressed: isChanging ? null : () => _changeStatus(cheque),
                icon: isChanging
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.edit_outlined),
                label: Text(isChanging ? 'در حال ثبت...' : 'تغییر وضعیت'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 85,
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.grey,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // BUILD
  // =========================================================

  @override
  Widget build(BuildContext context) {
    final pending = _summary[ChequeRepository.pending] ?? 0;
    final cleared = _summary[ChequeRepository.cleared] ?? 0;
    final returned = _summary[ChequeRepository.returned] ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('مدیریت چک‌ها'),
        actions: [
          IconButton(
            onPressed: _loading ? null : _loadData,
            icon: const Icon(Icons.refresh),
            tooltip: 'بروزرسانی',
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchController,
              textDirection: TextDirection.rtl,
              onSubmitted: (_) => _applyFilter(_filter),
              decoration: InputDecoration(
                hintText: 'جستجوی شماره چک، بانک یا توضیحات',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  onPressed: () {
                    if (_searchController.text.isEmpty) return;
                    _searchController.clear();
                    _applyFilter(_filter);
                  },
                  icon: const Icon(Icons.clear),
                ),
                border: const OutlineInputBorder(),
              ),
            ),
          ),
          Row(
            children: [
              _summaryCard(
                'در انتظار',
                pending,
                Colors.orange,
                Icons.pending_actions,
              ),
              _summaryCard(
                'وصول‌شده',
                cleared,
                Colors.green,
                Icons.check_circle_outline,
              ),
              _summaryCard(
                'برگشتی',
                returned,
                Colors.red,
                Icons.error_outline,
              ),
            ],
          ),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                _filterChip('همه', ''),
                _filterChip('در انتظار', ChequeRepository.pending),
                _filterChip('وصول‌شده', ChequeRepository.cleared),
                _filterChip('برگشتی', ChequeRepository.returned),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(),
                  )
                : _cheques.isEmpty
                    ? RefreshIndicator(
                        onRefresh: _refresh,
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: const [
                            SizedBox(height: 150),
                            Center(child: Text('چکی یافت نشد.')),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _refresh,
                        child: ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          itemCount: _cheques.length,
                          itemBuilder: (context, index) {
                            return _chequeCard(_cheques[index]);
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
