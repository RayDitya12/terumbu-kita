import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/sea_app_bar.dart';

/// Target radar per Core Drive (spec.md §4.2 — angka desain, bukan hasil
/// ukur). Layar opsional untuk pitch (spec.md §6.1 layar 12).
class OctalysisScreen extends StatelessWidget {
  const OctalysisScreen({super.key});

  static const _labels = [
    'CD1 Meaning',
    'CD2 Achievement',
    'CD3 Empowerment',
    'CD4 Ownership',
    'CD5 Influence',
    'CD6 Scarcity',
    'CD7 Curiosity',
    'CD8 Avoidance',
  ];

  // Target desain radar spec.md §4.2 (White Hat dominan, Black Hat rendah).
  static const _target = [8.0, 8.0, 6.0, 8.0, 7.0, 4.0, 5.0, 5.0];

  // Capaian saat ini = penilaian tim, bukan angka yang diukur dari aplikasi.
  static const _achieved = [8.0, 9.0, 7.0, 8.0, 6.0, 4.0, 6.0, 3.0];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: SeaAppBar(title: AppStrings.octalysisTitle),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          16,
          SeaAppBar.contentTopPadding,
          16,
          16,
        ),
        children: [
          Text(AppStrings.octalysisIntro, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 16),
          SizedBox(
            // Tinggi > lebar terkecil layar: label CD5 digambar fl_chart
            // sedikit di bawah kanvas, jadi butuh ruang ekstra + jarak
            // sebelum legend agar tidak saling menimpa.
            height: 380,
            child: RadarChart(
              RadarChartData(
                radarShape: RadarShape.polygon,
                // R-07 (spec §14): dua seri — target desain vs penilaian tim.
                dataSets: [
                  RadarDataSet(
                    dataEntries: [
                      for (final v in _target) RadarEntry(value: v),
                    ],
                    fillColor: AppColors.teal.withValues(alpha: 0.25),
                    borderColor: AppColors.teal,
                    entryRadius: 4,
                  ),
                  RadarDataSet(
                    dataEntries: [
                      for (final v in _achieved) RadarEntry(value: v),
                    ],
                    fillColor: AppColors.coral.withValues(alpha: 0.20),
                    borderColor: AppColors.coralInk,
                    entryRadius: 4,
                  ),
                ],
                getTitle: (index, _) => RadarChartTitle(text: _labels[index]),
                // Label duduk di dalam kanvas (radius 0.8 * 1.15 = 0.92)
                // supaya CD7/CD3 tidak terpotong tepi layar; jarak ke legend
                // di atas tetap aman.
                titlePositionPercentageOffset: 0.15,
                titleTextStyle: theme.textTheme.labelSmall!,
                tickCount: 4,
              ),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _LegendDot(
                color: AppColors.teal,
                label: AppStrings.octalysisLegendTarget,
              ),
              const SizedBox(width: 16),
              _LegendDot(
                color: AppColors.coralInk,
                label: AppStrings.octalysisLegendAchieved,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Keseimbangan (spec.md §4.3)',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'White Hat (CD1-4) dominan: makna, pencapaian, '
                    'kebebasan memilih, dan rasa memiliki.\n'
                    'Black Hat (CD6-8) dipakai hati-hati dan tidak pernah '
                    'menghukum: karang hanya memudar, bisa pulih dengan '
                    'satu aksi.',
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 6),
      Text(label, style: Theme.of(context).textTheme.labelMedium),
    ],
  );
}
