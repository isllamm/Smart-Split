/// Allocates an integer amount across weighted buckets without losing any
/// minor units using Hamilton's Largest Remainder Method.
abstract final class LargestRemainderAllocator {
  /// Distributes [totalMinorUnits] proportionally across [weights].
  ///
  /// Guarantees:
  /// - Returned list length equals `weights.length`.
  /// - Every element is non-negative when [totalMinorUnits] >= 0.
  /// - `sum(result) == totalMinorUnits` with zero rounding loss.
  ///
  /// Throws an [ArgumentError] if [weights] is empty, [totalMinorUnits] is
  /// negative, any weight is negative, or the sum of weights is zero.
  static List<int> allocate({
    required int totalMinorUnits,
    required List<int> weights,
  }) {
    if (weights.isEmpty) {
      throw ArgumentError.value(weights, 'weights', 'Weights cannot be empty');
    }
    if (totalMinorUnits < 0) {
      throw ArgumentError.value(
        totalMinorUnits,
        'totalMinorUnits',
        'Total minor units cannot be negative',
      );
    }

    var sumWeights = 0;
    for (final weight in weights) {
      if (weight < 0) {
        throw ArgumentError.value(
          weights,
          'weights',
          'Weights cannot contain negative values',
        );
      }
      sumWeights += weight;
    }

    if (sumWeights <= 0) {
      throw ArgumentError.value(
        weights,
        'weights',
        'Sum of weights must be strictly positive',
      );
    }

    if (totalMinorUnits == 0) {
      return List<int>.filled(weights.length, 0);
    }

    final floors = List<int>.filled(weights.length, 0);
    final remainders = <_IndexedRemainder>[];
    var allocatedSum = 0;

    for (var i = 0; i < weights.length; i++) {
      final numerator = totalMinorUnits * weights[i];
      final floorShare = numerator ~/ sumWeights;
      floors[i] = floorShare;
      allocatedSum += floorShare;
      remainders.add(_IndexedRemainder(i, numerator % sumWeights));
    }

    final leftover = totalMinorUnits - allocatedSum;
    remainders.sort((a, b) {
      final cmp = b.remainder.compareTo(a.remainder);
      return cmp != 0 ? cmp : a.index.compareTo(b.index);
    });

    for (var i = 0; i < leftover; i++) {
      floors[remainders[i].index] += 1;
    }

    return floors;
  }
}

final class _IndexedRemainder {
  const new(this.index, this.remainder);

  final int index;
  final int remainder;
}
