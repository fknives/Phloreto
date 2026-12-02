import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:phloreto/app/language/language.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../new_person_bloc.dart';
import 'face_preview_card.dart';
import 'new_person_form.dart';

typedef NewPersonBodySlice = ({bool loading, FaceDetails? face, LibraryImage? image, AppFailure? loadFailure});

/// Loading/error/picker body for the new-person screen. Reads the face slice.
class NewPersonBody extends StatelessWidget {
  const NewPersonBody({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocSelector<NewPersonBloc, NewPersonState, NewPersonBodySlice>(
      selector: (state) =>
          (loading: state.loading, face: state.face, image: state.image, loadFailure: state.loadFailure),
      builder: (context, slice) {
        if (slice.loading && slice.face == null) {
          return Center(child: PetalSpinner(size: 32, semanticLabel: context.l.loading));
        }

        final failure = slice.loadFailure;
        if (failure != null || slice.face == null || slice.image == null) {
          return Center(
            child: AppErrorState(
              title: context.l.couldNotOpenFaceTitle,
              message: failure?.message(context.l) ?? context.l.faceNoLongerExists,
              onRetry: () => context.read<NewPersonBloc>().add(const NewPersonRetryRequested()),
              retryLabel: context.l.tryAgain,
            ),
          );
        }

        final layout = context.layout;
        final compact = MediaQuery.sizeOf(context).width < layout.formStackBreakpoint;
        final preview = FacePreviewCard(
          face: slice.face!,
          image: slice.image!,
          resolver: context.read<ImageResolver>(),
        );

        return SingleChildScrollView(
          padding: EdgeInsets.all(layout.pagePadding),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: layout.formMaxWidth),
              child: compact
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 24,
                      children: [preview, const NewPersonForm()],
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 24,
                      children: [
                        preview,
                        const Expanded(child: NewPersonForm()),
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }
}
