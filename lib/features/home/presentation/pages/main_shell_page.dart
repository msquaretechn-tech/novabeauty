import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/services/in_app_update_service.dart';
import '../../../../shared/widgets/app_bottom_nav_bar.dart';
// import '../../../chat/presentation/pages/chat_page.dart';
import '../../../bookings/presentation/pages/bookings_page.dart';
import '../../../offers/presentation/pages/offers_page.dart';
import '../../../products/presentation/pages/products_page.dart';
import '../../../profile/presentation/pages/profile_page.dart';
import 'home_page.dart';

/// Hosts the five bottom-navigation tabs.
class MainShellPage extends StatefulWidget {
  final int initialIndex;

  const MainShellPage({super.key, this.initialIndex = 0});

  @override
  State<MainShellPage> createState() => _MainShellPageState();
}

class _MainShellPageState extends State<MainShellPage> {
  late int _index = widget.initialIndex;
  int _bookingsRefreshTick = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      InAppUpdateService.instance.checkForUpdate(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    final tabs = <Widget>[
      const HomePage(),
      const ProductsPage(),
      BookingsPage(refreshTick: _bookingsRefreshTick),
      const OffersPage(),
      const ProfilePage(),
    ];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (_index != 0) {
          setState(() => _index = 0);
          return;
        }
        SystemNavigator.pop();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
        ),
        child: Scaffold(
          body: IndexedStack(index: _index, children: tabs),
          // floatingActionButton: FloatingActionButton(
          //   heroTag: 'chat_fab',
          //   shape: const CircleBorder(),
          //   backgroundColor: AppColors.navy,
          //   foregroundColor: AppColors.gold,
          //   elevation: 4,
          //   tooltip: 'Chat with us',
          //   onPressed: () => Navigator.of(context).push(
          //     MaterialPageRoute(builder: (_) => const ChatPage()),
          //   ),
          //   child: const Icon(Icons.chat_bubble_rounded),
          // ),
          bottomNavigationBar: AppBottomNavBar(
            currentIndex: _index,
            onTap: (i) => setState(() {
              _index = i;
              if (i == 2) {
                _bookingsRefreshTick++;
              }
            }),
          ),
        ),
      ),
    );
  }
}
