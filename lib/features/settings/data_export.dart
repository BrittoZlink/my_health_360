import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/storage/storage.dart';
import '../dashboard_reports/report_data.dart';
import '../nutrition/nutrition_state.dart';

// ---- Backup (everything on the device as one JSON file) -------------------

const kBackupApp = 'my_health_360';
const kBackupVersion = 1;

/// Every preference key with its type, so a restore writes back exactly the same values.
String buildBackupJson(SharedPreferences prefs, {DateTime? now}) {
  final data = <String, Map<String, dynamic>>{};
  for (final k in prefs.getKeys()) {
    final v = prefs.get(k);
    if (v is String) {
      data[k] = {'t': 's', 'v': v};
    } else if (v is int) {
      data[k] = {'t': 'i', 'v': v};
    } else if (v is double) {
      data[k] = {'t': 'd', 'v': v};
    } else if (v is bool) {
      data[k] = {'t': 'b', 'v': v};
    } else if (v is List) {
      data[k] = {'t': 'l', 'v': v.map((e) => '$e').toList()};
    }
  }
  return const JsonEncoder.withIndent(' ').convert({
    'app': kBackupApp,
    'version': kBackupVersion,
    'exportedAt': (now ?? DateTime.now()).toIso8601String(),
    'data': data,
  });
}

class BackupException implements Exception {
  BackupException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Replaces everything on the device with the backup. Returns the number of keys restored.
/// The file is fully checked before anything is changed.
Future<int> restoreBackupJson(SharedPreferences prefs, String json) async {
  final Map<String, dynamic> root;
  try {
    root = jsonDecode(json) as Map<String, dynamic>;
  } catch (_) {
    throw BackupException('This file is not a My Health 360 backup.');
  }
  if (root['app'] != kBackupApp || root['data'] is! Map) {
    throw BackupException('This file is not a My Health 360 backup.');
  }
  if ((root['version'] as num? ?? 0) > kBackupVersion) {
    throw BackupException('This backup was made by a newer version of the app.');
  }
  final data = (root['data'] as Map).cast<String, dynamic>();
  // Validate first.
  for (final e in data.entries) {
    final m = e.value;
    if (m is! Map || m['t'] is! String || !m.containsKey('v')) {
      throw BackupException('The backup file is damaged.');
    }
  }
  await prefs.clear();
  for (final e in data.entries) {
    final m = e.value as Map;
    final v = m['v'];
    switch (m['t']) {
      case 's':
        await prefs.setString(e.key, v as String);
      case 'i':
        await prefs.setInt(e.key, (v as num).toInt());
      case 'd':
        await prefs.setDouble(e.key, (v as num).toDouble());
      case 'b':
        await prefs.setBool(e.key, v as bool);
      case 'l':
        await prefs.setStringList(e.key, (v as List).map((x) => '$x').toList());
    }
  }
  return data.length;
}

// ---- CSV ------------------------------------------------------------------

String _csvCell(Object? v) {
  final s = v == null ? '' : '$v';
  return (s.contains(',') || s.contains('"') || s.contains('\n'))
      ? '"${s.replaceAll('"', '""')}"'
      : s;
}

String toCsv(List<List<Object?>> rows) => rows.map((r) => r.map(_csvCell).join(',')).join('\n');

/// One row per day: calories, macros, fibre, water, steps, sleep, exercise, weight.
String dailySummaryCsv(List<DayStat> stats) => toCsv([
      [
        'date',
        'calories_kcal',
        'protein_g',
        'carbs_g',
        'fat_g',
        'fibre_g',
        'water_ml',
        'steps',
        'sleep_hours',
        'exercise_min',
        'exercise_kcal',
        'weight_kg',
        'tracked_km',
        'resting_bpm',
        'ride_km'
      ],
      for (final s in stats)
        [
          dayKey(s.date),
          s.kcal.round(),
          s.protein.toStringAsFixed(1),
          s.carbs.toStringAsFixed(1),
          s.fat.toStringAsFixed(1),
          s.fibre.toStringAsFixed(1),
          s.waterMl,
          s.steps,
          (s.sleepMin / 60).toStringAsFixed(2),
          s.workoutMin,
          s.workoutKcal,
          s.weightKg?.toStringAsFixed(1) ?? '',
          s.trackedKm == 0 ? '' : s.trackedKm.toStringAsFixed(2),
          s.restingBpm?.round() ?? '',
          s.rideKm == 0 ? '' : s.rideKm.toStringAsFixed(2),
        ],
    ]);

/// Every food entry ever logged.
String foodDiaryCsv(List<FoodEntry> entries) {
  final sorted = [...entries]..sort((a, b) => a.date.compareTo(b.date));
  return toCsv([
    ['date', 'meal', 'food', 'serving', 'quantity', 'calories_kcal', 'protein_g', 'carbs_g', 'fat_g', 'fibre_g'],
    for (final e in sorted)
      [
        e.date,
        e.meal.label,
        e.name,
        e.serving,
        e.qty,
        e.totalKcal.round(),
        e.totalProtein.toStringAsFixed(1),
        e.totalCarbs.toStringAsFixed(1),
        e.totalFat.toStringAsFixed(1),
        e.totalFibre.toStringAsFixed(1),
      ]
  ]);
}

// ---- PDF report -----------------------------------------------------------

/// A readable report for the last days: averages, goals and a day-by-day table.
Future<Uint8List> buildReportPdf({
  required String name,
  required List<DayStat> stats,
  required DailyGoals goals,
  DateTime? now,
}) async {
  final s = summarize(stats);
  final doc = pw.Document(title: 'My Health 360 report', author: 'My Health 360');
  final df = DateFormat('d MMM');
  final generated = DateFormat('d MMM yyyy').format(now ?? DateTime.now());

  pw.Widget kv(String k, String v) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 2),
        child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
          pw.Text(k),
          pw.Text(v, style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        ]),
      );

  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(32),
    build: (ctx) => [
      pw.Text('My Health 360', style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold)),
      pw.Text(
          '${name.isEmpty ? 'Health report' : name} - ${df.format(stats.first.date)} to ${df.format(stats.last.date)}'
          ' (generated $generated)'),
      pw.SizedBox(height: 14),
      pw.Text('Averages', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
      pw.Divider(),
      kv('Days with food logged', '${s.loggedDays} of ${s.days}'),
      kv('Calories', '${s.avgKcal.round()} kcal a day (goal ${goals.kcal})'),
      kv('Protein', '${s.avgProtein.round()} g (goal ${goals.protein})'),
      kv('Fibre', '${s.avgFibre.round()} g (goal ${goals.fibre})'),
      kv('Water', '${(s.avgWaterMl / 1000).toStringAsFixed(1)} L (goal ${(goals.waterMl / 1000).toStringAsFixed(1)})'),
      kv('Steps', '${s.avgSteps.round()} (goal ${goals.steps})'),
      kv('Sleep', '${(s.avgSleepMin / 60).toStringAsFixed(1)} h (goal ${(goals.sleepMin / 60).toStringAsFixed(1)})'),
      kv('Exercise', '${s.totalWorkoutMin} min, ${s.totalWorkoutKcal} kcal burned'),
      if (s.weightChangeKg != null)
        kv('Weight change',
            '${s.weightChangeKg! > 0 ? '+' : ''}${s.weightChangeKg!.toStringAsFixed(1)} kg'),
      pw.SizedBox(height: 16),
      pw.Text('Day by day', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
      pw.SizedBox(height: 6),
      pw.TableHelper.fromTextArray(
        headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9),
        cellStyle: const pw.TextStyle(fontSize: 9),
        headers: ['Date', 'kcal', 'Prot g', 'Fibre g', 'Water ml', 'Steps', 'Sleep h', 'Exercise kcal', 'Weight kg'],
        data: [
          for (final d in stats)
            [
              df.format(d.date),
              d.kcal.round(),
              d.protein.round(),
              d.fibre.round(),
              d.waterMl,
              d.steps,
              (d.sleepMin / 60).toStringAsFixed(1),
              d.workoutKcal,
              d.weightKg?.toStringAsFixed(1) ?? '-',
            ],
        ],
      ),
      pw.SizedBox(height: 16),
      pw.Text(
          'This report is for general wellness. Targets and estimates are not medical advice.',
          style: const pw.TextStyle(fontSize: 8)),
    ],
  ));
  return doc.save();
}

// ---- Sharing --------------------------------------------------------------

/// Shares [bytes] as a file named [fileName] (save to Drive, send on WhatsApp, e-mail...).
Future<void> shareFileBytes(Uint8List bytes, String fileName, String mime, {String? text}) async {
  final XFile file;
  if (kIsWeb) {
    file = XFile.fromData(bytes, name: fileName, mimeType: mime);
  } else {
    final dir = await getTemporaryDirectory();
    final path = '${dir.path}/$fileName';
    file = XFile.fromData(bytes, name: fileName, mimeType: mime);
    await file.saveTo(path);
    await SharePlus.instance.share(ShareParams(files: [XFile(path, mimeType: mime)], text: text));
    return;
  }
  await SharePlus.instance.share(ShareParams(files: [file], text: text));
}

String stamp([DateTime? now]) => DateFormat('yyyyMMdd').format(now ?? DateTime.now());
