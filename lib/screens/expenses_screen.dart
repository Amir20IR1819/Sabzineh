
import 'package:flutter/material.dart';

import '../data/database.dart';

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  final AppDatabase _db = AppDatabase.instance;
  final TextEditingController _searchController = TextEditingController();

  List<Map<String, dynamic>> _expenses = [];
  int _todayTotal = 0;
  int _monthTotal = 0;
  bool _loading = true;
  String _selectedCategory = 'همه';

  static const List<String> _categories = [
    'اجاره',
    'حقوق',
    'برق',
    'آب',
    'گاز',
    'اینترنت و تلفن',
    'حمل‌ونقل',
    'تعمیرات',
    'خرید لوازم',
    'مالیات',
    'بسته‌بندی',
    'سایر',
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
    _searchController.addListener(_loadExpenses);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() => _loading = true);

    try {
      final today = await _db.getExpensesTotalToday();
      final month = await _db.getExpensesTotalThisMonth();

      if (!mounted) return;
      setState(() {
        _todayTotal = today;
        _monthTotal = month;
      });

      await _loadExpenses();
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      _showMessage('خطا در دریافت اطلاعات هزینه‌ها');
    }
  }

  Future<void> _loadExpenses() async {
    try {
      final result = await _db.getExpenses(
        search: _searchController.text,
        category: _selectedCategory == 'همه' ? null : _selectedCategory,
      );

      if (!mounted) return;
      setState(() {
        _expenses = result;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      _showMessage('خطا در بارگذاری لیست هزینه‌ها');
    }
  }

  Future<void> _openExpenseForm({Map<String, dynamic>? expense}) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => ExpenseFormDialog(expense: expense),
    );

    if (result == null) return;

    try {
      if (expense == null) {
        await _db.insertExpense(result);
      } else {
        await _db.updateExpense(expense['id'] as int, result);
      }

      await _loadData();
      if (!mounted) return;
      _showMessage(expense == null ? 'هزینه ثبت شد' : 'هزینه ویرایش شد');
    } catch (e) {
      if (!mounted) return;
      _showMessage('ثبت هزینه ناموفق بود: $e');
    }
  }

  Future<void> _deleteExpense(Map<String, dynamic> expense) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('حذف هزینه'),
        content: Text('هزینه «${expense['title']}» حذف شود؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('انصراف'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await _db.deleteExpense(expense['id'] as int);
      await _loadData();
      if (!mounted) return;
      _showMessage('هزینه حذف شد');
    } catch (e) {
      if (!mounted) return;
      _showMessage('حذف هزینه ناموفق بود');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  String _money(int amount) => _formatNumber(amount) + ' تومان';

  String _formatNumber(num number) {
    final value = number.toInt().toString();
    final buffer = StringBuffer();
    for (int i = 0; i < value.length; i++) {
      buffer.write(value[i]);
      final remaining = value.length - i - 1;
      if (remaining > 0 && remaining % 3 == 0) {
        buffer.write(',');
      }
    }
    return _toPersianDigits(buffer.toString());
  }

  String _toPersianDigits(String input) {
    const english = '0123456789';
    const persian = '۰۱۲۳۴۵۶۷۸۹';
    var result = input;
    for (var i = 0; i < 10; i++) {
      result = result.replaceAll(english[i], persian[i]);
    }
    return result;
  }

  String _formatDate(String? value) {
    if (value == null || value.isEmpty) return 'بدون تاریخ';
    try {
      final date = DateTime.parse(value);
      return '${_toPersianDigits(date.year.toString())}/'
          '${_toPersianDigits(date.month.toString().padLeft(2, '0'))}/'
          '${_toPersianDigits(date.day.toString().padLeft(2, '0'))}';
    } catch (_) {
      return value;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('مدیریت هزینه‌ها'),
          actions: [
            IconButton(
              onPressed: _loadData,
              tooltip: 'بروزرسانی',
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _openExpenseForm(),
          icon: const Icon(Icons.add),
          label: const Text('ثبت هزینه'),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _loadData,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
                  children: [
                    _buildSummary(),
                    const SizedBox(height: 16),
                    _buildSearch(),
                    const SizedBox(height: 12),
                    _buildCategoryFilter(),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'فهرست هزینه‌ها',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 17,
                          ),
                        ),
                        Text(
                          '${_toPersianDigits(_expenses.length.toString())} مورد',
                          style: TextStyle(color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (_expenses.isEmpty)
                      _buildEmptyState()
                    else
                      ..._expenses.map(_buildExpenseCard),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildSummary() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 420;

        return compact
            ? Column(
                children: [
                  _summaryCard(
                    'هزینه امروز',
                    _money(_todayTotal),
                    Icons.today,
                    Colors.blue,
                  ),
                  const SizedBox(height: 8),
                  _summaryCard(
                    'هزینه ماه جاری',
                    _money(_monthTotal),
                    Icons.calendar_month,
                    Colors.deepOrange,
                  ),
                ],
              )
            : Row(
                children: [
                  Expanded(
                    child: _summaryCard(
                      'هزینه امروز',
                      _money(_todayTotal),
                      Icons.today,
                      Colors.blue,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _summaryCard(
                      'هزینه ماه جاری',
                      _money(_monthTotal),
                      Icons.calendar_month,
                      Colors.deepOrange,
                    ),
                  ),
                ],
              );
      },
    );
  }

  Widget _summaryCard(
    String title,
    String amount,
    IconData icon,
    Color color,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.12),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(color: Colors.grey.shade700)),
                  const SizedBox(height: 5),
                  Text(
                    amount,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: color,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearch() {
    return TextField(
      controller: _searchController,
      decoration: InputDecoration(
        hintText: 'جستجوی عنوان یا توضیحات...',
        prefixIcon: const Icon(Icons.search),
        suffixIcon: _searchController.text.isEmpty
            ? null
            : IconButton(
                onPressed: () => _searchController.clear(),
                icon: const Icon(Icons.clear),
              ),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }

  Widget _buildCategoryFilter() {
    return SizedBox(
      height: 42,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          'همه',
          ..._categories,
        ].map((category) {
          final selected = _selectedCategory == category;
          return Padding(
            padding: const EdgeInsets.only(left: 8),
            child: FilterChip(
              label: Text(category),
              selected: selected,
              onSelected: (_) {
                setState(() => _selectedCategory = category);
                _loadExpenses();
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildExpenseCard(Map<String, dynamic> expense) {
    final category = expense['category']?.toString() ?? 'سایر';
    final date = _formatDate(expense['expenseDate']?.toString());
    final amount = (expense['amount'] as num?)?.toInt() ?? 0;
    final description = expense['description']?.toString() ?? '';

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        leading: CircleAvatar(
          backgroundColor: Colors.red.withValues(alpha: 0.1),
          child: const Icon(Icons.money_off, color: Colors.red),
        ),
        title: Text(
          expense['title']?.toString() ?? '',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$category • $date'),
              if (description.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(description),
              ],
            ],
          ),
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'edit') {
              _openExpenseForm(expense: expense);
            } else if (value == 'delete') {
              _deleteExpense(expense);
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(
              value: 'edit',
              child: Row(
                children: [
                  Icon(Icons.edit_outlined),
                  SizedBox(width: 8),
                  Text('ویرایش'),
                ],
              ),
            ),
            PopupMenuItem(
              value: 'delete',
              child: Row(
                children: [
                  Icon(Icons.delete_outline, color: Colors.red),
                  SizedBox(width: 8),
                  Text('حذف', style: TextStyle(color: Colors.red)),
                ],
              ),
            ),
          ],
          child: SizedBox(
            width: 110,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  _money(amount),
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                const Icon(Icons.more_horiz, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            Icon(Icons.receipt_long_outlined,
                size: 60, color: Colors.grey.shade400),
            const SizedBox(height: 12),
            const Text(
              'هزینه‌ای پیدا نشد',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              'برای شروع، هزینه جدید ثبت کن.',
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================
// EXPENSE FORM
// =============================================================

class ExpenseFormDialog extends StatefulWidget {
  final Map<String, dynamic>? expense;

  const ExpenseFormDialog({super.key, this.expense});

  @override
  State<ExpenseFormDialog> createState() => _ExpenseFormDialogState();
}

class _ExpenseFormDialogState extends State<ExpenseFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();

  String _category = 'سایر';
  DateTime _date = DateTime.now();
  bool _saving = false;

  static const List<String> _categories = [
    'اجاره',
    'حقوق',
    'برق',
    'آب',
    'گاز',
    'اینترنت و تلفن',
    'حمل‌ونقل',
    'تعمیرات',
    'خرید لوازم',
    'مالیات',
    'بسته‌بندی',
    'سایر',
  ];

  @override
  void initState() {
    super.initState();

    final expense = widget.expense;
    if (expense != null) {
      _titleController.text = expense['title']?.toString() ?? '';
      _amountController.text =
          (expense['amount'] as num?)?.toString() ?? '';
      _descriptionController.text =
          expense['description']?.toString() ?? '';
      _category = expense['category']?.toString() ?? 'سایر';

      try {
        _date = DateTime.parse(expense['expenseDate'].toString());
      } catch (_) {
        _date = DateTime.now();
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  String _englishDigits(String input) {
    const persian = '۰۱۲۳۴۵۶۷۸۹';
    const arabic = '٠١٢٣٤٥٦٧٨٩';
    var result = input;

    for (var i = 0; i < 10; i++) {
      result = result.replaceAll(persian[i], '$i');
      result = result.replaceAll(arabic[i], '$i');
    }

    return result.replaceAll(',', '').replaceAll('٬', '').trim();
  }

  String _formatDate(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'انتخاب تاریخ هزینه',
      cancelText: 'انصراف',
      confirmText: 'تأیید',
    );

    if (picked != null && mounted) {
      setState(() => _date = picked);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final amount = int.tryParse(_englishDigits(_amountController.text));
    if (amount == null || amount <= 0) return;

    setState(() => _saving = true);

    final now = DateTime.now().toIso8601String();

    final result = <String, dynamic>{
      'title': _titleController.text.trim(),
      'category': _category,
      'amount': amount,
      'expenseDate': _formatDate(_date),
      'description': _descriptionController.text.trim(),
      'createdAt': widget.expense?['createdAt'] ?? now,
    };

    if (mounted) {
      Navigator.of(context).pop(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.expense != null;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: AlertDialog(
        title: Text(isEdit ? 'ویرایش هزینه' : 'ثبت هزینه جدید'),
        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: _titleController,
                    autofocus: true,
                    decoration: const InputDecoration(
                      labelText: 'عنوان هزینه',
                      hintText: 'مثلاً قبض برق',
                      prefixIcon: Icon(Icons.edit_note),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'عنوان هزینه را وارد کن';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _amountController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'مبلغ (تومان)',
                      hintText: 'مثلاً ۵۰۰۰۰۰',
                      prefixIcon: Icon(Icons.payments_outlined),
                    ),
                    validator: (value) {
                      final amount = int.tryParse(_englishDigits(value ?? ''));
                      if (amount == null || amount <= 0) {
                        return 'مبلغ معتبر وارد کن';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _category,
                    decoration: const InputDecoration(
                      labelText: 'دسته‌بندی',
                      prefixIcon: Icon(Icons.category_outlined),
                    ),
                    items: _categories
                        .map((category) => DropdownMenuItem(
                              value: category,
                              child: Text(category),
                            ))
                        .toList(),
                    onChanged: (value) {
                      if (value != null) setState(() => _category = value);
                    },
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: _pickDate,
                    borderRadius: BorderRadius.circular(12),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'تاریخ هزینه',
                        prefixIcon: Icon(Icons.calendar_today),
                      ),
                      child: Text(_formatDate(_date)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _descriptionController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'توضیحات (اختیاری)',
                      hintText: 'جزئیات بیشتر هزینه...',
                      prefixIcon: Icon(Icons.notes),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => Navigator.pop(context),
            child: const Text('انصراف'),
          ),
          FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: _saving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save),
            label: Text(isEdit ? 'ذخیره تغییرات' : 'ثبت هزینه'),
          ),
        ],
      ),
    );
  }
}
