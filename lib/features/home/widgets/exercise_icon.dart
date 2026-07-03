import 'package:flutter/material.dart';

class ExerciseIcon extends StatelessWidget {
  final String kasGrubu;
  final double size;

  const ExerciseIcon({
    super.key,
    required this.kasGrubu,
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) {
    final (iconData, renk) = _styleFor(kasGrubu);
    final iconSize = size * 0.45;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: renk.withValues(alpha: 0.1),
        border: Border.all(color: renk.withValues(alpha: 0.3), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: renk.withValues(alpha: 0.15),
            blurRadius: 8,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Icon(iconData, color: renk, size: iconSize),
    );
  }

  (IconData, Color) _styleFor(String kasGrubu) {
    switch (kasGrubu) {
      case 'Göğüs':
        return (Icons.fitness_center_rounded, const Color(0xFF42A5F5));
      case 'Sırt':
        return (Icons.sports_gymnastics_rounded, const Color(0xFFAB47BC));
      case 'Bacak':
        return (Icons.directions_walk_rounded, const Color(0xFF66BB6A));
      case 'Omuz':
        return (Icons.fitness_center_rounded, const Color(0xFFFFCA28));
      case 'Biceps':
      case 'Triceps':
        return (Icons.bolt_rounded, const Color(0xFFFF7043));
      case 'Karın':
        return (Icons.grid_view_rounded, const Color(0xFF29B6F6));
      case 'Kardiyo':
        return (Icons.directions_run_rounded, const Color(0xFF26A69A));
      case 'Kalistenik':
        return (Icons.accessibility_new_rounded, const Color(0xFFEC407A));
      default:
        return (Icons.fitness_center_rounded, Colors.white);
    }
  }
}
