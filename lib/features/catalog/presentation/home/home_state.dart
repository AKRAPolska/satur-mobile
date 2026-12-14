import 'package:equatable/equatable.dart';

import 'package:satur_app/features/catalog/domain/catalog_failure.dart';
import 'package:satur_app/features/catalog/domain/product_summary.dart';

sealed class HomeState extends Equatable {
  const HomeState();

  @override
  List<Object?> get props => [];
}

final class HomeInitial extends HomeState {
  const HomeInitial();
}

final class HomeLoading extends HomeState {
  const HomeLoading();
}

final class HomeLoaded extends HomeState {
  const HomeLoaded({required this.newest, required this.recommended});

  final List<ProductSummary> newest;
  final List<ProductSummary> recommended;

  @override
  List<Object?> get props => [newest, recommended];
}

final class HomeFailureState extends HomeState {
  const HomeFailureState(this.failure);

  final CatalogFailure failure;

  @override
  List<Object?> get props => [failure];
}
