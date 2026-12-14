import 'package:flutter_test/flutter_test.dart';
import 'package:satur_app/core/result/result.dart';
import 'package:satur_app/features/catalog/domain/catalog_failure.dart';
import 'package:satur_app/features/catalog/domain/catalog_repository.dart';
import 'package:satur_app/features/catalog/domain/product_detail.dart';
import 'package:satur_app/features/catalog/domain/product_list_page.dart';
import 'package:satur_app/features/catalog/domain/product_summary.dart';
import 'package:satur_app/features/catalog/presentation/home/home_cubit.dart';
import 'package:satur_app/features/catalog/presentation/home/home_feed.dart';
import 'package:satur_app/features/catalog/presentation/home/home_state.dart';

class _FakeCatalog implements CatalogRepository {
  _FakeCatalog(this.result);

  final Result<ProductListPage, CatalogFailure> result;
  int? itemsPerPage;

  @override
  Future<Result<ProductListPage, CatalogFailure>> fetchProducts({
    required int page,
    int itemsPerPage = 20,
  }) async {
    this.itemsPerPage = itemsPerPage;
    return result;
  }

  @override
  Future<Result<ProductDetail, CatalogFailure>> fetchProduct(String code) {
    throw UnimplementedError();
  }
}

void main() {
  test('load splits the first page into newest and recommended', () async {
    final repo = _FakeCatalog(
      Success(
        ProductListPage(
          items: [
            ProductSummary(
              code: 'new',
              name: 'Nowy',
              createdAt: DateTime.utc(2026, 6, 1),
            ),
            ProductSummary(
              code: 'old',
              name: 'Starszy',
              priceGross: 100,
              originalPriceGross: 200,
              createdAt: DateTime.utc(2026, 1, 1),
            ),
          ],
          page: 1,
          hasMore: false,
        ),
      ),
    );
    final cubit = HomeCubit(repo);

    await cubit.load();

    expect(repo.itemsPerPage, homeRailSize * 2);
    final state = cubit.state as HomeLoaded;
    expect(state.newest.single.code, 'new');
    expect(state.recommended.single.code, 'old');
    await cubit.close();
  });

  test('load emits failure when the catalog request fails', () async {
    final cubit = HomeCubit(
      _FakeCatalog(const Failure(CatalogNetworkFailure('down'))),
    );

    await cubit.load();

    expect(cubit.state, isA<HomeFailureState>());
    await cubit.close();
  });
}
