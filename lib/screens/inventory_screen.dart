import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/menu_item.dart';
import '../services/database_service.dart';
import 'add_item_screen.dart';

class InventoryScreen extends StatelessWidget {
  const InventoryScreen({Key? key}) : super(key: key);

  // 🎨 Brand Colors from your Logo
  static const Color brandOrange = Color(0xFFE6790C);
  static const Color brandRed = Color(0xFFB11F20);

  @override
  Widget build(BuildContext context) {
    final dbService = DatabaseService();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Menu Inventory'),
        backgroundColor: brandOrange,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddItemScreen()),
          );
        },
        backgroundColor: brandOrange,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Add Item', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('menu_items')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          // 1️⃣ Handle loading state
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(brandOrange)));
          }

          // 2️⃣ Handle database/stream rules error
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline, size: 60, color: brandRed),
                    const SizedBox(height: 16),
                    const Text("Database Error", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text(snapshot.error.toString(), textAlign: TextAlign.center, style: TextStyle(color: Colors.grey[600])),
                  ],
                ),
              ),
            );
          }

          // 3️⃣ Handle empty state
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.inventory_2_outlined, size: 70, color: Colors.grey[300]),
                  const SizedBox(height: 16),
                  const Text("No items uploaded yet.", style: TextStyle(fontSize: 16, color: Colors.grey)),
                ],
              ),
            );
          }

          final docs = snapshot.data!.docs;

          return Column(
            children: [
              // 📊 Summary Header
              Container(
                padding: const EdgeInsets.all(16),
                color: brandOrange.withOpacity(0.05),
                child: Row(
                  children: [
                    const Icon(Icons.analytics_outlined, color: brandOrange, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      "Total Products: ${docs.length}",
                      style: const TextStyle(fontWeight: FontWeight.bold, color: brandOrange),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.only(bottom: 90, top: 12, left: 12, right: 12),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    var doc = docs[index];

                    // 🛡️ EMERGENCY RUNTIME SAFETY WRAPPER
                    try {
                      var item = MenuItem.fromMap(doc.data() as Map<String, dynamic>, doc.id);

                      // Safely attempt to pre-decode the image bytes before rendering
                      Uint8List? imageBytes;
                      if (item.imageUrl.isNotEmpty) {
                        try {
                          imageBytes = base64Decode(item.imageUrl);
                        } catch (imageError) {
                          debugPrint("Image base64 decoding failed for ${item.name}: $imageError");
                        }
                      }

                      return Card(
                        elevation: 0,
                        margin: const EdgeInsets.only(bottom: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: Colors.grey[200]!),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: ListTile(
                            // 1️⃣ INDEX & IMAGE SECTION
                            leading: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: 30,
                                  child: Text(
                                    "${index + 1}",
                                    style: TextStyle(
                                      color: Colors.grey[400],
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                                Container(
                                  width: 60,
                                  height: 60,
                                  decoration: BoxDecoration(
                                    color: Colors.grey[100],
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: imageBytes != null
                                        ? Image.memory(
                                      imageBytes,
                                      width: 60,
                                      height: 60,
                                      fit: BoxFit.cover,
                                      errorBuilder: (context, error, stackTrace) => const Icon(Icons.broken_image, color: Colors.grey),
                                    )
                                        : const Icon(Icons.fastfood, color: Colors.grey),
                                  ),
                                ),
                              ],
                            ),

                            // 2️⃣ TITLE & CATEGORY
                            title: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.name,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: brandOrange.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    item.category.toUpperCase(),
                                    style: const TextStyle(
                                      color: brandOrange,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            // 3️⃣ PRICE & DISCOUNT
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: item.hasDiscount && item.discountPrice != null
                                  ? Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 6,
                                children: [
                                  Text(
                                    "€${item.discountPrice!.toStringAsFixed(2)}",
                                    style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 15),
                                  ),
                                  Text(
                                    "€${item.price.toStringAsFixed(2)}",
                                    style: TextStyle(
                                      color: Colors.grey[400],
                                      decoration: TextDecoration.lineThrough,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              )
                                  : Text(
                                "€${item.price.toStringAsFixed(2)}",
                                style: TextStyle(color: Colors.grey[800], fontWeight: FontWeight.bold),
                              ),
                            ),

                            // 4️⃣ ACTIONS (Edit / Delete)
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit_outlined, color: Colors.blue, size: 22),
                                  onPressed: () async {
                                    await Navigator.push(
                                      context,
                                      MaterialPageRoute(builder: (context) => AddItemScreen(itemToEdit: item)),
                                    );
                                  },
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline, color: brandRed, size: 22),
                                  onPressed: () async {
                                    bool confirm = await showDialog(
                                      context: context,
                                      builder: (context) => AlertDialog(
                                        title: const Text('Delete Item?'),
                                        content: Text('Remove "${item.name}" from inventory?'),
                                        actions: [
                                          TextButton(
                                            onPressed: () => Navigator.pop(context, false),
                                            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
                                          ),
                                          TextButton(
                                            onPressed: () => Navigator.pop(context, true),
                                            child: const Text('Delete', style: TextStyle(color: brandRed, fontWeight: FontWeight.bold)),
                                          ),
                                        ],
                                      ),
                                    );
                                    if (confirm == true) {
                                      await dbService.deleteMenuItem(item.id!);
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    } catch (itemParseException) {
                      // 🛡️ Fallback view for individual corrupted database items
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        color: Colors.red[50],
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        child: ListTile(
                          leading: const Icon(Icons.warning_amber_rounded, color: brandRed, size: 30),
                          title: const Text("Corrupted Database Item", style: TextStyle(fontWeight: FontWeight.bold, color: brandRed)),
                          subtitle: Text("Document ID: ${doc.id}\nRun clean-up on this entry."),
                        ),
                      );
                    }
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}