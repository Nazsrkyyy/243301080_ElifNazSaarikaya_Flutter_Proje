import 'package:flutter/material.dart';

Widget buildArGuidanceBody(BuildContext context) {
  return Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(
        'AR kamera görünümü bu sürümde kapalı (harici AR eklentisi kaldırıldı). '
        'Kumanda ve bakım adımları diğer menülerden kullanılabilir.',
        style: Theme.of(context).textTheme.bodyLarge,
        textAlign: TextAlign.center,
      ),
    ),
  );
}
