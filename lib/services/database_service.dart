import 'dart:convert'; // Required for base64Encode
import 'dart:io';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';

class DatabaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Converts a Windows/Native file into a Base64 String
  Future<String> convertFileToBase64(File file) async {
    List<int> imageBytes = await file.readAsBytes();
    return base64Encode(imageBytes);
  }

  // Converts Web bytes into a Base64 String
  String convertBytesToBase64(Uint8List bytes) {
    return base64Encode(bytes);
  }

  // ADD NEW ITEM
  Future<void> addMenuItem(Map<String, dynamic> itemData) async {
    // Add a local timestamp for correct sorting
    itemData['createdAt'] = FieldValue.serverTimestamp();
    await _firestore.collection('menu_items').add(itemData);
  }

  // UPDATE EXISTING ITEM
  Future<void> updateMenuItem(String id, Map<String, dynamic> itemData) async {
    itemData.remove('createdAt');
    await _firestore.collection('menu_items').doc(id).update(itemData);
  }

  // DELETE ITEM
  Future<void> deleteMenuItem(String id) async {
    await _firestore.collection('menu_items').doc(id).delete();
  }
}