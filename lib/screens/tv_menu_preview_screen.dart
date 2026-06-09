import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:screenshot/screenshot.dart';
import 'package:file_saver/file_saver.dart';
import '../models/menu_item.dart';
import 'dart:typed_data';

class TvMenuPreviewScreen extends StatefulWidget {
  final List<MenuItem> selectedItems;
  final String backgroundTheme;
  final String? customBgBase64;

  const TvMenuPreviewScreen({
    Key? key,
    required this.selectedItems,
    required this.backgroundTheme,
    this.customBgBase64,
  }) : super(key: key);

  @override
  _TvMenuPreviewScreenState createState() => _TvMenuPreviewScreenState();
}

class _TvMenuPreviewScreenState extends State<TvMenuPreviewScreen> {
  final ScreenshotController _screenshotController = ScreenshotController();
  bool _isLoading = false;

  // 🎨 BRAND COLOR CONSTANTS
  static const Color brandOrange = Color(0xFFE6790C);
  static const Color brandRed = Color(0xFFB11F20);

  // 🌟 TV DISPLAY BASELINE RESOLUTION CONSTANTS
  static const double targetCanvasWidth = 1920.0;
  static const double targetCanvasHeight = 1080.0;

  Color _getBackgroundColor() {
    switch (widget.backgroundTheme) {
      case 'Classic Burgundy':
        return brandRed; // 🌟 UPDATED: Uses your logo's exact Deep Red!
      case 'Deep Navy':
        return const Color(0xFF0B132B);
      case 'Dark Matte':
      default:
        return const Color(0xFF0F0F0F);
    }
  }

  Future<void> _exportTvLayout() async {
    try {
      setState(() => _isLoading = true);

      // Captures the screenshot precisely at target high-resolution capacity
      final Uint8List? imageBytes = await _screenshotController.capture(
        pixelRatio: 1.0,
      );

      if (imageBytes == null) throw Exception("Failed to capture image");

      final String fileName = "TV_Menu_${DateTime.now().millisecondsSinceEpoch}";

      await FileSaver.instance.saveFile(
        name: fileName,
        bytes: imageBytes,
        mimeType: MimeType.png,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('High-Res Widescreen TV PNG Downloaded Successfully!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export Error: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // 🌟 TV PROMO LAYOUT: Optimized high-contrast typography sizing for single items
  Widget _buildSingleItemPromo(MenuItem item) {
    return Container(
      color: const Color(0xFF0F0F0F),
      child: Row(
        children: [
          // Left Side: Image Panel
          Expanded(
            flex: 11,
            child: Padding(
              padding: const EdgeInsets.all(60.0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Image.memory(
                  base64Decode(item.imageUrl),
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),

          // Right Side: Text & Price Layout
          Expanded(
            flex: 9,
            child: Padding(
              padding: const EdgeInsets.only(right: 80.0, top: 40, bottom: 40),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name.toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 76,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 3,
                      height: 1.1,
                    ),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 40),

                  if (item.hasDiscount && item.discountPrice != null) ...[
                    Text(
                      "BEFORE: €${item.price.toStringAsFixed(2)}",
                      style: const TextStyle(
                        color: Colors.white38,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      "€${item.discountPrice!.toStringAsFixed(2)}",
                      style: const TextStyle(
                        color: Color(0xFFF5C842),
                        fontSize: 110,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ] else
                    Text(
                      "€${item.price.toStringAsFixed(2)}",
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 110,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isSingleItem = widget.selectedItems.length == 1;

    Map<String, List<MenuItem>> finalGroupedMap = {};
    if (!isSingleItem) {
      for (var item in widget.selectedItems) {
        finalGroupedMap.putIfAbsent(item.category, () => []).add(item);
      }
    }

    return Scaffold(
      backgroundColor: Colors.grey[900],
      appBar: AppBar(
        title: const Text('TV Render Preview'),
        backgroundColor: brandOrange, // 🌟 UPDATED: Logo Bright Orange
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: _isLoading
                ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
            )
                : const Icon(Icons.save_alt_rounded),
            onPressed: _isLoading ? null : _exportTvLayout,
            tooltip: "Save Final TV PNG File",
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: FittedBox(
              fit: BoxFit.contain,
              child: Screenshot(
                controller: _screenshotController,
                child: Container(
                  width: targetCanvasWidth,
                  height: targetCanvasHeight,
                  decoration: BoxDecoration(
                    color: _getBackgroundColor(),
                    image: !isSingleItem && widget.backgroundTheme == 'Custom Image...' && widget.customBgBase64 != null
                        ? DecorationImage(
                      image: MemoryImage(base64Decode(widget.customBgBase64!)),
                      fit: BoxFit.cover,
                    )
                        : null,
                  ),
                  padding: isSingleItem ? EdgeInsets.zero : const EdgeInsets.all(50),
                  child: isSingleItem
                      ? _buildSingleItemPromo(widget.selectedItems.first)
                      : ListView(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    children: finalGroupedMap.entries.map((entry) {
                      final items = entry.value;
                      final displayItems = items.take(10).toList();
                      final itemCount = displayItems.length;

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Category Header Typography
                          Text(
                            entry.key.toUpperCase(),
                            style: const TextStyle(
                              color: Color(0xFFF5C842),
                              fontSize: 34,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 4,
                            ),
                          ),
                          const Divider(color: Color(0xFFF5C842), thickness: 3, height: 20),
                          const SizedBox(height: 15),

                          // Widescreen Balanced Grid Layout
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 5,
                              crossAxisSpacing: 24,
                              mainAxisSpacing: 24,
                              childAspectRatio: 1.0,
                            ),
                            itemCount: itemCount,
                            itemBuilder: (context, idx) {
                              final item = displayItems[idx];

                              return ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    // 1. Core Base Food Image Image
                                    Image.memory(
                                      base64Decode(item.imageUrl),
                                      fit: BoxFit.cover,
                                    ),

                                    // 2. Top Title Overlay Slate
                                    Positioned(
                                      top: 0,
                                      left: 0,
                                      right: 0,
                                      child: Container(
                                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                                        decoration: const BoxDecoration(
                                          gradient: LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [
                                              Color(0xDD000000),
                                              Colors.transparent,
                                            ],
                                          ),
                                        ),
                                        child: Text(
                                          item.name,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                            shadows: [Shadow(color: Colors.black, blurRadius: 8)],
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ),

                                    // 3. Bottom Price Tag Overlay Slate
                                    Positioned(
                                      bottom: 0,
                                      left: 0,
                                      right: 0,
                                      child: Container(
                                        padding: const EdgeInsets.fromLTRB(16, 32, 16, 16),
                                        decoration: const BoxDecoration(
                                          gradient: LinearGradient(
                                            begin: Alignment.bottomCenter,
                                            end: Alignment.topCenter,
                                            colors: [
                                              Color(0xEE000000),
                                              Colors.transparent,
                                            ],
                                          ),
                                        ),
                                        child: Row(
                                          crossAxisAlignment: CrossAxisAlignment.end,
                                          children: [
                                            if (item.hasDiscount && item.discountPrice != null) ...[
                                              Text(
                                                "€${item.price.toStringAsFixed(2)}",
                                                style: const TextStyle(
                                                  color: Colors.white54,
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.bold,
                                                  decoration: TextDecoration.lineThrough,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                "€${item.discountPrice!.toStringAsFixed(2)}",
                                                style: const TextStyle(
                                                  color: Color(0xFFF5C842),
                                                  fontSize: 20,
                                                  fontWeight: FontWeight.w900,
                                                  shadows: [Shadow(color: Colors.black, blurRadius: 8)],
                                                ),
                                              ),
                                            ] else
                                              Text(
                                                "€${item.price.toStringAsFixed(2)}",
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 20,
                                                  fontWeight: FontWeight.w900,
                                                  shadows: [Shadow(color: Colors.black, blurRadius: 8)],
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 30),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}