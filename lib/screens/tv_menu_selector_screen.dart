import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import '../models/menu_item.dart';
import 'tv_menu_preview_screen.dart';

class TvMenuSelectorScreen extends StatefulWidget {
  const TvMenuSelectorScreen({Key? key}) : super(key: key);

  @override
  _TvMenuSelectorScreenState createState() => _TvMenuSelectorScreenState();
}

class _TvMenuSelectorScreenState extends State<TvMenuSelectorScreen> {
  // Keeps track of selected items by their IDs
  final Set<String> _selectedItemIds = {};
  final List<MenuItem> _selectedItems = [];

  // Background style configuration
  String _selectedBackground = 'Dark Matte';
  final List<String> _backgroundOptions = ['Dark Matte', 'Classic Burgundy', 'Deep Navy', 'Custom Image...'];
  String? _customBgBase64;

  // 🌟 FIX BLINK: Local states to store loaded menu data
  List<MenuItem> _allItems = [];
  Map<String, List<MenuItem>> _groupedItems = {};
  bool _isDataLoading = true;

  // 🎨 BRAND COLOR CONSTANTS
  static const Color brandOrange = Color(0xFFE6790C);
  static const Color brandRed = Color(0xFFB11F20);

  @override
  void initState() {
    super.initState();
    _loadMenuDataOnce(); // 🌟 Fetch data once to prevent stream flickering on tap
  }

  // 🌟 FIX BLINK: Loads data one time instead of using a continuous StreamBuilder stream
  Future<void> _loadMenuDataOnce() async {
    try {
      final snapshot = await FirebaseFirestore.instance.collection('menu_items').get();

      List<MenuItem> loadedItems = snapshot.docs.map((doc) {
        return MenuItem.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }).toList();

      Map<String, List<MenuItem>> grouped = {};
      for (var item in loadedItems) {
        grouped.putIfAbsent(item.category, () => []).add(item);
      }

      setState(() {
        _allItems = loadedItems;
        _groupedItems = grouped;
        _isDataLoading = false;
      });
    } catch (e) {
      debugPrint("Error fetching menu items: $e");
      setState(() => _isDataLoading = false);
    }
  }

  Future<void> _pickBackground() async {
    final pickedFile = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1920,
      maxHeight: 1080,
      imageQuality: 70,
    );

    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();
      setState(() {
        _customBgBase64 = base64Encode(bytes);
      });
    } else if (_customBgBase64 == null) {
      setState(() => _selectedBackground = 'Dark Matte');
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isMissingCustomBg = _selectedBackground == 'Custom Image...' && _customBgBase64 == null;

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('TV Menu Designer'),
        backgroundColor: brandOrange, // 🌟 UPDATED: Logo Bright Orange
        foregroundColor: Colors.white,
        elevation: 0.5,
      ),
      body: _isDataLoading
          ? const Center(child: CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(brandOrange))) // 🌟 UPDATED
          : _allItems.isEmpty
          ? const Center(child: Text("No items available to design. Add some first!"))
          : Column(
        children: [
          // 🎨 BACKGROUND CUSTOMIZER BAR
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: Colors.grey[200]!)),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Screen Theme Layout:',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                    DropdownButton<String>(
                      value: _selectedBackground,
                      items: _backgroundOptions.map((String value) {
                        return DropdownMenuItem<String>(
                          value: value,
                          child: Text(value),
                        );
                      }).toList(),
                      onChanged: (newValue) {
                        setState(() {
                          _selectedBackground = newValue!;
                          if (_selectedBackground == 'Custom Image...' && _customBgBase64 == null) {
                            _pickBackground();
                          }
                        });
                      },
                    ),
                  ],
                ),
                if (_selectedBackground == 'Custom Image...') ...[
                  const Divider(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(
                            _customBgBase64 != null ? Icons.check_circle : Icons.warning,
                            color: _customBgBase64 != null ? Colors.green : Colors.amber,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _customBgBase64 != null ? 'Custom image loaded' : 'Please select an image',
                            style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
                          ),
                        ],
                      ),
                      TextButton.icon(
                        onPressed: _pickBackground,
                        icon: const Icon(Icons.upload, size: 18, color: brandOrange), // 🌟 UPDATED
                        label: Text(
                          _customBgBase64 != null ? 'Change Image' : 'Select Image',
                          style: const TextStyle(color: brandOrange), // 🌟 UPDATED
                        ),
                      ),
                    ],
                  ),
                ]
              ],
            ),
          ),

          // 📋 CATEGORIES & ITEMS CHECKLIST
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(12),
              children: _groupedItems.entries.map((entry) {
                String categoryName = entry.key;
                List<MenuItem> itemsInCat = entry.value;

                // Check if all items under this specific category are selected
                bool isAllCategorySelected = itemsInCat.every((item) => _selectedItemIds.contains(item.id));

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            categoryName.toUpperCase(),
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: brandOrange), // 🌟 UPDATED
                          ),
                          Row(
                            children: [
                              Text(
                                isAllCategorySelected ? "Deselect All" : "Select All",
                                style: TextStyle(fontSize: 12, color: Colors.grey[600], fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(width: 4),
                              Checkbox(
                                value: isAllCategorySelected,
                                activeColor: brandOrange, // 🌟 UPDATED
                                onChanged: (bool? value) {
                                  setState(() {
                                    if (value == true) {
                                      for (var item in itemsInCat) {
                                        if (!_selectedItemIds.contains(item.id)) {
                                          _selectedItemIds.add(item.id!);
                                          _selectedItems.add(item);
                                        }
                                      }
                                    } else {
                                      for (var item in itemsInCat) {
                                        _selectedItemIds.remove(item.id);
                                        _selectedItems.removeWhere((i) => i.id == item.id);
                                      }
                                    }
                                  });
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Card(
                      elevation: 1,
                      margin: const EdgeInsets.only(bottom: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      child: Column(
                        children: itemsInCat.map((item) {
                          bool isChecked = _selectedItemIds.contains(item.id);
                          return CheckboxListTile(
                            title: Text(item.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                            activeColor: brandOrange, // 🌟 UPDATED
                            value: isChecked,
                            subtitle: item.hasDiscount && item.discountPrice != null
                                ? Row(
                              children: [
                                Text(
                                  '€${item.discountPrice!.toStringAsFixed(2)} ',
                                  style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  '€${item.price.toStringAsFixed(2)}',
                                  style: TextStyle(
                                    color: Colors.grey[400],
                                    decoration: TextDecoration.lineThrough,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            )
                                : Text('€${item.price.toStringAsFixed(2)}', style: TextStyle(color: Colors.grey[700])),
                            onChanged: (bool? checked) {
                              setState(() {
                                if (checked == true) {
                                  _selectedItemIds.add(item.id!);
                                  _selectedItems.add(item);
                                } else {
                                  _selectedItemIds.remove(item.id);
                                  _selectedItems.removeWhere((i) => i.id == item.id);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),

          // 🚀 GENERATE TV SCREEN BUTTON
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: ElevatedButton.icon(
              onPressed: _selectedItems.isEmpty || isMissingCustomBg
                  ? null
                  : () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => TvMenuPreviewScreen(
                      selectedItems: _selectedItems,
                      backgroundTheme: _selectedBackground,
                      customBgBase64: _customBgBase64,
                    ),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 54),
                backgroundColor: brandOrange, // 🌟 UPDATED
                disabledBackgroundColor: Colors.grey[300],
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              icon: const Icon(Icons.fullscreen_rounded, color: Colors.white),
              label: Text(
                'Generate TV Screen Image (${_selectedItems.length})',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}