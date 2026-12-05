import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:aura/features/content_category/domain/content_category.dart';
import 'package:aura/features/content_category/domain/subject_area.dart';
import 'package:aura/features/content_category/presentation/cubit/content_category_cubit.dart';

void main() {
  test('filtra por área e agrupa o resto em Outras', () {
    const keys = ['matematica', 'biologia', 'dir_penal', 'nova_materia'];
    expect(SubjectArea.filter(ContentCategory.concurso, keys, 'direito'), [
      'dir_penal',
    ]);
    expect(
      SubjectArea.filter(ContentCategory.concurso, keys, SubjectArea.otherId),
      ['nova_materia'],
    );
    expect(SubjectArea.filter(ContentCategory.enem, keys, null), keys);
    expect(SubjectArea.filter(ContentCategory.enem, keys, 'natureza'), [
      'biologia',
    ]);
  });

  test('filtro salvo por usuário e objetivo', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    var user = 'u1';
    final cubit = ContentCategoryCubit(prefs, () => user);
    expect(cubit.savedArea(ContentCategory.concurso), isNull);
    await cubit.saveArea(ContentCategory.concurso, 'direito');
    expect(cubit.savedArea(ContentCategory.concurso), 'direito');
    expect(cubit.savedArea(ContentCategory.enem), isNull);
    user = 'u2';
    expect(cubit.savedArea(ContentCategory.concurso), isNull);
    user = 'u1';
    await cubit.saveArea(ContentCategory.concurso, null);
    expect(cubit.savedArea(ContentCategory.concurso), isNull);
  });
}
