
import 'package:flutter/material.dart';

import 'screens/dashboard_screen.dart';
import 'screens/products_screen.dart';
import 'screens/checkout_screen.dart';
import 'screens/sales_history_screen.dart';
import 'screens/reports_screen.dart';
import 'screens/customers_screen.dart';
import 'screens/debt_alerts_screen.dart';
import 'screens/stock_alerts_screen.dart';
import 'screens/expenses_screen.dart';
import 'screens/suppliers_screen.dart';
import 'screens/supplier_payments_screen.dart';
import 'screens/purchases_screen.dart';
import 'screens/cheques_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SabzinehApp());
}

class SabzinehApp extends StatelessWidget {
  const SabzinehApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'سبزینه',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF16834A),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF5F7F4),
        appBarTheme: const AppBarTheme(
          centerTitle: true,
          backgroundColor: Color(0xFF16834A),
          foregroundColor: Colors.white,
        ),
        cardTheme: CardThemeData(
          elevation: 1,
          margin: const EdgeInsets.all(6),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      home: const MainShell(),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;

  final List<Widget> _pages = const [
    DashboardScreen(),
    ProductsScreen(),
    CheckoutScreen(),
    SalesHistoryScreen(),
    MoreScreen(),
  ];

  final List<NavigationDestination> _destinations = const [
    NavigationDestination(
      icon: Icon(Icons.dashboard_outlined),
      selectedIcon: Icon(Icons.dashboard),
      label: 'خانه',
    ),
    NavigationDestination(
      icon: Icon(Icons.inventory_2_outlined),
      selectedIcon: Icon(Icons.inventory_2),
      label: 'کالاها',
    ),
    NavigationDestination(
      icon: Icon(Icons.point_of_sale_outlined),
      selectedIcon: Icon(Icons.point_of_sale),
      label: 'صندوق',
    ),
    NavigationDestination(
      icon: Icon(Icons.receipt_long_outlined),
      selectedIcon: Icon(Icons.receipt_long),
      label: 'فروش‌ها',
    ),
    NavigationDestination(
      icon: Icon(Icons.menu),
      selectedIcon: Icon(Icons.menu_open),
      label: 'بیشتر',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 800;

        if (isDesktop) {
          return Scaffold(
            body: Row(
              children: [
                NavigationRail(
                  extended: constraints.maxWidth >= 1100,
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (index) {
                    setState(() => _selectedIndex = index);
                  },
                  destinations: _destinations.map((destination) {
                    return NavigationRailDestination(
                      icon: destination.icon,
                      selectedIcon: destination.selectedIcon,
                      label: Text(destination.label),
                    );
                  }).toList(),
                  leading: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Column(
                      children: [
                        Icon(
                          Icons.eco,
                          size: 36,
                          color: Color(0xFF16834A),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'سبزینه',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const VerticalDivider(width: 1),
                Expanded(
                  child: IndexedStack(
                    index: _selectedIndex,
                    children: _pages,
                  ),
                ),
              ],
            ),
          );
        }

        return Scaffold(
          body: IndexedStack(
            index: _selectedIndex,
            children: _pages,
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (index) {
              setState(() => _selectedIndex = index);
            },
            destinations: _destinations,
          ),
        );
      },
    );
  }
}

// =============================================================
// MORE / MANAGEMENT HUB
// =============================================================

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  void _openPage(BuildContext context, Widget page) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => page),
    );
  }

  @override
  Widget build(BuildContext context) {
    const modules = <_MoreModule>[
      _MoreModule(
        title: 'ثبت فاکتور خرید',
        description: 'ثبت خرید جدید و افزایش موجودی کالاها',
        icon: Icons.add_shopping_cart_outlined,
        color: Color(0xFF16834A),
        pageType: 'purchases',
      ),
      _MoreModule(
        title: 'گزارش‌های فروش',
        description: 'بررسی فروش، پرداخت‌ها و عملکرد فروشگاه',
        icon: Icons.analytics_outlined,
        color: Color(0xFF1976D2),
        pageType: 'reports',
      ),
      _MoreModule(
        title: 'مدیریت مشتریان',
        description: 'ثبت مشتری، اطلاعات تماس و حساب مشتریان',
        icon: Icons.people_outline,
        color: Color(0xFF00897B),
        pageType: 'customers',
      ),
      _MoreModule(
        title: 'هشدار بدهی',
        description: 'بررسی بدهی‌ها و تاریخ سررسید مشتریان',
        icon: Icons.warning_amber_outlined,
        color: Color(0xFFE67E22),
        pageType: 'debts',
      ),
      _MoreModule(
        title: 'هشدار موجودی',
        description: 'کالاهای ناموجود و رو به اتمام',
        icon: Icons.inventory_outlined,
        color: Color(0xFFC62828),
        pageType: 'stock',
      ),
      _MoreModule(
        title: 'مدیریت هزینه‌ها',
        description: 'ثبت و ویرایش هزینه‌های فروشگاه',
        icon: Icons.account_balance_wallet_outlined,
        color: Color(0xFF7B1FA2),
        pageType: 'expenses',
      ),
      _MoreModule(
        title: 'مدیریت تأمین‌کنندگان',
        description: 'ثبت فروشندگان و مشاهده گردش حساب',
        icon: Icons.local_shipping_outlined,
        color: Color(0xFF16834A),
        pageType: 'suppliers',
      ),
      _MoreModule(
        title: 'پرداخت به تأمین‌کنندگان',
        description: 'ثبت پرداخت نقدی و چکی و مشاهده بدهی',
        icon: Icons.payments_outlined,
        color: Color(0xFF00897B),
        pageType: 'supplierPayments',
      ),
      _MoreModule(
        title: 'مدیریت چک‌ها',
        description: 'پیگیری چک‌ها، سررسیدها، وصول و برگشتی',
        icon: Icons.receipt_long,
        color: Color(0xFFAD6500),
        pageType: 'cheques',
      ),
    ];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('امکانات بیشتر'),
        ),
        body: LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 900
                ? 3
                : constraints.maxWidth >= 600
                    ? 2
                    : 1;

            return GridView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: modules.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio:
                    constraints.maxWidth < 600 ? 2.1 : 1.55,
              ),
              itemBuilder: (context, index) {
                final module = modules[index];

                return Card(
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () {
                      switch (module.pageType) {
                        case 'purchases':
                          _openPage(
                            context,
                            const PurchasesScreen(),
                          );
                          break;
                        case 'reports':
                          _openPage(
                            context,
                            const ReportsScreen(),
                          );
                          break;
                        case 'customers':
                          _openPage(
                            context,
                            const CustomersScreen(),
                          );
                          break;
                        case 'debts':
                          _openPage(
                            context,
                            const DebtAlertsScreen(),
                          );
                          break;
                        case 'stock':
                          _openPage(
                            context,
                            const StockAlertsScreen(),
                          );
                          break;
                        case 'expenses':
                          _openPage(
                            context,
                            const ExpensesScreen(),
                          );
                          break;
                        case 'suppliers':
                          _openPage(
                            context,
                            const SuppliersScreen(),
                          );
                          break;
                        case 'supplierPayments':
                          _openPage(
                            context,
                            const SupplierPaymentsScreen(),
                          );
                          break;
                        case 'cheques':
                          _openPage(
                            context,
                            const ChequesScreen(),
                          );
                          break;
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 27,
                            backgroundColor:
                                module.color.withValues(alpha: 0.12),
                            child: Icon(
                              module.icon,
                              color: module.color,
                              size: 27,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              mainAxisAlignment:
                                  MainAxisAlignment.center,
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Text(
                                  module.title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  module.description,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_left),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _MoreModule {
  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final String pageType;

  const _MoreModule({
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    required this.pageType,
  });
}
