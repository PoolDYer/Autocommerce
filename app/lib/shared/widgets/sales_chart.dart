import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/errors/money_formatter.dart';
import '../../core/theme/app_theme.dart';
import 'app_motion.dart';

/// Muestra la serie real de ventas confirmadas del servidor cuando está disponible,
/// o la serie ilustrativa en modo DEMO local.
class SalesChart extends StatefulWidget {
  const SalesChart({
    required this.currentMinor,
    this.monthly = false,
    this.remoteSeries = const [],
    this.useIllustrativeHistory = true,
    super.key,
  });
  final int currentMinor;
  final bool monthly;
  final List<({String label, int amountMinor})> remoteSeries;
  final bool useIllustrativeHistory;
  @override
  State<SalesChart> createState() => _SalesChartState();
}

class _SalesChartState extends State<SalesChart> {
  bool bars = false;
  int? selected;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final dark = t.brightness == Brightness.dark;
    final quiet = MediaQuery.disableAnimationsOf(context);

    const weekdays = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
    final today = DateTime.now().weekday;
    final hasRemote = widget.remoteSeries.isNotEmpty;
    final labels = hasRemote
        ? [for (final p in widget.remoteSeries) p.label]
        : widget.monthly
        ? ['Sem 1', 'Sem 2', 'Sem 3', 'Actual']
        : [for (var i = 0; i < 6; i++) weekdays[(today + i) % 7], 'Hoy'];
    final data = hasRemote
        ? [for (final p in widget.remoteSeries) p.amountMinor]
        : widget.useIllustrativeHistory
        ? (widget.monthly
              ? [42000, 56000, 61000, widget.currentMinor]
              : [1200, 3200, 2100, 4100, 2900, 5800, widget.currentMinor])
        : (widget.monthly
              ? [0, 0, 0, widget.currentMinor]
              : [0, 0, 0, 0, 0, 0, widget.currentMinor]);
    final focus = (selected != null && selected! < data.length)
        ? selected!
        : data.length - 1;
    final maxValue = data.reduce(math.max);
    final maxY = (maxValue == 0 ? 100.0 : maxValue * 1.16);
    final points = [
      for (var i = 0; i < data.length; i++)
        FlSpot(i.toDouble(), data[i].toDouble()),
    ];
    final amount = MoneyFormatter.formatPen(data[focus]);
    const accent = AppColors.mint;
    return TactileCard(
      gradient: dark ? AppColors.darkHeroGradient : AppColors.heroGradient,
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
      borderRadius: 28,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ventas confirmadas',
                      style: t.textTheme.bodyMedium?.copyWith(
                        color: AppColors.heroMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: MotionValue(
                        amount,
                        style: t.textTheme.headlineMedium?.copyWith(
                          color: AppColors.onHero,
                          fontSize: 35,
                          letterSpacing: -1.6,
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 84,
                height: 42,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.10),
                    ),
                  ),
                  child: Stack(
                    children: [
                      AnimatedAlign(
                        duration: quiet ? Duration.zero : MotionTokens.fast,
                        curve: MotionTokens.emphasizedDecelerate,
                        alignment: bars
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Padding(
                          padding: const EdgeInsets.all(2),
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: AppColors.mint,
                              borderRadius: BorderRadius.circular(13),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.mint.withValues(alpha: 0.35),
                                  blurRadius: 10,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          for (final bar in [false, true])
                            Expanded(
                              child: Semantics(
                                selected: bars == bar,
                                child: IconButton(
                                  tooltip: bar ? 'Ver barras' : 'Ver línea',
                                  style: IconButton.styleFrom(
                                    minimumSize: const Size(40, 42),
                                    padding: EdgeInsets.zero,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    backgroundColor: Colors.transparent,
                                    foregroundColor: bars == bar
                                        ? AppColors.primaryDeep
                                        : AppColors.heroMuted,
                                  ),
                                  onPressed: () {
                                    if (bars != bar) {
                                      HapticFeedback.selectionClick();
                                      setState(() => bars = bar);
                                    }
                                  },
                                  icon: Icon(
                                    bar
                                        ? LucideIcons.chartColumn
                                        : LucideIcons.chartLine,
                                    size: 19,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              Icon(LucideIcons.calendarDays, size: 14, color: accent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${labels[focus]} · ${widget.monthly ? "Mes en curso" : "7 días"} · DEMO',
                  style: t.textTheme.bodySmall?.copyWith(
                    color: AppColors.heroMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, box) {
              final step = box.maxWidth / data.length;
              void select(double x) {
                final i = (x / step).floor().clamp(0, data.length - 1);
                if (i != focus) {
                  HapticFeedback.selectionClick();
                  setState(() => selected = i);
                }
              }

              final grid = FlGridData(
                drawVerticalLine: false,
                horizontalInterval: maxY / 3,
                getDrawingHorizontalLine: (_) => FlLine(
                  color: Colors.white.withValues(alpha: .15),
                  dashArray: [4, 5],
                ),
              );
              const titles = FlTitlesData(show: false);
              final border = FlBorderData(show: false);
              return Column(
                children: [
                  Semantics(
                    label: 'Ventas de ejemplo. ${labels[focus]}',
                    value: amount,
                    increasedValue: focus < data.length - 1
                        ? MoneyFormatter.formatPen(data[focus + 1])
                        : null,
                    decreasedValue: focus > 0
                        ? MoneyFormatter.formatPen(data[focus - 1])
                        : null,
                    onIncrease: focus < data.length - 1
                        ? () => setState(() => selected = focus + 1)
                        : null,
                    onDecrease: focus > 0
                        ? () => setState(() => selected = focus - 1)
                        : null,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapUp: (e) => select(e.localPosition.dx),
                      onHorizontalDragUpdate: (e) => select(e.localPosition.dx),
                      child: RepaintBoundary(
                        child: SizedBox(
                          height: 115,
                          width: double.infinity,
                          child: IgnorePointer(
                            child: TweenAnimationBuilder<double>(
                              key: ValueKey(bars),
                              tween: Tween(begin: 0, end: 1),
                              duration: quiet
                                  ? Duration.zero
                                  : const Duration(milliseconds: 420),
                              curve: Curves.easeOutCubic,
                              builder: (_, fraction, _) => bars
                                  ? BarChart(
                                      BarChartData(
                                        minY: 0,
                                        maxY: maxY,
                                        alignment:
                                            BarChartAlignment.spaceAround,
                                        barTouchData: BarTouchData(
                                          enabled: false,
                                        ),
                                        titlesData: titles,
                                        borderData: border,
                                        gridData: grid,
                                        barGroups: [
                                          for (var i = 0; i < data.length; i++)
                                            BarChartGroupData(
                                              x: i,
                                              barRods: [
                                                BarChartRodData(
                                                  toY: data[i] * fraction,
                                                  width: math.min(
                                                    step * .55,
                                                    34,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                  color: i == focus
                                                      ? accent
                                                      : accent.withValues(
                                                          alpha: .29,
                                                        ),
                                                ),
                                              ],
                                            ),
                                        ],
                                      ),
                                      duration: Duration.zero,
                                    )
                                  : LineChart(
                                      LineChartData(
                                        minX: -.5,
                                        maxX: data.length - .5,
                                        minY: 0,
                                        maxY: maxY,
                                        gridData: grid,
                                        borderData: border,
                                        titlesData: titles,
                                        lineTouchData: const LineTouchData(
                                          enabled: false,
                                        ),
                                        extraLinesData: ExtraLinesData(
                                          extraLinesOnTop: false,
                                          verticalLines: [
                                            VerticalLine(
                                              x: focus.toDouble(),
                                              color: accent.withValues(
                                                alpha: .45,
                                              ),
                                              dashArray: [4, 4],
                                              strokeWidth: 1.3,
                                            ),
                                          ],
                                        ),
                                        lineBarsData: [
                                          LineChartBarData(
                                            spots: [
                                              for (final p in points)
                                                FlSpot(p.x, p.y * fraction),
                                            ],
                                            isCurved: true,
                                            curveSmoothness: .32,
                                            preventCurveOverShooting: true,
                                            isStrokeCapRound: true,
                                            color: accent,
                                            barWidth: 3.5,
                                            belowBarData: BarAreaData(
                                              show: true,
                                              gradient: LinearGradient(
                                                begin: Alignment.topCenter,
                                                end: Alignment.bottomCenter,
                                                colors: [
                                                  accent.withValues(alpha: .27),
                                                  accent.withValues(alpha: .01),
                                                ],
                                              ),
                                            ),
                                            dotData: FlDotData(
                                              checkToShowDot: (spot, _) =>
                                                  spot.x == focus,
                                              getDotPainter: (_, _, _, _) =>
                                                  FlDotCirclePainter(
                                                    radius: 5,
                                                    color:
                                                        AppColors.primaryDeep,
                                                    strokeWidth: 3.5,
                                                    strokeColor: accent,
                                                  ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      duration: Duration.zero,
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      for (var i = 0; i < labels.length; i++)
                        Expanded(
                          child: Semantics(
                            selected: i == focus,
                            button: true,
                            child: InkWell(
                              onTap: () {
                                if (i != focus) {
                                  HapticFeedback.selectionClick();
                                  setState(() => selected = i);
                                }
                              },
                              borderRadius: BorderRadius.circular(10),
                              child: AnimatedContainer(
                                duration: quiet
                                    ? Duration.zero
                                    : MotionTokens.fast,
                                curve: MotionTokens.emphasized,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 5,
                                  horizontal: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: i == focus
                                      ? accent.withValues(alpha: 0.16)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    labels[i],
                                    style: t.textTheme.labelMedium?.copyWith(
                                      color: i == focus
                                          ? accent
                                          : AppColors.heroMuted,
                                      fontWeight: i == focus
                                          ? FontWeight.w800
                                          : FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
