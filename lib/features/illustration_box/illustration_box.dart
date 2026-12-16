import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class IllustrationBox extends StatelessWidget {
  final String asset;
  final double height;
  final double horizontalPadding;

  const IllustrationBox({
    super.key,
    required this.asset,
    this.height = 220,
    this.horizontalPadding = 24,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
      decoration: BoxDecoration(
        color: const Color(0xFF3B2F9F).withOpacity(0.06),
        borderRadius: BorderRadius.circular(24),
      ),
      alignment: Alignment.center,
      child: SvgPicture.asset(
        asset,
        height: height - 24,
        fit: BoxFit.contain,
      ),
    );
  }
}