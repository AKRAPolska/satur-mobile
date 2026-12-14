import 'package:satur_app/features/catalog/domain/product_summary.dart';

/// How many cards one home rail shows.
const homeRailSize = 6;

final class HomeFeed {
  const HomeFeed({required this.newest, required this.recommended});

  final List<ProductSummary> newest;
  final List<ProductSummary> recommended;
}

/// Newest products by [ProductSummary.createdAt], then the rest for
/// „Polecane”, discounted ones first. One product is not in both rails.
HomeFeed splitHomeFeed(List<ProductSummary> products) {
  final sorted = [...products]..sort((a, b) {
      final ac = a.createdAt;
      final bc = b.createdAt;
      if (ac == null && bc == null) return 0;
      if (ac == null) return 1;
      if (bc == null) return -1;
      return bc.compareTo(ac);
    });

  if (sorted.length <= 1) {
    return HomeFeed(newest: sorted, recommended: const []);
  }

  final cut = sorted.length < homeRailSize * 2
      ? (sorted.length / 2).ceil()
      : homeRailSize;
  final newest = sorted.take(cut).toList();
  final rest = sorted.skip(cut).toList();
  final recommended = [
    ...rest.where((product) => product.hasDiscount),
    ...rest.where((product) => !product.hasDiscount),
  ].take(homeRailSize).toList();

  return HomeFeed(newest: newest, recommended: recommended);
}
