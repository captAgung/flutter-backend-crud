import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../services/api.dart';
import '../routes.dart';
import 'notifications_screen.dart';
import 'product_list_screen.dart';
import 'discounts_screen.dart';
// ignore: unused_import
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  final String role;
  const HomeScreen({super.key, this.role = 'customer'});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _role = 'customer';
  String get role => _role;

  @override
  void initState() {
    super.initState();
    _role = widget.role;
    if (_role.isEmpty || _role == 'customer') {
      ApiService.getRole().then((r) {
        if (r != null && mounted) setState(() => _role = r);
      });
    }
  }

  Widget _categoryItem(BuildContext context, {IconData? icon, String? asset, required String label, Color color = Colors.blue}) => SizedBox(
        width: 84,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(18), boxShadow: const [BoxShadow(color: Color.fromRGBO(0, 0, 0, 0.03), blurRadius: 6)]),
              child: asset != null
                  ? Padding(padding: const EdgeInsets.all(10), child: Image.asset(asset, width: 28, height: 28, errorBuilder: (ctx, e, s) => Icon(icon, color: Colors.white, size: 26)))
                  : Icon(icon, color: Colors.white, size: 30),
            ),
            const SizedBox(height: 8),
            Flexible(child: Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF2E3B5A)), textAlign: TextAlign.center))
          ],
        ),
      );

  // removed duplicate getter - role is backed by _role

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FB),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
            // Role-specific content
            if (role == 'admin') ...[_buildAdminPanel(context)]
            else if (role == 'manager') ...[_buildManagerPanel(context)]
            else ...[_buildCustomerPanel(context)],
            // Logout button
            Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: IconButton(
                  tooltip: 'Logout',
                  onPressed: () async {
                    await ApiService.logout();
                    if (!mounted) return;
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Logged out')));
                          Navigator.of(context).pushNamedAndRemoveUntil(Routes.continueAs, (route) => false);
                    });
                  },
                  icon: const Icon(Icons.logout),
                ),
              ),
            ),
            
            ],
          ),
        ),
      ),
      bottomNavigationBar: Container(
        color: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
                  IconButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NotificationsScreen())), icon: const Icon(Icons.notifications_none)),
                IconButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ProductListScreen())), icon: const Icon(Icons.list_alt_outlined)),
            Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [const BoxShadow(color: Color.fromRGBO(0, 0, 0, 0.04), blurRadius: 6)]), child: const Icon(Icons.home, color: Colors.blue)),
            IconButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DiscountsScreen())), icon: const Icon(Icons.percent)),
            IconButton(
              onPressed: () {
                debugPrint('Profile nav button pressed');
                Navigator.of(context).pushNamed('/profile');
              },
              icon: const Icon(Icons.person_outline),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAdminPanel(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Admin Controls', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              TextButton(onPressed: () => Navigator.of(context).pushNamed(Routes.manageUsers), child: const Text('View users'))
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Row(children: [
            Expanded(child: ElevatedButton(onPressed: () => Navigator.of(context).pushNamed(Routes.manageUsers), child: const Text('Manage Users'))),
            const SizedBox(width: 12),
            Expanded(child: ElevatedButton(onPressed: () {}, child: const Text('Site Settings'))),
          ]),
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _buildManagerPanel(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Manager Dashboard', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              TextButton(onPressed: () {}, child: const Text('View orders'))
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Row(children: [
            Expanded(child: ElevatedButton(onPressed: () {}, child: const Text('Orders'))),
            const SizedBox(width: 12),
            Expanded(child: ElevatedButton(onPressed: () {}, child: const Text('Products'))),
          ]),
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _buildCustomerPanel(BuildContext context) {
    // The default UI content for customers (keeps the existing markup)
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
                Row(
                    children: [
                        const CircleAvatar(radius: 22, backgroundColor: Color(0xFF79C3F0), child: Icon(Icons.person, color: Colors.white)),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Good Morning', style: TextStyle(color: Colors.grey, fontSize: 12)),
                            const SizedBox(height: 4),
                            Text('Customer', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF2E3B5A))),
                          ],
                        ),
                      ],
                ),
              Row(
                children: [
                  IconButton(onPressed: () {}, icon: const Icon(Icons.palette_outlined)),
                  Stack(
                    children: [
                      IconButton(onPressed: () {}, icon: const Icon(Icons.shopping_cart_outlined)),
                      Positioned(right: 6, top: 6, child: CircleAvatar(radius: 8, backgroundColor: Colors.red, child: const Text('5', style: TextStyle(fontSize: 10, color: Colors.white))))
                    ],
                  )
                ],
              )
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: 'Search beverages or foods', filled: true, fillColor: Colors.white, contentPadding: const EdgeInsets.symmetric(vertical: 12), border: OutlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: BorderSide.none)),
            textInputAction: TextInputAction.search,
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 96,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            itemBuilder: (context, index) {
              final data = [
                {'icon': Icons.storefront, 'asset': 'assets/images/shop.png', 'label': 'Store', 'color': const Color(0xFF36B8FF)},
                {'icon': Icons.local_shipping, 'asset': 'assets/images/truck.png', 'label': 'Delivery', 'color': const Color(0xFF4CD1B6)},
                {'icon': Icons.delivery_dining, 'asset': 'assets/images/delivery.png', 'label': 'Courier', 'color': const Color(0xFFFFB86B)},
                {'icon': Icons.cake, 'asset': null, 'label': 'Dessert', 'color': const Color(0xFF9B8CFF)},
                {'icon': Icons.fastfood, 'asset': null, 'label': 'Foods', 'color': const Color(0xFFF27A7A)},
              ];
              final item = data[index];
              return _categoryItem(context, icon: item['icon'] as IconData, asset: item['asset'] as String?, label: item['label'] as String, color: item['color'] as Color);
            },
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemCount: 5,
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Container(
            height: math.min(140, MediaQuery.of(context).size.height * 0.18),
            decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFFFFB86B), Color(0xFFFF6E7F)], begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: BorderRadius.circular(12)),
            child: const Center(child: Text('Happy Weekend\n60% OFF', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold), textAlign: TextAlign.center)),
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Recommended 👌', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF2E3B5A))),
              TextButton(onPressed: () {}, child: const Text('View more'))
            ],
          ),
        ),
        SizedBox(
          height: math.min(180, MediaQuery.of(context).size.height * 0.28),
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            itemBuilder: (context, index) => Container(
              width: math.min(260, MediaQuery.of(context).size.width * 0.6),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: const [BoxShadow(color: Color.fromRGBO(0, 0, 0, 0.03), blurRadius: 6)]),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(height: 80, decoration: const BoxDecoration(borderRadius: BorderRadius.only(topLeft: Radius.circular(12), topRight: Radius.circular(12)), color: Colors.grey)),
                  const Padding(
                    padding: EdgeInsets.all(8.0),
                    child: Text('Delicious Burger', style: TextStyle(fontWeight: FontWeight.bold)),
                  )
                ],
              ),
            ),
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemCount: 4,
          ),
        ),
          const SizedBox(height: 80),
      ],
    );
  }
}
