import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:phloreto/app/language/language.dart';
import 'package:phloreto/app/navigation_routes.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../shared/image_order_menu.dart';
import 'person_bloc.dart';
import 'widgets/person_empty_gallery.dart';
import 'widgets/person_interactions.dart';
import 'widgets/person_title_bar.dart';

class PersonPage extends StatelessWidget {
  const PersonPage({super.key, required this.personId});

  final int personId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<PersonBloc>(
      create: (context) => PersonBloc(personId: personId, repository: context.read())..add(const PersonStarted()),
      child: _PersonView(personId: personId),
    );
  }
}

class _PersonView extends StatefulWidget {
  const _PersonView({required this.personId});

  final int personId;

  @override
  State<_PersonView> createState() => _PersonViewState();
}

class _PersonViewState extends State<_PersonView> {
  final FocusNode _pageFocus = FocusNode();

  @override
  void dispose() {
    _pageFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PersonInteractions(
      focusNode: _pageFocus,
      onClose: () => _back(context),
      child: BlocListener<PersonBloc, PersonState>(
        listenWhen: (previous, current) =>
            (current.renameFailure != null && current.renameFailure != previous.renameFailure) ||
            (current.pinFailure != null && current.pinFailure != previous.pinFailure),
        listener: (context, state) {
          final renameFailure = state.renameFailure;
          if (renameFailure != null) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(renameFailure.message(context.l))));
            context.read<PersonBloc>().add(const PersonRenameFailureShown());
          }
          final pinFailure = state.pinFailure;
          if (pinFailure != null) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pinFailure.message(context.l))));
            context.read<PersonBloc>().add(const PersonPinFailureShown());
          }
        },
        child: Scaffold(
          backgroundColor: context.colors.background,
          body: Column(
            children: [
              PersonTitleBar(
                key: ValueKey('person-title-${widget.personId}'),
                onBack: () => _back(context),
                onMerge: () => NavigationRoutes.fromPersonToMerge(context, widget.personId),
                onEditingEnded: _pageFocus.requestFocus,
              ),
              Expanded(
                child: Listener(
                  behavior: HitTestBehavior.translucent,
                  onPointerDown: (_) {
                    FocusManager.instance.primaryFocus?.unfocus();
                    _pageFocus.requestFocus();
                  },
                  child: BlocBuilder<PersonBloc, PersonState>(builder: _body),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, PersonState state) {
    if (state.loading && state.person == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 10,
            children: [
              PetalSpinner(size: 32, semanticLabel: context.l.loading),
              Flexible(
                child: Text(
                  context.l.loadingImages,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.typography.bodySm.copyWith(color: context.colors.textMuted),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final person = state.person;
    if (person == null) {
      return Center(
        child: AppErrorState(
          title: context.l.couldNotOpenPersonTitle,
          message: state.failure?.message(context.l) ?? context.l.personNoLongerExists,
          onRetry: () => context.read<PersonBloc>().add(const PersonRetryRequested()),
          retryLabel: context.l.tryAgain,
        ),
      );
    }

    if (state.imagesFailure != null && state.images.isEmpty) {
      return Center(
        child: AppErrorState(
          title: context.l.couldNotReadPersonImagesTitle,
          message: state.imagesFailure!.message(context.l),
          onRetry: () => context.read<PersonBloc>().add(const PersonRetryRequested()),
          retryLabel: context.l.tryAgain,
        ),
      );
    }

    if (state.imagesLoading && state.images.isEmpty) {
      return Center(child: PetalSpinner(size: 32, semanticLabel: context.l.loading));
    }

    final resolver = context.read<ImageResolver>();
    return AppImageGallery<LibraryImage>(
      images: state.images,
      imageOf: (image) => resolver.resolve(image.relativePath),
      aspectRatioOf: (image) => image.hasDimensions ? image.aspectRatio : 1,
      semanticLabelOf: (image) => image.name,
      actionSemanticLabelOf: (image) => context.l.openImage(image.name),
      brokenLabel: context.l.couldNotPreview,
      header: state.images.isEmpty
          ? null
          : Align(
              alignment: Alignment.centerRight,
              child: ImageOrderMenu(
                order: state.order,
                onChanged: (order) => context.read<PersonBloc>().add(PersonSortChanged(order)),
              ),
            ),
      keyOf: (image) => ValueKey(image.relativePath),
      onTap: (image) => _navigateTo(context, order: state.order, imageRelativePath: image.relativePath),
      empty: const PersonEmptyGallery(),
      storageKey: PageStorageKey('person-gallery-${person.id}'),
      contentTopPadding: AppPersonMetrics.galleryTopGap,
    );
  }

  void _back(BuildContext context) => NavigationRoutes.backFromPerson(context);

  void _navigateTo(BuildContext context, {required ImageOrder order, required String imageRelativePath}) {
    NavigationRoutes.fromPersonToPhotoOfPerson(context, widget.personId, imageRelativePath, order: order);
  }
}
