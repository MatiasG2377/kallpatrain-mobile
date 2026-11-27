import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../themes/app_colors.dart';

/// Pantalla inicial mostrada mientras se verifica si existe una sesión activa.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: Center(
        child: SvgPicture.asset(
          'assets/brand/isotipo-magma.svg',
          width: 64,
          height: 64,
          semanticsLabel: 'Cargando KallpaTrain',
        ),
      ),
    );
  }
}
