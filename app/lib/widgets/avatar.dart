import 'package:flutter/material.dart';
import '../theme.dart';

/// Couleurs d'avatar proposees (meme liste que le backend : sky, lime, coral, violet, paper).
const avatarCouleurs = <String, Color>{
  'sky': C.sky,
  'lime': C.lime,
  'coral': C.coral,
  'violet': C.violet,
  'paper': C.paper,
};

class AvatarCircle extends StatelessWidget {
  const AvatarCircle({super.key, required this.couleur, this.taille = 40, this.selectionne = false});
  final String couleur;
  final double taille;
  final bool selectionne;

  @override
  Widget build(BuildContext context) => Container(
        width: taille,
        height: taille,
        decoration: BoxDecoration(
          color: avatarCouleurs[couleur] ?? C.sky,
          shape: BoxShape.circle,
          border: Border.all(color: C.ink, width: 3),
          boxShadow: selectionne ? const [BoxShadow(color: C.lime, spreadRadius: 4)] : null,
        ),
      );
}

/// Rangee de choix de couleur d'avatar.
class ChoixAvatar extends StatelessWidget {
  const ChoixAvatar({super.key, required this.valeur, required this.onChanged});
  final String valeur;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (final k in avatarCouleurs.keys)
            GestureDetector(onTap: () => onChanged(k), child: AvatarCircle(couleur: k, taille: 50, selectionne: k == valeur)),
        ],
      );
}
