import 'package:flutter/material.dart';

import '../../themes/app_tokens.dart';

class ResponsiveLayout extends StatelessWidget {
  const ResponsiveLayout({
    super.key,
    required this.mobileBody,
    required this.desktopBody,
    this.breakpoint = AppBreakpoints.tablet,
  });

  final Widget mobileBody;
  final Widget desktopBody;

  /// Largura a partir da qual [desktopBody] é usado.
  final double breakpoint;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth <= breakpoint) {
          return mobileBody;
        } else {
          return desktopBody;
        }
      },
    );
  }
}
