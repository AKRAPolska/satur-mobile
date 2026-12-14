import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:satur_app/core/result/result.dart';
import 'package:satur_app/features/catalog/domain/catalog_repository.dart';
import 'package:satur_app/features/catalog/domain/product_list_page.dart';
import 'package:satur_app/features/catalog/presentation/home/home_state.dart';

/// How many cards one home rail shows.
const homeRailSize = 6;

final class HomeCubit extends Cubit<HomeState> {
  HomeCubit(this._repository) : super(const HomeInitial());

  final CatalogRepository _repository;

  Future<void> load() async {
    emit(const HomeLoading());
    final results = await Future.wait([
      _repository.fetchProducts(
        page: 1,
        itemsPerPage: homeRailSize,
        filter: 'newest',
      ),
      _repository.fetchProducts(
        page: 1,
        itemsPerPage: homeRailSize * 2,
        filter: 'discounted',
      ),
    ]);

    final pages = <ProductListPage>[];
    for (final result in results) {
      switch (result) {
        case Failure(:final error):
          emit(HomeFailureState(error));
          return;
        case Success(:final value):
          pages.add(value);
      }
    }

    final newest = pages[0].items.take(homeRailSize).toList();
    final newestCodes = newest.map((product) => product.code).toSet();
    emit(
      HomeLoaded(
        newest: newest,
        recommended: [
          for (final product in pages[1].items)
            if (!newestCodes.contains(product.code)) product,
        ].take(homeRailSize).toList(),
      ),
    );
  }
}
