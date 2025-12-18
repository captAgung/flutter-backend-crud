import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;

import '../routes.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _page = 0;
  bool _precached = false;
  String? _assetError;

  final List<Map<String, String>> _pages = [
    {
      'title': 'Foodia',
      'subtitle': 'Lorem ipsum dolor sit amet, consectetur adipisicing elit, sed do eiusmod tempor incididunt ut labore',
    },
    {
      'title': 'Foodia',
      'subtitle': 'Lorem ipsum dolor sit amet, consectetur adipisicing elit, sed do eiusmod tempor incididunt ut labore',
    },
    {
      'title': 'Foodia',
      'subtitle': 'Lorem ipsum dolor sit amet, consectetur adipisicing elit, sed do eiusmod tempor incididunt ut labore',
    },
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_precached) {
      _precacheAssets();
      _precached = true;
    }
  }

  final Map<String, Uint8List> _reencodedCache = {};

  Future<void> _precacheAssets() async {
    final assets = ['assets/images/shop.png', 'assets/images/truck.png', 'assets/images/delivery.png'];
    String? lastErr;
    for (final a in assets) {
      try {
        await precacheImage(AssetImage(a), context);
        debugPrint('Precached $a');
      } catch (e) {
        debugPrint('Failed to precache $a: $e');
        lastErr = 'Failed to load $a: ${e.toString()}';
      }
    }

    // Also attempt background re-encode to avoid decode issues at render time
    for (final a in assets) {
      try {
        final bytes = await _loadAndReencodeAsset(a);
        if (bytes != null) _reencodedCache[a] = bytes;
      } catch (e) {
        debugPrint('Re-encode failed for $a: $e');
      }
    }

    if (mounted) setState(() => _assetError = lastErr);
  }

  Future<Uint8List?> _loadAndReencodeAsset(String asset) async {
    // Return cached if available
    if (_reencodedCache.containsKey(asset)) return _reencodedCache[asset];
    try {
      final bd = await rootBundle.load(asset);
      final bytes = bd.buffer.asUint8List();
      final decoded = img.decodeImage(bytes);
      if (decoded == null) {
        debugPrint('image.decodeImage returned null for $asset');
        return null;
      }
      // Re-encode as a standard PNG
      final out = img.encodePng(decoded);
      return Uint8List.fromList(out);
    } catch (e) {
      debugPrint('Exception during re-encode for $asset: $e');
      return null;
    }
  }

  void _showImagesDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text("Let's rock!"),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildDialogImage('assets/images/shop.png'),
                  const SizedBox(width: 8),
                  _buildDialogImage('assets/images/truck.png'),
                  const SizedBox(width: 8),
                  _buildDialogImage('assets/images/delivery.png'),
                ],
              ),
              const SizedBox(height: 12),
              const Text('These are the images used in onboarding.'),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Close')),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).pushReplacementNamed(Routes.continueAs);
            },
            child: const Text('Continue'),
          ),
        ],
      ),
    );
  }

  Widget _buildDialogImage(String asset) {
    return SizedBox(
      width: 88,
      height: 88,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.asset(
          asset,
          fit: BoxFit.cover,
          errorBuilder: (c, e, s) {
            debugPrint('Dialog image load error for $asset: $e');
            return Container(
              color: Colors.grey.shade200,
              child: const Center(child: Icon(Icons.broken_image, color: Colors.grey)),
            );
          },
        ),
      ),
    );
  }

  Widget _buildIllustration(Size size, int index) {
    final assetMap = [
      'assets/images/shop.png',
      'assets/images/truck.png',
      'assets/images/delivery.png'
    ];
    final asset = assetMap[index % assetMap.length];
    // Responsive adjustments for phone vs tablet
    final bool isTablet = size.width >= 600;
    final double maxWidth = isTablet ? 720 : 420;
    final double maxHeight = isTablet ? 480 : 340;
    final double containerWidth = isTablet ? size.width * 0.6 : size.width * 0.78;
    final double containerHeight = isTablet ? size.height * 0.48 : size.height * 0.36;
    final double w = containerWidth > maxWidth ? maxWidth : containerWidth;
    final double h = containerHeight > maxHeight ? maxHeight : containerHeight;

    // Use a FutureBuilder to attempt loading the asset bytes directly from the bundle.
    // This gives clearer control over failures and works better on web.
    return Container(
      width: w,
      height: h,
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(color: const Color.fromRGBO(0, 0, 0, 0.06), blurRadius: 18, offset: const Offset(0, 8)),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Center(
          child: Builder(builder: (ctx) {
            // Prefer re-encoded bytes if available
            final re = _reencodedCache[asset];
            if (re != null) {
              return Image.memory(re, width: w * 0.8, height: h * 0.72, fit: BoxFit.contain);
            }

            // Fallback: try loading & re-encoding on demand
            return FutureBuilder<Uint8List?>(
              future: _loadAndReencodeAsset(asset),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                if (snap.hasData && snap.data != null) {
                  final bytes = snap.data!;
                  // cache for later
                  _reencodedCache[asset] = bytes;
                  return Image.memory(bytes, width: w * 0.8, height: h * 0.72, fit: BoxFit.contain);
                }
                // Attempt fallback to shop.png only if primary failed and we are not already shop
                if (asset != 'assets/images/shop.png') {
                  final fb = _reencodedCache['assets/images/shop.png'];
                  if (fb != null) return Image.memory(fb, width: w * 0.8, height: h * 0.72, fit: BoxFit.contain);

                  return FutureBuilder<Uint8List?>(
                    future: _loadAndReencodeAsset('assets/images/shop.png'),
                    builder: (ctx2, s2) {
                      if (s2.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                      if (s2.hasData && s2.data != null) {
                        final bytes = s2.data!;
                        _reencodedCache['assets/images/shop.png'] = bytes;
                        return Image.memory(bytes, width: w * 0.8, height: h * 0.72, fit: BoxFit.contain);
                      }
                      debugPrint('Fallback shop.png error: ${s2.error}');
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) setState(() => _assetError = 'Failed to load $asset and fallback shop.png: ${s2.error ?? 'unknown'}');
                      });
                      return const Center(child: Icon(Icons.image_not_supported, size: 72, color: Colors.grey));
                    },
                  );
                }

                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) setState(() => _assetError = 'Failed to load $asset: ${snap.error ?? 'unknown'}');
                });
                return const Center(child: Icon(Icons.image_not_supported, size: 72, color: Colors.grey));
              },
            );
          }),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _pages.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (context, index) {
                  final p = _pages[index];
                  return Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(height: size.height * 0.02),
                      // Illustration (asset with transition animation)
                      AnimatedBuilder(
                        animation: _controller,
                        builder: (context, child) {
                          double page = _controller.hasClients && _controller.page != null ? _controller.page! : _controller.initialPage.toDouble();
                          final double dist = (index - page);
                          final double opacity = (1 - dist.abs()).clamp(0.0, 1.0);
                          final double dx = dist * 40; // slide offset
                          return Opacity(
                            opacity: opacity,
                            child: Transform.translate(offset: Offset(dx, 0), child: child),
                          );
                        },
                        child: _buildIllustration(size, index),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(_pages.length, (i) {
                          final bool active = i == _page;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            margin: const EdgeInsets.symmetric(horizontal: 6),
                            width: active ? 18 : 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: active ? Colors.blue : Colors.grey.shade300,
                              borderRadius: BorderRadius.circular(8),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        p['title']!,
                        style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFF2E3B5A)),
                      ),
                      const SizedBox(height: 12),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 36),
                        child: Text(
                          p['subtitle']!,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey.shade600),
                        ),
                      ),
                      if (_assetError != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Column(
                            children: [
                              Text('Asset load error: $_assetError', textAlign: TextAlign.center, style: const TextStyle(color: Colors.red)),
                              const SizedBox(height: 8),
                              ElevatedButton(onPressed: _precacheAssets, child: const Text('Retry loading images'))
                            ],
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 18),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                    backgroundColor: Colors.lightBlue,
                  ),
                  child: const Text("LET'S ROCK"),
                  onPressed: () {
                    // If not last page, move to next
                    if (_page < _pages.length - 1) {
                      _controller.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
                    } else {
                      // On last page, show dialog with the three images, then navigate on continue
                      _showImagesDialog();
                    }
                  },
                ),
              ),
            )
          ],
        ),
      ),
    );
  }
}
