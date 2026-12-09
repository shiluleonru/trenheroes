import 'dart:typed_data';

import 'package:pdfrx/pdfrx.dart';

/// Extracts the text of every page of a PDF, on phones and on the web.
Future<String> pdfToText(Uint8List bytes) async {
  await pdfrxFlutterInitialize();
  final doc = await PdfDocument.openData(bytes, sourceName: 'scorecard.pdf');
  try {
    final buffer = StringBuffer();
    for (final page in doc.pages) {
      final text = await page.loadText();
      if (text != null) buffer.writeln(text.fullText);
    }
    return buffer.toString();
  } finally {
    await doc.dispose();
  }
}
