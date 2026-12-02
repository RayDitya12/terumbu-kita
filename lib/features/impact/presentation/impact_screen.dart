import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/widgets/sea_app_bar.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/constants/impact_constants.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/action_log.dart';

/// Dampak (spec.md §6.1 layar 7): counter kumulatif + grafik 7 hari.
/// CD2: angka dampak membuat kemajuan terasa nyata; CD1: padanan sedotan
/// mengaitkan aksi pribadi ke masalah laut.
class ImpactScreen extends ConsumerWidget {
  const ImpactScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final logs = ref.watch(actionLogsProvider);
    final today = ref.watch(clockProvider).today;
    final totalGrams = logs.fold<double>(0, (sum, l) => sum + l.plasticGrams);

    final dailyGrams = [
      for (var i = 6; i >= 0; i--)
        _gramsOn(logs, today.subtract(Duration(days: i))),
    ];
    final hasData = logs.isNotEmpty;
    final maxGrams = dailyGrams.fold<double>(0, (m, g) => g > m ? g : m);
    // R-06 (spec §14): skala dan garis bantu horizontal supaya label
    // batang tidak lagi menggantung di atas ujung batang tanpa acuan.
    final interval = maxGrams <= 0 ? 10.0 : (maxGrams / 4).ceilToDouble();
    final facts = ref.watch(factsProvider);

    return Scaffold(
      appBar: SeaAppBar(title: AppStrings.impactTitle),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          16,
          SeaAppBar.contentTopPadding,
          16,
          16,
        ),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    Formatters.grams(totalGrams),
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.teal,
                    ),
                  ),
                  Text(AppStrings.impactTotalLabel),
                  const SizedBox(height: 6),
                  Text(
                    Formatters.strawEquivalent(
                      ImpactConstants.strawEquivalent(totalGrams),
                    ),
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.impactWeekLabel,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (!hasData)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Column(
                        children: [
                          Icon(
                            Icons.eco_outlined,
                            size: 40,
                            color: AppColors.teal,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            AppStrings.impactNoData,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            AppStrings.impactNoDataHint,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    SizedBox(
                      height: 180,
                      child: BarChart(
                        BarChartData(
                          maxY: interval * 4,
                          borderData: FlBorderData(show: false),
                          gridData: FlGridData(
                            show: true,
                            drawVerticalLine: false,
                            horizontalInterval: interval,
                            getDrawingHorizontalLine: (value) => FlLine(
                              color: theme.colorScheme.outlineVariant
                                  .withValues(alpha: 0.6),
                              strokeWidth: 1,
                            ),
                          ),
                          titlesData: FlTitlesData(
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 36,
                                interval: interval,
                                getTitlesWidget: (value, _) => Text(
                                  value.toInt().toString(),
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ),
                            topTitles: const AxisTitles(),
                            rightTitles: const AxisTitles(),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                getTitlesWidget: (value, _) {
                                  final date = today.subtract(
                                    Duration(days: 6 - value.toInt()),
                                  );
                                  return Text(
                                    Formatters.shortDate(date).split(',').first,
                                    style: theme.textTheme.labelSmall,
                                  );
                                },
                              ),
                            ),
                          ),
                          barGroups: [
                            for (var i = 0; i < 7; i++)
                              BarChartGroupData(
                                x: i,
                                barRods: [
                                  BarChartRodData(
                                    toY: dailyGrams[i],
                                    width: 18,
                                    color: AppColors.coral,
                                    borderRadius: BorderRadius.circular(6),
                                    // Label angka di atas tiap bar (R-06:
                                    // offset positif = di atas ujung batang).
                                    label: BarChartRodLabel(
                                      show: dailyGrams[i] > 0,
                                      text: dailyGrams[i].toStringAsFixed(0),
                                      offset: const Offset(0, 8),
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.teal,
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
            ),
          ),
          const SizedBox(height: 12),
          // R-06 (spec §14): ruang kosong bawah diisi kartu fakta (mock §7.4).
          facts.when(
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
            data: (list) => list.isEmpty
                ? const SizedBox.shrink()
                : Card(
                    color: AppColors.seaTint,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.emoji_nature,
                                color: AppColors.teal,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                AppStrings.impactFactTitle,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            list.first.text,
                            style: theme.textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${AppStrings.impactFactSourcePrefix}'
                            '${list.first.source}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            icon: const Icon(Icons.share),
            label: const Text(AppStrings.impactShare),
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text(AppStrings.impactShareMock)),
            ),
          ),
        ],
      ),
    );
  }

  double _gramsOn(List<ActionLog> logs, DateTime day) => logs
      .where((l) => Clock.dateOnly(l.timestamp) == day)
      .fold<double>(0, (sum, l) => sum + l.plasticGrams);
}
