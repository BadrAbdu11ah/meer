import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meer_flutter/presentation/home/bloc/home_bloc.dart';
import 'package:meer_flutter/presentation/main/bloc/main_bloc.dart';

/// Switches [MainScreen] to [page] and, when moving to the home tab,
/// requests a home products refresh — the same behavior as tapping the
/// bottom navigation bar.
///
/// [homeBloc] is the lazily created home page bloc owned by `MainScreen`.
/// It may be null when the home page has never been visited; in that case
/// the page is created on demand and `HomeStarted` loads the products, so
/// no refresh is needed.
void selectMainTab(
  BuildContext context, {
  required int page,
  HomeBloc? homeBloc,
}) {
  final mainBloc = context.read<MainBloc>();

  if (page == 0 && mainBloc.state.currentPage != 0) {
    homeBloc?.add(const HomeProductsRequested());
  }

  mainBloc.add(MainEvent.pageChanged(page));
}
