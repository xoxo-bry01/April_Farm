import 'package:flutter/material.dart';

import 'app_colours.dart';

/// The April Farm logo, used on the splash screen and the main pages.
///
/// Put the logo image at: Assets/Images/logo.png
/// If that file is missing, a paw icon is shown instead, so the app
/// never crashes because of a missing picture.
class AppLogo extends StatelessWidget {
  final double size;

  const AppLogo({super.key, this.size = 100});

  static const String assetPath = 'Assets/Images/logo.png';

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      assetPath,
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) {
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: AppColors.cardSurface,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.primaryOrange, width: 2),
          ),
          child: Icon(
            Icons.pets,
            size: size * 0.5,
            color: AppColors.primaryOrange,
          ),
        );
      },
    );
  }
}
