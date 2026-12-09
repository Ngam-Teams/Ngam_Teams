import 'dart:typed_data';

Future<bool> savePayslipPdfBytes({
  required Uint8List bytes,
  required String filename,
}) async {
  // Non-web fallback: PDF bytes generated successfully in memory.
  return bytes.isNotEmpty;
}
