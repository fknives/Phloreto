import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:phloreto/app/language/language.dart';
import 'package:phloreto/app/navigation_routes.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import 'people_bloc.dart';
import 'widgets/people_empty.dart';
import 'widgets/people_header.dart';

class PeoplePage extends StatelessWidget {
  const PeoplePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<PeopleBloc>(
      create: (context) => PeopleBloc(context.read())..add(const PeopleStarted()),
      child: const _PeopleView(),
    );
  }
}

class _PeopleView extends StatelessWidget {
  const _PeopleView();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PeopleBloc, PeopleState>(
      builder: (context, state) {
        if (state.loading && state.people.isEmpty) {
          return Center(child: PetalSpinner(size: 32, semanticLabel: context.l.loading));
        }

        final failure = state.failure;
        if (failure != null) {
          return Center(
            child: AppErrorState(
              title: context.l.couldNotReadPeopleTitle,
              message: failure.message(context.l),
              onRetry: () => context.read<PeopleBloc>().add(const PeopleRefreshRequested()),
              retryLabel: context.l.tryAgain,
            ),
          );
        }

        return _PeopleGrid(people: state.people);
      },
    );
  }
}

class _PeopleGrid extends StatelessWidget {
  const _PeopleGrid({required this.people});

  final List<PersonSummary> people;

  @override
  Widget build(BuildContext context) {
    if (people.isEmpty) {
      return const PeopleEmpty();
    }

    final layout = context.layout;
    final resolver = context.read<ImageResolver>();
    final nameStyle = context.typography.bodySm;
    final nameHeight = MediaQuery.textScalerOf(context).scale(nameStyle.fontSize ?? 12.5) * (nameStyle.height ?? 1.44);
    final cardHeight =
        AppPersonCardMetrics.paddingY * 2 +
        AppPersonCardMetrics.avatarSize +
        AppPersonCardMetrics.avatarGap +
        nameHeight +
        4;

    return CustomScrollView(
      key: const PageStorageKey('people-grid'),
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(layout.pagePadding, layout.pagePadding, layout.pagePadding, 16),
          sliver: SliverToBoxAdapter(child: PeopleHeader(count: people.length)),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(layout.pagePadding, 0, layout.pagePadding, layout.pagePadding),
          sliver: SliverGrid(
            gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: layout.isCompact
                  ? AppPersonCardMetrics.compactMaxGridExtent
                  : AppPersonCardMetrics.maxGridExtent,
              mainAxisExtent: cardHeight.ceilToDouble(),
              mainAxisSpacing: layout.gridGap,
              crossAxisSpacing: layout.gridGap,
            ),
            delegate: SliverChildBuilderDelegate((context, index) {
              final person = people[index];
              final avatar = person.avatar;
              return AppPersonCard(
                name: person.name,
                unnamedLabel: context.l.unnamed,
                isPinned: person.isPinned,
                image: avatar == null ? null : resolver.resolve(avatar.relativePath),
                crop: avatar == null ? null : Rect.fromLTRB(avatar.box.x1, avatar.box.y1, avatar.box.x2, avatar.box.y2),
                imageSize: avatar == null ? null : Size(avatar.imageWidth.toDouble(), avatar.imageHeight.toDouble()),
                onTap: () => NavigationRoutes.fromPeopleToPerson(context, person.id),
              );
            }, childCount: people.length),
          ),
        ),
      ],
    );
  }
}
