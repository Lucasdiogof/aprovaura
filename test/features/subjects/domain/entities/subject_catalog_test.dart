import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/features/subjects/domain/entities/subject.dart';
import 'package:aura/features/subjects/domain/entities/subject_names.dart';

/// Every subject in the curriculum (16 classic + 66 new) must be fully
/// presentable in the three languages, with its own icon and accent.
void main() {
  final curriculum =
      jsonDecode(
            File('tool/content/curriculum/curriculum.json').readAsStringSync(),
          )
          as Map<String, dynamic>;
  final areas = <String, String>{
    for (final e in (curriculum['existentes'] as Map).entries)
      e.key as String: (e.value as Map)['area'] as String,
    for (final n in curriculum['novas'] as List)
      (n as Map)['slug'] as String: n['area'] as String,
  };
  final subjects = [for (final k in areas.keys) subjectFromKey(k)];

  double lum(Color c) {
    double f(double v) => v <= 0.03928
        ? v / 12.92
        : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
    return 0.2126 * f(c.r) + 0.7152 * f(c.g) + 0.0722 * f(c.b);
  }

  test('covers all 82 curriculum keys with no unknown fallback', () {
    expect(areas.length, 82);
    for (final s in subjects) {
      expect(
        s is Subject || catalogSubjectMeta.containsKey(s.key),
        isTrue,
        reason: s.key,
      );
    }
  });

  test('every key has name and a specific description in pt/en/es', () {
    const generic = [
      'Questões e tópicos',
      'Questions and topics',
      'Preguntas y temas',
    ];
    for (final s in subjects) {
      for (final l in AppLanguage.values) {
        expect(s.label(l).trim(), isNotEmpty, reason: '${s.key} $l');
        expect(s.label(l), isNot(contains('_')), reason: s.key);
        final d = s.description(l);
        expect(d.length, greaterThan(20), reason: '${s.key} $l');
        expect(generic.any(d.startsWith), isFalse, reason: '${s.key} $l');
      }
      final ds = {for (final l in AppLanguage.values) s.description(l)};
      expect(
        ds.length,
        3,
        reason: '${s.key} descriptions identical across languages',
      );
    }
  });

  test('icons are unique and never the generic fallback', () {
    final icons = [for (final s in subjects) s.icon.codePoint];
    expect(icons.toSet().length, icons.length);
    for (final s in subjects) {
      expect(s.icon, isNot(Icons.bookmark_outline_rounded), reason: s.key);
    }
  });

  test('accents are unique, readable on light and dark, distinct per area', () {
    final colors = [for (final s in subjects) s.accentColor.toARGB32()];
    expect(colors.toSet().length, colors.length);
    for (final s in subjects) {
      if (s == Subject.redacao) continue; // brand violet
      final l = lum(s.accentColor);
      // >= 3:1 against a white surface and against a near-black one.
      expect(1.05 / (l + 0.05), greaterThanOrEqualTo(3), reason: s.key);
      expect((l + 0.05) / 0.07, greaterThanOrEqualTo(3), reason: s.key);
    }
    final keys = areas.keys.toList();
    for (var i = 0; i < keys.length; i++) {
      for (var j = i + 1; j < keys.length; j++) {
        if (areas[keys[i]] != areas[keys[j]]) continue;
        final a = subjectFromKey(keys[i]).accentColor;
        final b = subjectFromKey(keys[j]).accentColor;
        final d = math.sqrt(
          math.pow((a.r - b.r) * 255, 2) +
              math.pow((a.g - b.g) * 255, 2) +
              math.pow((a.b - b.b) * 255, 2),
        );
        expect(d, greaterThan(14), reason: '${keys[i]} vs ${keys[j]}');
      }
    }
  });
}
