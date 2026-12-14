import 'package:flutter_test/flutter_test.dart';
import 'package:satur_app/core/result/result.dart';
import 'package:satur_app/features/catalog/domain/catalog_failure.dart';
import 'package:satur_app/features/catalog/domain/catalog_repository.dart';
import 'package:satur_app/features/catalog/domain/product_detail.dart';
import 'package:satur_app/features/catalog/domain/product_list_page.dart';
import 'package:satur_app/features/catalog/domain/product_summary.dart';
import 'package:satur_app/features/catalog/presentation/home/home_cubit.dart';
import 'package:satur_app/features/catalog/presentation/home/home_state.dart';

class _FakeCatalog implements CatalogRepository {
  _FakeCatalog(this.onFetch);

  final Result<ProductListPage, CatalogFailure> Function(String? filter) onFetch;
  final calls = <(String? filter, int itemsPerPage)>[];

  @override
  Future<Result<ProductListPage, CatalogFailure>> fetchProducts({
    required int page,
    int itemsPerPage = 20,
    String? filter,
  }) async {
    calls.add((filter, itemsPerPage));
    return onFetch(filter);
  }

  @override
  Future<Result<ProductDetail, CatalogFailure>> fetchProduct(String code) {
    throw UnimplementedError();
  }
}

void main() {
  test('load asks for newest and discounted rails without overlap', () async {
    final repo = _FakeCatalog((filter) {
      final items = switch (filter) {
        'newest' => [
          ProductSummary(
            code: 'new',
            name: 'Nowy',
            priceGross: 1000,
            createdAt: DateTime.utc(2026, 6, 1),
          ),
        ],
        'discounted' => [
          ProductSummary(
            code: 'new',
            name: 'Nowy',
            priceGross: 1000,
            originalPriceGross: 1200,
          ),
          ProductSummary(
            code: 'old',
            name: 'Starszy',
            priceGross: 100,
            originalPriceGross: 200,
          ),
        ],
        _ => <ProductSummary>[],
      };
      return Success(ProductListPage(items: items, page: 1, hasMore: false));
    });
    final cubit = HomeCubit(repo);

    await cubit.load();

    expect(repo.calls, [
      ('newest', homeRailSize),
      ('discounted', homeRailSize * 2),
    ]);
    final state = cubit.state as HomeLoaded;
    expect(state.newest.single.code, 'new');
    expect(state.recommended.single.code, 'old');
    await cubit.close();
  });

  test('load emits failure when the catalog request fails', () async {
    final cubit = HomeCubit(
      _FakeCatalog((_) => const Failure(CatalogNetworkFailure('down'))),
    );

    await cubit.load();

    expect(cubit.state, isA<HomeFailureState>());
    await cubit.close();
  });
}
