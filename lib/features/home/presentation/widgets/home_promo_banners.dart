import 'package:flutter/material.dart';

import '../../../../core/constants/asset_constants.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../../shared/widgets/keyboard_inset_padding.dart';
import '../../domain/entities/promotional_banner.dart';

/// Full-height promotional banner / carousel shared across top, middle, and
/// bottom slots on Home so backend banner images are never cropped.
class HomeBannerCarousel extends StatefulWidget {
  final List<PromotionalBanner> banners;
  final String? fallbackImage;
  final Color? inactiveDotColor;
  final double? height;
  final Alignment imageAlignment;
  final bool overlayDots;

  const HomeBannerCarousel({
    super.key,
    required this.banners,
    this.fallbackImage,
    this.inactiveDotColor,
    this.height,
    this.imageAlignment = Alignment.center,
    this.overlayDots = false,
  });

  @override
  State<HomeBannerCarousel> createState() => _HomeBannerCarouselState();
}

class _HomeBannerCarouselState extends State<HomeBannerCarousel> {
  int _currentIndex = 0;
  final Map<int, double> _aspectRatios = {};

  void _resolveAspectRatio(int index, String src) {
    if (_aspectRatios.containsKey(index)) return;
    if (!src.startsWith('http://') && !src.startsWith('https://')) return;

    final stream = NetworkImage(src).resolve(ImageConfiguration.empty);
    late ImageStreamListener listener;
    listener = ImageStreamListener(
      (info, _) {
        if (mounted && info.image.height > 0) {
          setState(() {
            _aspectRatios[index] = info.image.width / info.image.height;
          });
        }
        stream.removeListener(listener);
      },
      onError: (_, _) => stream.removeListener(listener),
    );
    stream.addListener(listener);
  }

  Widget _buildBannerImage(String imageSrc) {
    final fit = widget.height != null ? BoxFit.cover : BoxFit.fitWidth;
    if (imageSrc.startsWith('data:image') ||
        imageSrc.startsWith('http://') ||
        imageSrc.startsWith('https://')) {
      return AppImage(
        imageSrc,
        fit: fit,
        alignment: widget.imageAlignment,
        width: double.infinity,
        height: widget.height,
      );
    }
    return Image.asset(
      imageSrc.isNotEmpty ? imageSrc : AssetConstants.banner,
      fit: fit,
      alignment: widget.imageAlignment,
      width: double.infinity,
      height: widget.height,
      errorBuilder: (context, error, stackTrace) => Image.asset(
        AssetConstants.banner,
        fit: fit,
        alignment: widget.imageAlignment,
        width: double.infinity,
        height: widget.height,
      ),
    );
  }

  Widget _bannerFrame(Widget child) => Container(
    width: double.infinity,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(16),
      boxShadow: [
        BoxShadow(
          color: AppColors.navy.withValues(alpha: 0.08),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: child,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final banners = widget.banners;

    if (banners.isEmpty) {
      return _bannerFrame(_buildBannerImage(widget.fallbackImage ?? ''));
    }

    if (banners.length == 1) {
      return _bannerFrame(_buildBannerImage(banners.first.image));
    }

    for (var i = 0; i < banners.length; i++) {
      _resolveAspectRatio(i, banners[i].image);
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width - 32;
        final ratio = _aspectRatios[_currentIndex] ?? (16 / 9);
        final height = widget.height ?? (width / ratio);

        final dots = Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            banners.length,
            (i) => AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: _currentIndex == i ? 18 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: _currentIndex == i
                    ? AppColors.gold
                    : (widget.inactiveDotColor ??
                          (widget.overlayDots
                              ? Colors.white.withValues(alpha: 0.55)
                              : Colors.white.withValues(alpha: 0.35))),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
        );

        final pager = AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: height,
          child: PageView.builder(
            itemCount: banners.length,
            onPageChanged: (i) => setState(() => _currentIndex = i),
            itemBuilder: (_, i) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: _bannerFrame(_buildBannerImage(banners[i].image)),
            ),
          ),
        );

        if (widget.overlayDots) {
          return Stack(
            alignment: Alignment.bottomCenter,
            children: [
              pager,
              Positioned(
                left: 2,
                right: 2,
                bottom: 0,
                child: IgnorePointer(
                  child: Container(
                    height: 36,
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(16),
                      ),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.38),
                        ],
                      ),
                    ),
                    alignment: Alignment.bottomCenter,
                    padding: const EdgeInsets.only(bottom: 8),
                    child: dots,
                  ),
                ),
              ),
            ],
          );
        }

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            pager,
            SizedBox(height: widget.height != null ? 6 : 10),
            dots,
          ],
        );
      },
    );
  }
}

/// Middle promotional banner on Home: renders `banners.middle` at full height
/// when provided by the API, otherwise falls back to the callback banner.
class HomeMiddlePromoBanner extends StatelessWidget {
  final List<PromotionalBanner> banners;

  const HomeMiddlePromoBanner({super.key, this.banners = const []});

  void _showCallbackSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _RequestCallbackSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (banners.isNotEmpty) {
      return HomeBannerCarousel(banners: banners);
    }
    return _CallbackPromoBanner(
      onRequestCallback: () => _showCallbackSheet(context),
    );
  }
}

/// Bottom promotional banner on Home: renders `banners.bottom` at full height
/// when provided by the API, otherwise falls back to the multisession banner.
class HomeBottomPromoBanner extends StatelessWidget {
  final List<PromotionalBanner> banners;
  final VoidCallback onBookNow;

  const HomeBottomPromoBanner({
    super.key,
    this.banners = const [],
    required this.onBookNow,
  });

  @override
  Widget build(BuildContext context) {
    if (banners.isNotEmpty) {
      return HomeBannerCarousel(banners: banners);
    }
    return _MultisessionSavingsBanner(onBookNow: onBookNow);
  }
}

/// Promotional banners placed at the bottom of the Home screen:
/// 1. Expert consultation callback banner.
/// 2. Multi-session spa/beauty savings banner.
class HomeBottomPromoBanners extends StatelessWidget {
  final VoidCallback onBookNow;

  const HomeBottomPromoBanners({super.key, required this.onBookNow});

  void _showCallbackSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _RequestCallbackSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CallbackPromoBanner(
          onRequestCallback: () => _showCallbackSheet(context),
        ),
        const SizedBox(height: 16),
        _MultisessionSavingsBanner(onBookNow: onBookNow),
      ],
    );
  }
}

class _CallbackPromoBanner extends StatelessWidget {
  final VoidCallback onRequestCallback;

  const _CallbackPromoBanner({required this.onRequestCallback});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Container(
        constraints: const BoxConstraints(minHeight: 168),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFF4EDE4), Color(0xFFE9DDD0)],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              right: 0,
              top: 0,
              bottom: 0,
              width: 170,
              child: ShaderMask(
                shaderCallback: (bounds) => const LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [Colors.transparent, Colors.black, Colors.black],
                  stops: [0.0, 0.34, 1.0],
                ).createShader(bounds),
                blendMode: BlendMode.dstIn,
                child: Image.asset(
                  AssetConstants.onboardingPricing,
                  fit: BoxFit.cover,
                  alignment: const Alignment(0.15, -0.35),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 140, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Confused about\nBeauty Treatments?',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF4D3524),
                      height: 1.2,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Get answers in 5 mins.',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF6E5746),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Material(
                    color: const Color(0xFF5D422C),
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      onTap: onRequestCallback,
                      borderRadius: BorderRadius.circular(10),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 9,
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: const [
                              Icon(
                                Icons.phone_in_talk_outlined,
                                size: 15,
                                color: Colors.white,
                              ),
                              SizedBox(width: 7),
                              Text(
                                'Request Callback',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    '*T&C APPLY',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF7D6857),
                      letterSpacing: 0.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MultisessionSavingsBanner extends StatelessWidget {
  final VoidCallback onBookNow;

  const _MultisessionSavingsBanner({required this.onBookNow});

  static const _tiers = [
    (amount: '₹300', subtitle: 'On 2 Sessions'),
    (amount: '₹700', subtitle: 'On 4 Sessions'),
    (amount: '₹1500', subtitle: 'On 6 Sessions'),
  ];

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Material(
        color: const Color(0xFF4A2E14),
        child: InkWell(
          onTap: onBookNow,
          child: Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        const Color(0xFF42270E).withValues(alpha: 0.88),
                        const Color(0xFF563414).withValues(alpha: 0.30),
                        const Color(0xFF3E230B).withValues(alpha: 0.88),
                      ],
                      stops: const [0.0, 0.5, 1.0],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 24, 14, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    RichText(
                      textAlign: TextAlign.center,
                      text: const TextSpan(
                        style: TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          height: 1.18,
                          shadows: [
                            Shadow(
                              color: Color(0x66000000),
                              blurRadius: 8,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        children: [
                          TextSpan(text: 'More '),
                          TextSpan(
                            text: 'Relaxation,\n',
                            style: TextStyle(
                              fontStyle: FontStyle.italic,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          TextSpan(text: 'More Savings'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.bottomCenter,
                      children: [
                        Container(
                          margin: const EdgeInsets.only(bottom: 14),
                          padding: const EdgeInsets.fromLTRB(20, 9, 20, 20),
                          decoration: BoxDecoration(
                            color: const Color(
                              0xFF4F3116,
                            ).withValues(alpha: 0.55),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.42),
                            ),
                          ),
                          child: const Text(
                            'With Spa Multisession',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        Material(
                          color: const Color(0xFFF6EFE6),
                          elevation: 3,
                          shadowColor: Colors.black38,
                          borderRadius: BorderRadius.circular(8),
                          child: InkWell(
                            onTap: onBookNow,
                            borderRadius: BorderRadius.circular(8),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 6,
                              ),
                              child: Text(
                                'Book Now',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF4A2E14),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 108),
                    Row(
                      children: [
                        for (int i = 0; i < _tiers.length; i++) ...[
                          if (i > 0) const SizedBox(width: 8),
                          Expanded(
                            child: _SavingsTierCard(
                              amount: _tiers[i].amount,
                              subtitle: _tiers[i].subtitle,
                              onTap: onBookNow,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SavingsTierCard extends StatelessWidget {
  final String amount;
  final String subtitle;
  final VoidCallback onTap;

  const _SavingsTierCard({
    required this.amount,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(top: 9),
            padding: const EdgeInsets.fromLTRB(6, 16, 6, 10),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0xFF9C5E22).withValues(alpha: 0.92),
                  const Color(0xFF63360D).withValues(alpha: 0.94),
                ],
              ),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: const Color(0xFFF6D9B4).withValues(alpha: 0.35),
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x44000000),
                  blurRadius: 8,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    amount,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      height: 1.05,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'OFF',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFFF3E2CE),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFFF6EFE6),
              borderRadius: BorderRadius.circular(999),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x28000000),
                  blurRadius: 4,
                  offset: Offset(0, 1),
                ),
              ],
            ),
            child: const Text(
              'UPTO',
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w800,
                color: Color(0xFF63360D),
                letterSpacing: 0.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RequestCallbackSheet extends StatefulWidget {
  const _RequestCallbackSheet();

  @override
  State<_RequestCallbackSheet> createState() => _RequestCallbackSheetState();
}

class _RequestCallbackSheetState extends State<_RequestCallbackSheet> {
  late final TextEditingController _phoneController;
  String _selectedTopic = 'Skincare & Facials';

  static const _topics = [
    'Skincare & Facials',
    'Bridal Makeup',
    'Hair Spa & Care',
    'Body & Waxing',
  ];

  @override
  void initState() {
    super.initState();
    final phone = (AuthSession.currentUser?['phone'] as String?)?.trim() ?? '';
    _phoneController = TextEditingController(text: phone);
  }

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_phoneController.text.trim().length < 8) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid mobile number for callback.'),
        ),
      );
      return;
    }
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Callback requested for $_selectedTopic. Our beauty expert will call you in 5 mins.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return KeyboardInsetPadding(
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Request a Callback',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Speak with a Nova Beauty specialist within 5 minutes.',
                  style: TextStyle(fontSize: 13, color: AppColors.textMuted),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final topic in _topics)
                      ChoiceChip(
                        label: Text(topic),
                        selected: _selectedTopic == topic,
                        selectedColor: AppColors.goldTint,
                        onSelected: (_) =>
                            setState(() => _selectedTopic = topic),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: 'Mobile Number',
                    hintText: 'Enter your 10-digit mobile number',
                    prefixIcon: const Icon(Icons.phone_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.navy,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Confirm Callback',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
