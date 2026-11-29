
import 'package:flutter/material.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  static const Color green = Color(0xFF167C52);
  static const Color darkGreen = Color(0xFF105C3E);
  static const Color background = Color(0xFFF4F7F5);

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: background,
        appBar: AppBar(
          backgroundColor: green,
          foregroundColor: Colors.white,
          elevation: 0,
          title: const Row(
            children: [
              Icon(Icons.eco_outlined, size: 28),
              SizedBox(width: 10),
              Text(
                'سبزینه',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 22,
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'اعلان‌ها',
              onPressed: () {},
              icon: const Icon(Icons.notifications_none),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 700;

              return SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'خوش آمدید',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF20382C),
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'مدیریت فروشگاه، ساده و هوشمند',
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 22),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [green, darkGreen],
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'سبزینه',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 15,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'فروشگاهت رو مدیریت کن',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 23,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 12),
                          Text(
                            'کالاها، فروش و موجودی در یک جا',
                            style: TextStyle(
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'دسترسی سریع',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 14),
                    GridView.count(
                      crossAxisCount: wide ? 4 : 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: wide ? 1.3 : 1.1,
                      children: const [
                        _DashboardTile(
                          icon: Icons.inventory_2_outlined,
                          title: 'مدیریت کالا',
                          color: Color(0xFF167C52),
                        ),
                        _DashboardTile(
                          icon: Icons.point_of_sale_outlined,
                          title: 'صندوق فروش',
                          color: Color(0xFF3479C5),
                        ),
                        _DashboardTile(
                          icon: Icons.people_alt_outlined,
                          title: 'مشتریان',
                          color: Color(0xFF9A67B5),
                        ),
                        _DashboardTile(
                          icon: Icons.local_shipping_outlined,
                          title: 'تأمین‌کنندگان',
                          color: Color(0xFFE58A32),
                        ),
                        _DashboardTile(
                          icon: Icons.receipt_long_outlined,
                          title: 'گزارش فروش',
                          color: Color(0xFF498D9D),
                        ),
                        _DashboardTile(
                          icon: Icons.account_balance_wallet_outlined,
                          title: 'هزینه‌ها',
                          color: Color(0xFFD16A62),
                        ),
                        _DashboardTile(
                          icon: Icons.people_outline,
                          title: 'کارمندان',
                          color: Color(0xFF567A62),
                        ),
                        _DashboardTile(
                          icon: Icons.settings_outlined,
                          title: 'تنظیمات',
                          color: Color(0xFF697585),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE4EAE5)),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.lightbulb_outline, color: green),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'اطلاعات فروشگاه در نسخه‌های بعدی در این صفحه نمایش داده خواهد شد.',
                              style: TextStyle(fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _DashboardTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color color;

  const _DashboardTile({
    required this.icon,
    required this.title,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE6ECE7)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}
