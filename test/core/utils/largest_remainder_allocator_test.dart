import 'package:flutter_test/flutter_test.dart';
import 'package:smart_split/core/utils/largest_remainder_allocator.dart';

void main() {
  group('LargestRemainderAllocator', () {
    test(
      'splits 100.00 (10000 minor units) equally across 3 as 3334, 3333, 3333',
      () {
        final result = LargestRemainderAllocator.allocate(
          totalMinorUnits: 10000,
          weights: [1, 1, 1],
        );

        expect(result, [3334, 3333, 3333]);
        expect(result.reduce((a, b) => a + b), 10000);
      },
    );

    test('allocates proportionally by weights and preserves exact total', () {
      final result = LargestRemainderAllocator.allocate(
        totalMinorUnits: 100,
        weights: [1, 2, 3],
      );
      // Exact: 16.666, 33.333, 50.000 -> remainder 1 goes to index 0.
      expect(result, [17, 33, 50]);
      expect(result.reduce((a, b) => a + b), 100);
    });

    test('handles zero total and single weight', () {
      expect(
        LargestRemainderAllocator.allocate(
          totalMinorUnits: 0,
          weights: [10, 20, 30],
        ),
        [0, 0, 0],
      );
      expect(
        LargestRemainderAllocator.allocate(totalMinorUnits: 777, weights: [5]),
        [777],
      );
    });

    test(
      'preserves conservation invariant across totals 1..50 and 7 buckets',
      () {
        final weights = [13, 27, 5, 41, 0, 19, 8];
        for (var total = 1; total <= 50; total++) {
          final result = LargestRemainderAllocator.allocate(
            totalMinorUnits: total,
            weights: weights,
          );
          expect(result.length, weights.length);
          expect(result.every((v) => v >= 0), isTrue);
          expect(result.reduce((a, b) => a + b), total);
          expect(result[4], 0); // zero weight gets zero allocation
        }
      },
    );

    test('throws ArgumentError on invalid inputs', () {
      expect(
        () => LargestRemainderAllocator.allocate(
          totalMinorUnits: 100,
          weights: [],
        ),
        throwsArgumentError,
      );
      expect(
        () => LargestRemainderAllocator.allocate(
          totalMinorUnits: -1,
          weights: [1, 1],
        ),
        throwsArgumentError,
      );
      expect(
        () => LargestRemainderAllocator.allocate(
          totalMinorUnits: 100,
          weights: [10, -1],
        ),
        throwsArgumentError,
      );
      expect(
        () => LargestRemainderAllocator.allocate(
          totalMinorUnits: 100,
          weights: [0, 0],
        ),
        throwsArgumentError,
      );
    });
  });
}
