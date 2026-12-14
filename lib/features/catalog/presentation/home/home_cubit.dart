import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:satur_app/features/catalog/domain/catalog_repository.dart';
import 'package:satur_app/features/catalog/presentation/home/home_feed.dart';
import 'package:satur_app/features/catalog/presentation/home/home_state.dart';

final class HomeCubit extends Cubit<HomeState> {
  HomeCubit(this._repository) : super(const HomeInitial());

  final CatalogRepository _repository;

  static const _pageSize = homeRailSize * 2;

  Future<void> load() async {
    emit(const HomeLoading());
    final result = await _repository.fetchProducts(
      page: 1,
      itemsPerPage: _pageSize,
    );
    result.when(
      success: (page) {
        final feed = splitHomeFeed(page.items);
        emit(
          HomeLoaded(newest: feed.newest, recommended: feed.recommended),
        );
      },
      failure: (error) => emit(HomeFailureState(error)),
    );
  }
}
