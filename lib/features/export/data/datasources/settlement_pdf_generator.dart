import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:smart_split/features/export/domain/entities/settlement_export_payload.dart';

/// Font-byte loader function allowing tests to load TTF assets from disk or
/// memory without requiring a Flutter asset bundle.
typedef PdfFontByteLoader = Future<ByteData> Function(String assetPath);

/// Generates bilingual English (LTR) and Arabic (RTL) settlement summary PDFs
/// using the bundled Amiri TTF fonts so Arabic text renders cleanly without
/// tofu boxes.
class SettlementPdfGenerator {
  /// Creates a [SettlementPdfGenerator].
  const new({this._fontLoader});

  final PdfFontByteLoader? _fontLoader;

  static const String _regularFontAsset = 'assets/fonts/Amiri-Regular.ttf';
  static const String _boldFontAsset = 'assets/fonts/Amiri-Bold.ttf';

  static const PdfColor _emerald = PdfColor.fromInt(0xFF059669);
  static const PdfColor _teal = PdfColor.fromInt(0xFF0D9488);
  static const PdfColor _rose = PdfColor.fromInt(0xFFE11D48);
  static const PdfColor _slate = PdfColor.fromInt(0xFF0F172A);
  static const PdfColor _muted = PdfColor.fromInt(0xFF475569);
  static const PdfColor _softBg = PdfColor.fromInt(0xFFECFDF5);
  static const PdfColor _border = PdfColor.fromInt(0xFFE2E8F0);

  /// Produces raw PDF document bytes for [payload].
  Future<Uint8List> generate(SettlementExportPayload payload) async {
    final regularBytes = await _loadFontBytes(_regularFontAsset);
    final boldBytes = await _loadFontBytes(_boldFontAsset);
    final regularFont = pw.Font.ttf(regularBytes);
    final boldFont = pw.Font.ttf(boldBytes);

    final isAr = payload.isArabic;
    final direction = isAr ? pw.TextDirection.rtl : pw.TextDirection.ltr;

    final document =
        pw.Document(
          title: 'Smart Split - ${payload.groupName}',
          author: 'Smart Split',
          theme: pw.ThemeData.withFont(base: regularFont, bold: boldFont),
        )..addPage(
          pw.MultiPage(
            pageFormat: PdfPageFormat.a4,
            textDirection: direction,
            margin: const pw.EdgeInsets.all(28),
            build: (context) => [
              pw.Container(
                padding: const pw.EdgeInsets.all(18),
                decoration: const pw.BoxDecoration(
                  gradient: pw.LinearGradient(colors: [_emerald, _teal]),
                  borderRadius: pw.BorderRadius.all(pw.Radius.circular(12)),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      isAr ? 'سمارت سبليت' : 'Smart Split',
                      style: const pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 12,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      payload.groupName,
                      style: const pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 22,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 6),
                    pw.Text(
                      isAr
                          ? 'كود الدعوة: ${payload.inviteCode} · '
                                'الإجمالي: '
                                '${payload.totalSpent.format(isArabic: true)}'
                          : 'Invite: ${payload.inviteCode} · '
                                'Total: '
                                '${payload.totalSpent.format(isArabic: false)}',
                      style: const pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 20),
              pw.Text(
                isAr
                    ? 'التحويلات المبسّطة (Minimum Cash Flow)'
                    : 'Simplified Transfers (Minimum Cash Flow)',
                style: const pw.TextStyle(
                  fontSize: 15,
                  fontWeight: pw.FontWeight.bold,
                  color: _slate,
                ),
              ),
              pw.SizedBox(height: 8),
              if (payload.simplifiedTransfers.isEmpty)
                pw.Container(
                  padding: const pw.EdgeInsets.all(12),
                  decoration: pw.BoxDecoration(
                    color: _softBg,
                    borderRadius: pw.BorderRadius.circular(8),
                    border: pw.Border.all(color: _border),
                  ),
                  child: pw.Text(
                    isAr
                        ? 'كل الحسابات مصفّاة تمامًا.'
                        : 'All balances are completely settled.',
                    style: const pw.TextStyle(color: _emerald, fontSize: 12),
                  ),
                )
              else
                pw.Table(
                  border: pw.TableBorder.all(color: _border),
                  children: [
                    pw.TableRow(
                      decoration: const pw.BoxDecoration(color: _softBg),
                      children: [
                        _cell(isAr ? 'المرسل' : 'From', bold: true),
                        _cell(isAr ? 'المستلم' : 'To', bold: true),
                        _cell(isAr ? 'المبلغ' : 'Amount', bold: true),
                      ],
                    ),
                    for (final t in payload.simplifiedTransfers)
                      pw.TableRow(
                        children: [
                          _cell(
                            payload.memberNames[t.fromMemberId] ??
                                t.fromMemberId,
                          ),
                          _cell(
                            payload.memberNames[t.toMemberId] ?? t.toMemberId,
                          ),
                          _cell(
                            t.amount.format(isArabic: isAr),
                            color: _rose,
                            bold: true,
                          ),
                        ],
                      ),
                  ],
                ),
              pw.SizedBox(height: 20),
              pw.Text(
                isAr ? 'صافي أرصدة الأعضاء' : 'Member Net Balances',
                style: const pw.TextStyle(
                  fontSize: 15,
                  fontWeight: pw.FontWeight.bold,
                  color: _slate,
                ),
              ),
              pw.SizedBox(height: 8),
              pw.Table(
                border: pw.TableBorder.all(color: _border),
                children: [
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(color: _softBg),
                    children: [
                      _cell(isAr ? 'العضو' : 'Member', bold: true),
                      _cell(isAr ? 'صافي الرصيد' : 'Net Balance', bold: true),
                    ],
                  ),
                  for (final b in payload.memberBalances)
                    pw.TableRow(
                      children: [
                        _cell(payload.memberNames[b.memberId] ?? b.memberId),
                        _cell(
                          '${b.netBalance.isPositive ? '+' : ''}'
                          '${b.netBalance.format(isArabic: isAr)}',
                          color: b.netBalance.isNegative ? _rose : _emerald,
                          bold: true,
                        ),
                      ],
                    ),
                ],
              ),
              if (payload.recordedSettlements.isNotEmpty) ...[
                pw.SizedBox(height: 20),
                pw.Text(
                  isAr ? 'التسويات المسجّلة' : 'Recorded Settlements',
                  style: const pw.TextStyle(
                    fontSize: 15,
                    fontWeight: pw.FontWeight.bold,
                    color: _slate,
                  ),
                ),
                pw.SizedBox(height: 8),
                for (final s in payload.recordedSettlements)
                  pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(vertical: 3),
                    child: pw.Text(
                      '${payload.memberNames[s.fromMemberId] ?? s.fromMemberId}'
                      ' → '
                      '${payload.memberNames[s.toMemberId] ?? s.toMemberId}: '
                      '${s.amount.format(isArabic: isAr)}',
                      style: const pw.TextStyle(color: _muted, fontSize: 11),
                    ),
                  ),
              ],
              pw.SizedBox(height: 24),
              pw.Text(
                isAr
                    ? 'تم التوليد بواسطة Smart Split · حسابات صحيحة بدون فرق '
                          'تقريب (0.00 diff)'
                    : 'Generated by Smart Split · Exact integer minor-unit math'
                          ' (0.00 rounding diff)',
                style: const pw.TextStyle(color: _muted, fontSize: 9),
              ),
            ],
          ),
        );

    return await document.save();
  }

  pw.Widget _cell(String text, {bool bold = false, PdfColor? color}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 11,
          color: color ?? _slate,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }

  Future<ByteData> _loadFontBytes(String assetPath) async {
    final loader = _fontLoader;
    if (loader != null) {
      return await loader(assetPath);
    }
    try {
      return await rootBundle.load(assetPath);
    } on Object {
      final bytes = await File(assetPath).readAsBytes();
      return ByteData.sublistView(bytes);
    }
  }
}
