import 'dart:convert';
import 'dart:io';

import 'package:csv/csv.dart';
import 'package:excel/excel.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

class FileExportService {
  FileExportService._();

  /// Sanitizes text to remove or convert non-Latin1 / unsupported Unicode characters
  /// such as em-dash (—), en-dash (–), curly quotes, bullets, etc.
  static String cleanPdfText(dynamic value) {
    if (value == null) return '';
    var str = value.toString();
    str = str
        .replaceAll('—', '-') // em dash \u2014
        .replaceAll('–', '-') // en dash \u2013
        .replaceAll('―', '-') // horizontal bar \u2015
        .replaceAll('“', '"') // left double quote \u201C
        .replaceAll('”', '"') // right double quote \u201D
        .replaceAll('’', "'") // right single quote \u2019
        .replaceAll('‘', "'") // left single quote \u2018
        .replaceAll('…', '...') // ellipsis \u2026
        .replaceAll('•', '*') // bullet \u2022
        .replaceAll('·', '*')
        .replaceAll('™', '(TM)')
        .replaceAll('®', '(R)')
        .replaceAll('©', '(C)')
        .replaceAll('≤', '<=')
        .replaceAll('≥', '>=')
        .replaceAll('≠', '!=')
        .replaceAll('×', 'x')
        .replaceAll('÷', '/');
    return str;
  }

  static Uint8List csvBytes(List<List<dynamic>> rows) =>
      Uint8List.fromList(utf8.encode(const ListToCsvConverter().convert(rows)));

  /// Finds the best directory to save files on the device.
  static Future<String> _getExportDirectory() async {
    if (kIsWeb) return '';
    try {
      if (!kIsWeb && Platform.isAndroid) {
        // First try the public Download directory
        final publicDownload = Directory('/storage/emulated/0/Download');
        if (await publicDownload.exists()) {
          return publicDownload.path;
        }
        final externalDir = await getExternalStorageDirectory();
        if (externalDir != null) return externalDir.path;
      }
      final downloadDir = await getDownloadsDirectory();
      if (downloadDir != null) return downloadDir.path;
      final docDir = await getApplicationDocumentsDirectory();
      return docDir.path;
    } catch (_) {
      try {
        final docDir = await getApplicationDocumentsDirectory();
        return docDir.path;
      } catch (_) {
        return '';
      }
    }
  }

  /// Core method to save any file bytes reliably across Web, Android, iOS, and Desktop.
  static Future<String> saveFileBytes({
    required String fileName,
    required String extension,
    required Uint8List bytes,
    required MimeType mimeType,
    String? mimeTypeString,
  }) async {
    final sanitizedBase = fileName
        .replaceAll(RegExp(r'[^\w\.-]'), '_')
        .replaceAll(RegExp(r'_+'), '_');
    final extClean = extension.replaceAll('.', '');
    final fullName = sanitizedBase.endsWith('.$extClean')
        ? sanitizedBase
        : '$sanitizedBase.$extClean';

    // On Web, use FileSaver directly to trigger browser download
    if (kIsWeb) {
      try {
        return await FileSaver.instance.saveFile(
          name: sanitizedBase,
          bytes: bytes,
          fileExtension: extClean,
          mimeType: mimeType,
        );
      } catch (_) {
        return fullName;
      }
    }

    String? savedFilePath;
    String targetDir = '';

    try {
      targetDir = await _getExportDirectory();
      if (targetDir.isNotEmpty) {
        final file = File('$targetDir/$fullName');
        await file.writeAsBytes(bytes, flush: true);
        savedFilePath = file.path;
      }
    } catch (_) {
      try {
        final docDir = await getApplicationDocumentsDirectory();
        final file = File('${docDir.path}/$fullName');
        await file.writeAsBytes(bytes, flush: true);
        savedFilePath = file.path;
        targetDir = docDir.path;
      } catch (_) {}
    }

    // Call FileSaver with filePath to register file without opening broken directory picker
    try {
      await FileSaver.instance.saveFile(
        name: sanitizedBase,
        bytes: bytes,
        fileExtension: extClean,
        mimeType: mimeType,
        filePath: targetDir.isNotEmpty ? targetDir : null,
      );
    } catch (_) {}

    // On mobile devices, share the file so user can immediately open, print, or save
    if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
      try {
        if (savedFilePath != null && await File(savedFilePath).exists()) {
          await SharePlus.instance.share(
            ShareParams(
              files: [
                XFile(
                  savedFilePath,
                  mimeType: mimeTypeString ?? 'application/octet-stream',
                  name: fullName,
                ),
              ],
              fileNameOverrides: [fullName],
              downloadFallbackEnabled: true,
            ),
          );
        } else {
          await SharePlus.instance.share(
            ShareParams(
              files: [
                XFile.fromData(
                  bytes,
                  mimeType: mimeTypeString ?? 'application/octet-stream',
                  name: fullName,
                ),
              ],
              fileNameOverrides: [fullName],
              downloadFallbackEnabled: true,
            ),
          );
        }
      } catch (_) {}
    }

    return savedFilePath ?? fullName;
  }

  static Future<String> saveCsv({
    required String fileName,
    required List<List<dynamic>> rows,
  }) async {
    final bytes = csvBytes(rows);
    return saveFileBytes(
      fileName: fileName,
      extension: 'csv',
      bytes: bytes,
      mimeType: MimeType.csv,
      mimeTypeString: 'text/csv',
    );
  }

  static Future<String> saveExcel({
    required String fileName,
    required List<List<dynamic>> rows,
  }) async {
    final workbook = Excel.createExcel();
    final sheet = workbook['Sheet1'];
    for (final row in rows) {
      sheet.appendRow(
        row.map((value) => TextCellValue(cleanPdfText(value))).toList(),
      );
    }
    final encoded = workbook.encode();
    if (encoded == null) throw Exception('Unable to create Excel file.');
    final bytes = Uint8List.fromList(encoded);
    return saveFileBytes(
      fileName: fileName,
      extension: 'xlsx',
      bytes: bytes,
      mimeType: MimeType.microsoftExcel,
      mimeTypeString:
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    );
  }

  static Future<String> savePdf({
    required String fileName,
    required Uint8List bytes,
  }) async {
    return saveFileBytes(
      fileName: fileName,
      extension: 'pdf',
      bytes: bytes,
      mimeType: MimeType.pdf,
      mimeTypeString: 'application/pdf',
    );
  }

  static Future<void> printPdf({
    required String name,
    required Uint8List bytes,
  }) => Printing.layoutPdf(name: cleanPdfText(name), onLayout: (_) async => bytes);

  static Future<void> sharePdf({
    required String fileName,
    required Uint8List bytes,
    String? text,
  }) async {
    final cleanName = cleanPdfText(fileName).replaceAll(RegExp(r'[^\w\.-]'), '_');
    final fullName = cleanName.endsWith('.pdf') ? cleanName : '$cleanName.pdf';
    await SharePlus.instance.share(
      ShareParams(
        text: text != null ? cleanPdfText(text) : null,
        files: [
          XFile.fromData(
            bytes,
            mimeType: 'application/pdf',
            name: fullName,
          ),
        ],
        fileNameOverrides: [fullName],
        downloadFallbackEnabled: true,
      ),
    );
  }

  static Future<pw.ThemeData> _getPdfTheme() async {
    try {
      final fontRegular = await PdfGoogleFonts.robotoRegular();
      final fontBold = await PdfGoogleFonts.robotoBold();
      return pw.ThemeData.withFont(base: fontRegular, bold: fontBold);
    } catch (_) {
      return pw.ThemeData.base();
    }
  }

  static Future<Uint8List> qrPdf({
    required String title,
    required String payload,
  }) async {
    final cleanTitle = cleanPdfText(title);
    final cleanPayload = cleanPdfText(payload);
    final theme = await _getPdfTheme();

    final document = pw.Document(theme: theme);
    document.addPage(
      pw.Page(
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            pw.Text(
              cleanTitle,
              style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 24),
            pw.BarcodeWidget(
              barcode: pw.Barcode.qrCode(),
              data: cleanPayload,
              width: 200,
              height: 200,
            ),
            pw.SizedBox(height: 24),
            pw.Text(
              cleanPayload,
              style: const pw.TextStyle(fontSize: 10),
              textAlign: pw.TextAlign.center,
            ),
          ],
        ),
      ),
    );
    return document.save();
  }

  static Future<Uint8List> tablePdf({
    required String title,
    String? subtitle,
    required List<String> headers,
    required List<List<dynamic>> rows,
  }) async {
    final cleanTitle = cleanPdfText(title);
    final cleanSubtitle = subtitle != null ? cleanPdfText(subtitle) : null;
    final cleanHeaders = headers.map(cleanPdfText).toList();
    final cleanRows = rows
        .map((row) => row.map(cleanPdfText).toList())
        .toList();

    final theme = await _getPdfTheme();
    final document = pw.Document(theme: theme);

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(28),
        build: (_) => [
          pw.Text(
            cleanTitle,
            style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
          ),
          if (cleanSubtitle != null && cleanSubtitle.isNotEmpty) ...[
            pw.SizedBox(height: 4),
            pw.Text(
              cleanSubtitle,
              style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey700),
            ),
          ],
          pw.SizedBox(height: 14),
          pw.TableHelper.fromTextArray(
            headers: cleanHeaders,
            data: cleanRows,
            headerStyle: pw.TextStyle(
              fontSize: 10,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.white,
            ),
            headerDecoration: const pw.BoxDecoration(
              color: PdfColor.fromInt(0xFF262626),
            ),
            cellStyle: const pw.TextStyle(fontSize: 9),
            cellAlignment: pw.Alignment.centerLeft,
            cellHeight: 28,
            headerHeight: 32,
          ),
        ],
      ),
    );
    return document.save();
  }
}
