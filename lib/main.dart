import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'screens/inventory_screen.dart';
import 'firebase_options.dart';
import 'screens/add_item_screen.dart';
import 'screens/design_lab_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const RestaurantApp());
}

class RestaurantApp extends StatelessWidget {
  const RestaurantApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Menu Maker App',
      debugShowCheckedModeBanner: false,

      // 🌟 FIX: Force Light Mode configuration globally so dark phone system themes won't break the brand look
      themeMode: ThemeMode.light,

      // 🎨 CUSTOM RESTAURANT BRAND THEMING
      theme: ThemeData(
        useMaterial3: true,

        // Custom Logo Color Palette Integration
        colorScheme: const ColorScheme.light(
          primary: Color(0xFFE6790C),       // Logo Bright Orange
          secondary: Color(0xFFB11F20),     // Logo Deep Red
          surface: Colors.white,
          background: Color(0xFFF9F9F9),
        ),

        // Forces AppBars across all screens to use your brand's Orange
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFE6790C),
          foregroundColor: Colors.white,
          elevation: 0.5,
          centerTitle: false,
          iconTheme: IconThemeData(color: Colors.white),
        ),

        // Custom Floating Action Button styling matching your secondary Red accent
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: Color(0xFFE6790C),
          foregroundColor: Colors.white,
        ),

        // Custom Elevated Buttons global styling
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFE6790C),
            foregroundColor: Colors.white,
          ),
        ),

        // Banish the default purple tint completely from Bottom Tabs
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          selectedItemColor: Color(0xFFE6790C), // Orange for active tabs
          unselectedItemColor: Colors.grey,
          selectedIconTheme: IconThemeData(color: Color(0xFFE6790C), size: 26),
          unselectedIconTheme: IconThemeData(color: Colors.grey, size: 22),
          selectedLabelStyle: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          unselectedLabelStyle: TextStyle(fontSize: 11),
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          elevation: 8,
        ),
      ),
      home: const MainNavigator(),
    );
  }
}

class MainNavigator extends StatefulWidget {
  const MainNavigator({Key? key}) : super(key: key);

  @override
  _MainNavigatorState createState() => _MainNavigatorState();
}

class _MainNavigatorState extends State<MainNavigator> {
  int _selectedIndex = 0;

  final List<Widget> _screens = [
    const InventoryScreen(),
    const AddItemScreen(),
    const DesignLabScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: _screens,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.inventory_2_outlined),
            activeIcon: Icon(Icons.inventory_2),
            label: 'Inventory',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.add_box_outlined),
            activeIcon: Icon(Icons.add_box),
            label: 'Add/Edit',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.auto_awesome_mosaic_outlined),
            activeIcon: Icon(Icons.auto_awesome_mosaic),
            label: 'Design Lab',
          ),
        ],
      ),
    );
  }
}