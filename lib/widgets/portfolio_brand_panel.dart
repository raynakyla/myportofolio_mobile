import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:myportofolio_mobile/theme/portfolio_colors.dart';

/// The Home identity panel. Its blur is clipped to the glass surface only.
class PortfolioBrandPanel extends StatelessWidget {
  const PortfolioBrandPanel({super.key, required this.label});

  final String label;

  static const fullName = 'Rayna Kayla Rayvanka';
  static const _padding = 18.0;
  static const _verticalMargin = 12.0;
  static const _labelStyle = TextStyle(
    fontFamily: 'DM Sans',
    fontSize: 10.5,
    fontWeight: FontWeight.w700,
    letterSpacing: 2.1,
    height: 1.4,
    color: PortfolioColors.roseInk,
  );

  static TextStyle _nameStyle(BuildContext context) => TextStyle(
    fontFamily: 'Playfair Display',
    fontSize: MediaQuery.sizeOf(context).width < 600 ? 26 : 30,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.6,
    height: 1.16,
    color: PortfolioColors.roseInk,
  );

  static TextPainter _measure(
    BuildContext context,
    String text,
    TextStyle style,
    double width,
  ) => TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
  )..layout(maxWidth: width);

  static ({bool horizontal, double nameWidth, double contentHeight}) _layout(
    BuildContext context,
    String label,
    double width,
  ) {
    final horizontalPadding = MediaQuery.sizeOf(context).width < 600
        ? 12.0
        : _padding;
    final innerWidth = math.max(1.0, width - horizontalPadding * 2);
    final name = _measure(context, fullName, _nameStyle(context), innerWidth);
    final caption = _measure(context, label, _labelStyle, innerWidth);
    final horizontal =
        innerWidth >= 540 && name.width + caption.width + 40 <= innerWidth;
    final nameWidth = MediaQuery.sizeOf(context).width < 600
        ? math.min(240.0, innerWidth)
        : horizontal
        ? innerWidth - caption.width - 40
        : innerWidth;
    name.layout(maxWidth: nameWidth);
    final contentHeight = horizontal
        ? math.max(name.height, caption.height)
        : name.height + caption.height + 10;
    name.dispose();
    caption.dispose();
    return (
      horizontal: horizontal,
      nameWidth: nameWidth,
      contentHeight: contentHeight,
    );
  }

  /// Match the actual font metrics, including wrapping and accessibility scale.
  static double toolbarHeight(
    BuildContext context, {
    required String label,
    required double availableWidth,
  }) =>
      _layout(context, label, availableWidth).contentHeight +
      _padding * 2 +
      _verticalMargin * 2;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(24);
    return LayoutBuilder(
      builder: (context, constraints) {
        final layout = _layout(context, label, constraints.maxWidth);
        final name = SizedBox(
          width: layout.nameWidth,
          child: Text(
            fullName,
            key: const ValueKey('home_brand_name'),
            style: _nameStyle(context),
            softWrap: true,
            overflow: TextOverflow.visible,
          ),
        );
        final caption = Text(
          label,
          key: const ValueKey('home_brand_label'),
          style: _labelStyle,
          softWrap: true,
          overflow: TextOverflow.visible,
        );

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: _verticalMargin),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              boxShadow: const [
                BoxShadow(
                  color: Color(0x2489536C),
                  blurRadius: 24,
                  spreadRadius: -5,
                  offset: Offset(0, 8),
                ),
                BoxShadow(
                  color: Color(0x1089536C),
                  blurRadius: 3,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: radius,
              child: Stack(
                children: [
                  // Light behind the filter gives the frost something to soften.
                  const Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            PortfolioColors.cream,
                            Color(0xFFF6DFE9),
                            Color(0xFFEEE8F8),
                            Color(0xFFFFF4D9),
                          ],
                          stops: [0, 0.42, 0.78, 1],
                        ),
                      ),
                    ),
                  ),
                  const Positioned(
                    top: -60,
                    right: 8,
                    width: 180,
                    height: 160,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          colors: [Color(0xB3F0BFD5), Color(0x00F0BFD5)],
                        ),
                      ),
                    ),
                  ),
                  BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xBFFFFFFF),
                            Color(0x35FFF8FD),
                            Color(0x70FFFFFF),
                          ],
                          stops: [0, 0.55, 1],
                        ),
                        borderRadius: radius,
                        border: Border.all(
                          color: const Color(0xF2FFFFFF),
                          width: 1.2,
                        ),
                      ),
                      child: Stack(
                        children: [
                          Positioned(
                            top: -45,
                            right: -50,
                            width: 240,
                            height: 110,
                            child: Transform.rotate(
                              angle: -0.4,
                              child: const DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Color(0x00FFFFFF),
                                      Color(0x7AFFFFFF),
                                      Color(0x00FFFFFF),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const Positioned(
                            top: 2,
                            left: 22,
                            right: 22,
                            height: 1,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Color(0x00FFFFFF),
                                    Colors.white,
                                    Color(0x00FFFFFF),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const Positioned.fill(
                            child: CustomPaint(painter: _GlassRim()),
                          ),
                          Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: MediaQuery.sizeOf(context).width < 600
                                  ? 12
                                  : _padding,
                              vertical: _padding,
                            ),
                            child: DefaultTextStyle(
                              style: _labelStyle,
                              softWrap: true,
                              overflow: TextOverflow.visible,
                              child: layout.horizontal
                                  ? Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [name, caption],
                                    )
                                  : Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        caption,
                                        const SizedBox(height: 10),
                                        name,
                                      ],
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _GlassRim extends CustomPainter {
  const _GlassRim();

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final rim = RRect.fromRectAndRadius(
      bounds.deflate(2.5),
      const Radius.circular(22),
    );
    canvas.drawRRect(
      rim,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xF2FFFFFF),
            Color(0x18FFFFFF),
            Color(0x2689536C),
            Color(0xD9FFFFFF),
          ],
          stops: [0, 0.4, 0.78, 1],
        ).createShader(bounds),
    );
  }

  @override
  bool shouldRepaint(_GlassRim oldDelegate) => false;
}
