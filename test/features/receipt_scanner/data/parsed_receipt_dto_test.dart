import 'package:flutter_test/flutter_test.dart';
import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/features/receipt_scanner/data/dtos/parsed_receipt_dto.dart';
import 'package:uuid/uuid.dart';

void main() {
  group('ParsedReceiptDto', () {
    const uuid = Uuid();

    test('parses valid bilingual Arabic & English JSON and maps to domain', () {
      final json = <String, dynamic>{
        'merchantName': 'زوبا الزمالك',
        'receiptDate': '2026-12-18',
        'currencyCode': 'EGP',
        'items': [
          {
            'name': 'طبق طعمية',
            'quantity': 2,
            'unitPriceMinorUnits': 9000,
            'totalPriceMinorUnits': 18000,
          },
          {
            'name': 'Fresh Mint Lemonade',
            'quantity': 1,
            'unitPriceMinorUnits': 5500,
            'totalPriceMinorUnits': 5500,
          },
        ],
        'subtotalMinorUnits': 23500,
        'taxMinorUnits': 3290,
        'serviceChargeMinorUnits': 2820,
        'discountMinorUnits': 0,
        'grandTotalMinorUnits': 29610,
        'confidenceScore': 0.96,
        'warnings': ['Receipt fold near footer'],
      };

      final receipt = ParsedReceiptDto.fromJson(json).toDomain(uuid: uuid);
      expect(receipt.merchantName, 'زوبا الزمالك');
      expect(receipt.currency, CurrencyCode.egp);
      expect(receipt.items.length, 2);
      expect(receipt.itemsSubtotalMinorUnits, 23500);
      expect(receipt.hasSubtotalMismatch, isFalse);
      expect(receipt.warnings, ['Receipt fold near footer']);
    });

    test(
      'detects subtotal mismatch when extracted lines differ from reported',
      () {
        final json = <String, dynamic>{
          'merchantName': 'Test Cafe',
          'receiptDate': null,
          'currencyCode': 'USD',
          'items': [
            {
              'name': 'Latte',
              'quantity': 1,
              'unitPriceMinorUnits': 500,
              'totalPriceMinorUnits': 500,
            },
          ],
          'subtotalMinorUnits': 750,
          'taxMinorUnits': 50,
          'serviceChargeMinorUnits': 0,
          'discountMinorUnits': 0,
          'grandTotalMinorUnits': 800,
          'confidenceScore': 0.72,
          'warnings': <String>[],
        };

        final receipt = ParsedReceiptDto.fromJson(json).toDomain(uuid: uuid);
        expect(receipt.hasSubtotalMismatch, isTrue);
        expect(receipt.itemsSubtotalMinorUnits, 500);
      },
    );

    test(
      'throws FormatException on empty items, negative values, or bad conf',
      () {
        expect(
          () => ParsedReceiptDto.fromJson(<String, dynamic>{
            'merchantName': 'Bad',
            'currencyCode': 'EGP',
            'items': <Map<String, dynamic>>[],
            'subtotalMinorUnits': 0,
            'taxMinorUnits': 0,
            'serviceChargeMinorUnits': 0,
            'discountMinorUnits': 0,
            'grandTotalMinorUnits': 0,
            'confidenceScore': 0.9,
            'warnings': <String>[],
          }),
          throwsFormatException,
        );

        expect(
          () => ParsedReceiptDto.fromJson(<String, dynamic>{
            'merchantName': 'Bad',
            'currencyCode': 'EGP',
            'items': [
              {
                'name': 'Soup',
                'quantity': 1,
                'unitPriceMinorUnits': -100,
                'totalPriceMinorUnits': 100,
              },
            ],
            'subtotalMinorUnits': 100,
            'taxMinorUnits': 0,
            'serviceChargeMinorUnits': 0,
            'discountMinorUnits': 0,
            'grandTotalMinorUnits': 100,
            'confidenceScore': 0.9,
            'warnings': <String>[],
          }),
          throwsFormatException,
        );

        expect(
          () => ParsedReceiptDto.fromJson(<String, dynamic>{
            'merchantName': 'Bad',
            'currencyCode': 'EGP',
            'items': [
              {
                'name': 'Soup',
                'quantity': 1,
                'unitPriceMinorUnits': 100,
                'totalPriceMinorUnits': 100,
              },
            ],
            'subtotalMinorUnits': 100,
            'taxMinorUnits': 0,
            'serviceChargeMinorUnits': 0,
            'discountMinorUnits': 0,
            'grandTotalMinorUnits': 100,
            'confidenceScore': 1.5,
            'warnings': <String>[],
          }),
          throwsFormatException,
        );
      },
    );
  });
}
