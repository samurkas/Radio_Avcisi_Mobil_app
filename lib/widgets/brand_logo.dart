import 'package:flutter/material.dart';

class BrandLogo extends StatelessWidget {
  final double size;
  const BrandLogo({super.key, this.size = 42});
  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/icon/app_icon.png',
    width: size,
    height: size,
    excludeFromSemantics: true,
  );
}
