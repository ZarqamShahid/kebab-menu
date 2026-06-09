import 'dart:io';
import 'dart:typed_data';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/menu_item.dart';
import '../services/database_service.dart';

class AddItemScreen extends StatefulWidget {
  final MenuItem? itemToEdit;

  const AddItemScreen({Key? key, this.itemToEdit}) : super(key: key);

  @override
  _AddItemScreenState createState() => _AddItemScreenState();
}

class _AddItemScreenState extends State<AddItemScreen> {
  final _formKey = GlobalKey<FormState>();
  final DatabaseService _dbService = DatabaseService();

  late TextEditingController _nameController;
  late TextEditingController _priceController;
  late TextEditingController _categoryController;
  late TextEditingController _discountController;

  bool _hasDiscount = false;
  File? _imageFile;
  Uint8List? _webImageBytes;
  bool _isLoading = false;
  bool _isOldImageDeleted = false;

  List<String> _existingCategories = [];
  String? _selectedCategory;
  bool _isAddingNewCategory = false;

  // 🎨 BRAND COLOR PALETTE CONSTANTS
  static const Color brandOrange = Color(0xFFE6790C);
  static const Color brandRed = Color(0xFFB11F20);

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.itemToEdit?.name ?? '');
    _priceController = TextEditingController(text: widget.itemToEdit?.price.toString() ?? '');
    _categoryController = TextEditingController(text: widget.itemToEdit?.category ?? '');
    _discountController = TextEditingController(text: widget.itemToEdit?.discountPrice?.toString() ?? '');
    _hasDiscount = widget.itemToEdit?.hasDiscount ?? false;

    _fetchCategories();
  }

  Future<void> _fetchCategories() async {
    try {
      final snapshot = await FirebaseFirestore.instance.collection('menu_items').get();

      final categories = snapshot.docs
          .map((doc) => doc.data()['category'] as String)
          .toSet()
          .toList();

      setState(() {
        _existingCategories = categories;

        if (widget.itemToEdit != null) {
          if (_existingCategories.contains(widget.itemToEdit!.category)) {
            _selectedCategory = widget.itemToEdit!.category;
          } else {
            _existingCategories.add(widget.itemToEdit!.category);
            _selectedCategory = widget.itemToEdit!.category;
          }
        }
      });
    } catch (e) {
      debugPrint("Error fetching categories: $e");
    }
  }

  Future<void> _pickImage() async {
    try {
      final pickedFile = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
      );

      if (pickedFile != null) {
        bool isDesktop = !kIsWeb && (Platform.isWindows || Platform.isMacOS || Platform.isLinux);

        if (isDesktop) {
          setState(() {
            _imageFile = File(pickedFile.path);
            _webImageBytes = null;
            _isOldImageDeleted = false;
          });
        } else {
          final croppedFile = await ImageCropper().cropImage(
            sourcePath: pickedFile.path,
            aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
            uiSettings: [
              AndroidUiSettings(
                toolbarTitle: 'Crop Menu Photo',
                toolbarColor: brandOrange, // 🌟 UPDATED: Logo Bright Orange
                toolbarWidgetColor: Colors.white,
                initAspectRatio: CropAspectRatioPreset.square,
                lockAspectRatio: true,
                aspectRatioPresets: [CropAspectRatioPreset.square],
              ),
              IOSUiSettings(
                title: 'Crop Menu Photo',
                aspectRatioLockEnabled: true,
                aspectRatioPresets: [CropAspectRatioPreset.square],
              ),
              WebUiSettings(
                context: context,
                presentStyle: WebPresentStyle.dialog,
              ),
            ],
          );

          if (croppedFile != null) {
            if (kIsWeb) {
              final bytes = await croppedFile.readAsBytes();
              setState(() {
                _webImageBytes = bytes;
                _imageFile = null;
                _isOldImageDeleted = false;
              });
            } else {
              setState(() {
                _imageFile = File(croppedFile.path);
                _webImageBytes = null;
                _isOldImageDeleted = false;
              });
            }
          }
        }
      }
    } catch (e) {
      debugPrint("Error picking/cropping image: $e");
    }
  }

  void _clearSelectedImage() {
    setState(() {
      _imageFile = null;
      _webImageBytes = null;
      if (widget.itemToEdit != null) {
        _isOldImageDeleted = true;
      }
    });
  }

  Future<void> _saveItem() async {
    if (!_formKey.currentState!.validate()) return;

    bool hasNewImage = (kIsWeb && _webImageBytes != null) || (!kIsWeb && _imageFile != null);
    bool hasExistingImage = widget.itemToEdit != null && widget.itemToEdit!.imageUrl.isNotEmpty && !_isOldImageDeleted;

    if (!hasNewImage && !hasExistingImage) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select an image for your menu item')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      String base64ImageString = widget.itemToEdit?.imageUrl ?? '';

      if (_isOldImageDeleted && !hasNewImage) {
        base64ImageString = '';
      }

      if (hasNewImage) {
        if (kIsWeb) {
          base64ImageString = _dbService.convertBytesToBase64(_webImageBytes!);
        } else {
          base64ImageString = await _dbService.convertFileToBase64(_imageFile!);
        }
      }

      MenuItem newItem = MenuItem(
        name: _nameController.text.trim(),
        price: double.parse(_priceController.text.trim()),
        category: _categoryController.text.trim(),
        imageUrl: base64ImageString,
        hasDiscount: _hasDiscount,
        discountPrice: _hasDiscount && _discountController.text.isNotEmpty
            ? double.parse(_discountController.text.trim())
            : null,
      );

      if (widget.itemToEdit == null) {
        await _dbService.addMenuItem(newItem.toMap());
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Item Added Successfully!')));
        }
      } else {
        await _dbService.updateMenuItem(widget.itemToEdit!.id!, newItem.toMap());
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Item Updated Successfully!')));
        }
      }

      if (mounted) {
        Navigator.of(context).pop(true);
      }

    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error saving: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    bool hasImage = (kIsWeb && _webImageBytes != null) ||
        (!kIsWeb && _imageFile != null) ||
        (widget.itemToEdit != null && widget.itemToEdit!.imageUrl.isNotEmpty && !_isOldImageDeleted);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(widget.itemToEdit == null ? 'Add New Item' : 'Edit Item'),
        backgroundColor: brandOrange, // 🌟 UPDATED: Logo Bright Orange
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _isLoading
          ? Center(
        child: Card(
          elevation: 4,
          margin: const EdgeInsets.all(32),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_upload_outlined, size: 54, color: brandOrange), // 🌟 UPDATED: Logo Bright Orange
                const SizedBox(height: 16),
                Text(
                  widget.itemToEdit == null ? 'Adding New Item...' : 'Updating Item...',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  'Uploading item details safely to the database.',
                  style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                const ClipRRect(
                  borderRadius: BorderRadius.all(Radius.circular(10)),
                  child: LinearProgressIndicator(
                    minHeight: 8,
                    backgroundColor: Color(0xFFF5F5F5),
                    valueColor: AlwaysStoppedAnimation<Color>(brandOrange), // 🌟 UPDATED: Logo Bright Orange
                  ),
                ),
              ],
            ),
          ),
        ),
      )
          : SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Item Display Banner',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.grey[800]),
              ),
              const SizedBox(height: 8),
              Stack(
                children: [
                  GestureDetector(
                    onTap: _pickImage,
                    child: Container(
                      height: 220,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.grey[50],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey[300]!, width: 1.5),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(11),
                        child: kIsWeb && _webImageBytes != null
                            ? Image.memory(_webImageBytes!, fit: BoxFit.contain)
                            : (!kIsWeb && _imageFile != null
                            ? Image.file(_imageFile!, fit: BoxFit.contain)
                            : (widget.itemToEdit != null && widget.itemToEdit!.imageUrl.isNotEmpty && !_isOldImageDeleted
                            ? Image.memory(base64Decode(widget.itemToEdit!.imageUrl), fit: BoxFit.contain)
                            : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(Icons.add_photo_alternate_outlined, size: 56, color: brandOrange), // 🌟 UPDATED: Logo Bright Orange
                            SizedBox(height: 8),
                            Text('Upload Image (1:1 Square recommended)', style: TextStyle(color: Colors.grey, fontSize: 13)),
                          ],
                        ))),
                      ),
                    ),
                  ),
                  if (hasImage)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: CircleAvatar(
                        backgroundColor: brandRed.withOpacity(0.9), // 🌟 UPDATED: Logo Deep Red
                        radius: 18,
                        child: IconButton(
                          icon: const Icon(Icons.delete_outline, size: 18, color: Colors.white),
                          onPressed: _clearSelectedImage,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 24),

              Text(
                'Item Profile Configuration',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.grey[800]),
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Item Name',
                  prefixIcon: Icon(Icons.fastfood_outlined),
                  focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: brandOrange, width: 2)),
                  border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(8))),
                ),
                validator: (val) => val == null || val.trim().isEmpty ? 'Enter an item name' : null,
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _priceController,
                decoration: const InputDecoration(
                  labelText: 'Original Price (€)',
                  prefixIcon: Icon(Icons.euro_outlined),
                  focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: brandOrange, width: 2)),
                  border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(8))),
                ),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: (val) => val == null || val.trim().isEmpty ? 'Enter a valid price base value' : null,
              ),
              const SizedBox(height: 16),

              DropdownButtonFormField<String>(
                decoration: const InputDecoration(
                  labelText: 'Category Assignation',
                  prefixIcon: Icon(Icons.label_outlined),
                  focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: brandOrange, width: 2)),
                  border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(8))),
                ),
                value: _selectedCategory,
                items: [
                  ..._existingCategories.map((cat) => DropdownMenuItem(value: cat, child: Text(cat))),
                  const DropdownMenuItem(
                    value: 'NEW_CATEGORY',
                    child: Text('+ Create Custom Category', style: TextStyle(color: brandOrange, fontWeight: FontWeight.bold)), // 🌟 UPDATED: Logo Bright Orange
                  ),
                ],
                onChanged: (val) {
                  setState(() {
                    _selectedCategory = val;
                    if (val == 'NEW_CATEGORY') {
                      _isAddingNewCategory = true;
                      _categoryController.clear();
                    } else {
                      _isAddingNewCategory = false;
                      _categoryController.text = val!;
                    }
                  });
                },
                validator: (val) => val == null ? 'Please map this item to a category' : null,
              ),
              const SizedBox(height: 16),

              if (_isAddingNewCategory) ...[
                TextFormField(
                  controller: _categoryController,
                  decoration: const InputDecoration(
                    labelText: 'New Category Title Name',
                    prefixIcon: Icon(Icons.create_new_folder_outlined),
                    focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: brandOrange, width: 2)),
                    border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(8))),
                  ),
                  validator: (val) => val == null || val.trim().isEmpty ? 'Enter a unique category name' : null,
                ),
                const SizedBox(height: 16),
              ],

              Container(
                decoration: BoxDecoration(
                  color: brandOrange.withOpacity(0.04), // 🌟 UPDATED: Subtle Bright Orange background tint
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: brandOrange.withOpacity(0.2)),
                ),
                child: Column(
                  children: [
                    SwitchListTile(
                      title: const Text('Activate Campaign Discount', style: TextStyle(fontWeight: FontWeight.w500)),
                      subtitle: const Text('Display promotional target markdown price tag'),
                      activeColor: brandOrange, // 🌟 UPDATED: Logo Bright Orange
                      value: _hasDiscount,
                      onChanged: (val) => setState(() => _hasDiscount = val),
                    ),
                    if (_hasDiscount)
                      Padding(
                        padding: const EdgeInsets.only(left: 14, right: 14, bottom: 16),
                        child: TextFormField(
                          controller: _discountController,
                          decoration: const InputDecoration(
                            labelText: 'Discounted Price Value (€)',
                            prefixIcon: Icon(Icons.euro_outlined, color: brandOrange), // 🌟 UPDATED: Logo Bright Orange
                            focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: brandOrange, width: 2)),
                            border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(8))),
                            filled: true,
                            fillColor: Colors.white,
                          ),
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          validator: (val) => _hasDiscount && (val == null || val.trim().isEmpty) ? 'Enter discount value' : null,
                        ),
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 36),
              ElevatedButton(
                onPressed: _saveItem,
                style: ElevatedButton.styleFrom(
                  backgroundColor: brandOrange, // 🌟 UPDATED: Logo Bright Orange
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 54),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  elevation: 1.5,
                ),
                child: Text(
                  widget.itemToEdit == null ? 'Publish Menu Item' : 'Save Changes',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _categoryController.dispose();
    _discountController.dispose();
    super.dispose();
  }
}