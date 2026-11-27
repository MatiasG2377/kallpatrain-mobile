import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../themes/app_colors.dart';

/// Marca horizontal compacta (isotipo + wordmark KallpaTrain).
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 36});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SvgPicture.asset(
          'assets/brand/isotipo-magma.svg',
          width: size,
          height: size,
          semanticsLabel: 'KallpaTrain',
        ),
        const SizedBox(width: 10),
        RichText(
          text: TextSpan(
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.6,
                ),
            children: const [
              TextSpan(text: 'Kallpa', style: TextStyle(color: AppColors.textPrimary)),
              TextSpan(text: 'Train', style: TextStyle(color: AppColors.primary)),
            ],
          ),
        ),
      ],
    );
  }
}
