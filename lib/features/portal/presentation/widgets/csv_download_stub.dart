import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';

import 'package:share_plus/share_plus.dart';

/// No app, abre o compartilhamento do sistema (salvar, planilha, e-mail) com o CSV
/// (UTF-8 com BOM para o Excel). [origin] ancora o popover do iPad.
/// Devolve false se o aparelho não puder compartilhar: o chamador copia o CSV.
Future<bool> downloadCsv(String name, String csv, {Rect? origin}) async {
  try {
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(
            Uint8List.fromList(utf8.encode('\uFEFF$csv')),
            mimeType: 'text/csv',
          ),
        ],
        fileNameOverrides: [name],
        sharePositionOrigin: origin,
      ),
    );
    return true;
  } catch (_) {
    return false;
  }
}
