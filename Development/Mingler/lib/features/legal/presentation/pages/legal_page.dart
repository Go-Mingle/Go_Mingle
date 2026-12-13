import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gomingle_customer_mobile/core/di/injection.dart';
import 'package:gomingle_customer_mobile/core/theme/theme.dart';
import 'package:gomingle_customer_mobile/core/widgets/widgets.dart';
import 'package:gomingle_customer_mobile/features/legal/domain/entities/legal_document.dart';
import 'package:gomingle_customer_mobile/features/legal/presentation/bloc/legal_cubit.dart';
import 'package:gomingle_customer_mobile/features/legal/presentation/widgets/legal_text_widget.dart';

/// The Privacy Policy or the Terms of Service, read inside the app (GM-368).
class LegalPage extends StatelessWidget {
  const LegalPage({required this.kind, this.cubit, super.key});

  final LegalKind kind;

  /// For tests; a new one from the app's use case otherwise.
  final LegalCubit? cubit;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<LegalCubit>(
      create: (_) => (cubit ?? LegalCubit(kind: kind, getDocument: getIt()))..load(),
      child: const _LegalView(),
    );
  }
}

class _LegalView extends StatelessWidget {
  const _LegalView();

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<LegalCubit, LegalState>(
          builder: (context, state) => switch (state) {
            LegalInitial() || LegalLoading() => const GmLoadingView(),
            LegalFailure(:final message) => GmErrorView(message: message, onRetry: () => context.read<LegalCubit>().load()),
            LegalSuccess(document: final doc) => ListView(
                padding: const EdgeInsets.fromLTRB(GmSpace.xl, GmSpace.m, GmSpace.xl, GmSpace.xxxl),
                children: [
                  const Align(alignment: Alignment.centerLeft, child: GmBackButton()),
                  const SizedBox(height: GmSpace.l),
                  Text(doc.title, style: GmText.h3.copyWith(color: c.contentPrimary)),
                  const SizedBox(height: GmSpace.s),
                  Text('legal.updated'.tr(args: [doc.updated]), style: GmText.micro.copyWith(color: c.contentTertiary)),
                  const SizedBox(height: GmSpace.l),
                  Text(doc.summary, style: GmText.bodyS.copyWith(color: c.contentSecondary, height: 1.5)),
                  for (final (i, s) in doc.sections.indexed) ...[
                    const SizedBox(height: GmSpace.xl),
                    Text('${i + 1}. ${s.title}', style: GmText.h5.copyWith(color: c.contentPrimary)),
                    const SizedBox(height: GmSpace.m),
                    for (final b in s.blocks) Padding(padding: const EdgeInsets.only(bottom: GmSpace.ml), child: _Block(block: b)),
                  ],
                ],
              ),
          },
        ),
      ),
    );
  }
}

class _Block extends StatelessWidget {
  const _Block({required this.block});

  final LegalBlock block;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    final body = GmText.bodyS.copyWith(color: c.contentSecondary, height: 1.55);
    return switch (block) {
      LegalParagraph(:final text) => LegalText(text, style: body),
      LegalList(:final items) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final item in items)
              Padding(
                padding: const EdgeInsets.only(bottom: GmSpace.s),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 8, right: GmSpace.ml),
                      child: DecoratedBox(
                        decoration: BoxDecoration(color: c.brand, shape: BoxShape.circle),
                        child: const SizedBox.square(dimension: 5),
                      ),
                    ),
                    Expanded(child: LegalText(item, style: body)),
                  ],
                ),
              ),
          ],
        ),
      LegalCallout(:final title, :final text) => Container(
          padding: const EdgeInsets.all(GmSpace.l),
          decoration: BoxDecoration(
            color: c.brandSoft,
            borderRadius: BorderRadius.circular(GmRadius.m),
            border: Border.all(color: c.brand.withValues(alpha: 0.4)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: GmText.h6.copyWith(color: c.contentPrimary)),
              const SizedBox(height: GmSpace.xs),
              LegalText(text, style: body),
            ],
          ),
        ),
    };
  }
}
