
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'screens/dashboard_screen.dart';
import 'screens/products_screen.dart';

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
      locale: const Locale('fa'),
      supportedLocales: const [Locale('fa'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF167C52),
        ),
        scaffoldBackgroundColor: const Color(0xFFF4F7F5),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          elevation: 0,
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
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
  int selectedIndex = 0;

  final List<String> titles = [
    'داشبورد',
    'مدیریت کالا',
    'صندوق فروش',
    'مشتریان',
    'تأمین‌کنندگان',
    'گزارش فروش',
    'هزینه‌ها',
    'کارمندان',
    'تنظیمات',
  ];

  final List<IconData> icons = [
    Icons.dashboard_outlined,
    Icons.inventory_2_outlined,
    Icons.point_of_sale_outlined,
    Icons.people_alt_outlined,
    Icons.local_shipping_outlined,
    Icons.receipt_long_outlined,
    Icons.account_balance_wallet_outlined,
    Icons.badge_outlined,
    Icons.settings_outlined,
  ];

  Widget currentPage() {
    if (selectedIndex == 0) {
      return const DashboardScreen();
    }

    if (selectedIndex == 1) {
      return const ProductsScreen();
    }

    return PlaceholderPage(title: titles[selectedIndex], icon: icons[selectedIndex]);
  }

  void navigate(int index) {
    setState(() => selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final desktop = constraints.maxWidth >= 850;

        if (desktop) {
          return Scaffold(
            body: Row(
              children: [
                NavigationRail(
                  selectedIndex: selectedIndex,
                  onDestinationSelected: navigate,
                  extended: constraints.maxWidth >= 1100,
                  backgroundColor: Colors.white,
                  indicatorColor: const Color(0xFFE1F1E8),
                  destinations: List.generate(
                    titles.length,
                    (index) => NavigationRailDestination(
                      icon: Icon(icons[index]),
                      label: Text(titles[index]),
                    ),
                  ),
                ),
                const VerticalDivider(width: 1),
                Expanded(child: currentPage()),
              ],
            ),
          );
        }

        return Scaffold(
          body: currentPage(),
          bottomNavigationBar: NavigationBar(
            selectedIndex: selectedIndex > 4 ? 0 : selectedIndex,
            onDestinationSelected: navigate,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.dashboard_outlined),
                label: 'خانه',
              ),
              NavigationDestination(
                icon: Icon(Icons.inventory_2_outlined),
                label: 'کالاها',
              ),
              NavigationDestination(
                icon: Icon(Icons.point_of_sale_outlined),
                label: 'صندوق',
              ),
              NavigationDestination(
                icon: Icon(Icons.people_alt_outlined),
                label: 'مشتری',
              ),
              NavigationDestination(
                icon: Icon(Icons.menu),
                label: 'بیشتر',
              ),
            ],
          ),
        );
      },
    );
  }
}

class PlaceholderPage extends StatelessWidget {
  final String title;
  final IconData icon;

  const PlaceholderPage({
    super.key,
    required this.title,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 72, color: const Color(0xFF167C52)),
            const SizedBox(height: 18),
            Text(
              title,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text('این بخش در مراحل بعدی تکمیل خواهد شد.'),
          ],
        ),
      ),
    );
  }
}
