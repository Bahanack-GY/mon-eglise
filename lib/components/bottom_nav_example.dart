import 'package:flutter/material.dart';
import 'custom_bottom_nav_bar.dart';
import '../pages/home_page_new.dart';
import '../pages/activities_page.dart';
import '../pages/my_contributions_page.dart';
import '../pages/profile_page.dart';

class BottomNavExample extends StatefulWidget {
  const BottomNavExample({super.key});

  @override
  State<BottomNavExample> createState() => _BottomNavExampleState();
}

class _BottomNavExampleState extends State<BottomNavExample> {
  int _currentIndex = 0;

  // Define your pages/screens here - created once and kept alive
  late final List<Widget> _pages = [
    const HomePageNew(), // Updated to use backend-connected home page
    const ActivitiesPage(),
    const MyContributionsPage(),
    const ProfilePage(),
    const ProfilePage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Use IndexedStack to keep all pages alive and prevent recreation
      body: IndexedStack(index: _currentIndex, children: _pages),
      bottomNavigationBar: CustomBottomNavBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        // keys: _navKeys,
      ),
    );
  }
}
