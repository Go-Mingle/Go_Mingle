import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:gomingle_customer_mobile/app/router/routes.dart';
import 'package:gomingle_customer_mobile/core/theme/theme.dart';
import 'package:gomingle_customer_mobile/core/utils/validators.dart';
import 'package:gomingle_customer_mobile/core/widgets/widgets.dart';
import 'package:gomingle_customer_mobile/features/auth/presentation/bloc/onboarding_cubit.dart';
import 'package:gomingle_customer_mobile/features/auth/presentation/bloc/session_cubit.dart';
import 'package:gomingle_customer_mobile/features/auth/presentation/widgets/flow_scaffold.dart';
import 'package:gomingle_customer_mobile/features/catalog/domain/entities/catalog.dart';
import 'package:gomingle_customer_mobile/features/catalog/presentation/bloc/catalog_cubit.dart';

const _steps = 6;

/// Step 1: "What should we call you?"
class OnboardingNamePage extends StatefulWidget {
  const OnboardingNamePage({super.key});

  @override
  State<OnboardingNamePage> createState() => _OnboardingNamePageState();
}

class _OnboardingNamePageState extends State<OnboardingNamePage> {
  late final TextEditingController _controller = TextEditingController(text: context.read<OnboardingCubit>().state.fullName);
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (!GmValidators.isName(_controller.text)) {
      setState(() => _error = 'onboarding.nameInvalid'.tr());
      return;
    }
    context.read<OnboardingCubit>().setName(_controller.text);
    context.push(AppRoutes.onboardingDob);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    return FlowScaffold(
      progress: (1, _steps),
      showBack: false,
      trailing: TextButton(onPressed: () => context.read<SessionCubit>().leave(), child: Text('common.cancel'.tr())),
      title: 'onboarding.nameTitle'.tr(),
      subtitle: 'onboarding.nameSubtitle'.tr(),
      body: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        autofillHints: const [AutofillHints.name],
        onSubmitted: (_) => _submit(),
        style: GmText.bodyL.copyWith(color: c.contentPrimary),
        decoration: InputDecoration(hintText: 'onboarding.nameHint'.tr(), errorText: _error),
      ),
      footer: GmPrimaryButton(label: 'common.saveContinue'.tr(), onPressed: _submit),
    );
  }
}

/// Step 2: "What is your date of birth?" (Day, Month, Year).
class OnboardingDobPage extends StatefulWidget {
  const OnboardingDobPage({super.key, this.today});

  /// For tests; the device date otherwise.
  final DateTime? today;

  @override
  State<OnboardingDobPage> createState() => _OnboardingDobPageState();
}

class _OnboardingDobPageState extends State<OnboardingDobPage> {
  int? _day;
  int? _month;
  int? _year;
  String? _error;

  @override
  void initState() {
    super.initState();
    final dob = context.read<OnboardingCubit>().state.dateOfBirth;
    if (dob != null) {
      _day = dob.day;
      _month = dob.month;
      _year = dob.year;
    }
  }

  void _submit() {
    final today = widget.today ?? DateTime.now();
    if (_day == null || _month == null || _year == null) {
      setState(() => _error = 'onboarding.dobMissing'.tr());
      return;
    }
    final dob = DateTime(_year!, _month!, _day!);
    if (dob.month != _month || dob.day != _day) {
      setState(() => _error = 'onboarding.dobInvalid'.tr());
      return;
    }
    if (!GmValidators.isAdult(dob, today)) {
      setState(() => _error = 'onboarding.dobTooYoung'.tr());
      return;
    }
    setState(() => _error = null);
    context.read<OnboardingCubit>().setDateOfBirth(dob);
    context.push(AppRoutes.onboardingGender);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    final thisYear = (widget.today ?? DateTime.now()).year;
    return FlowScaffold(
      progress: (2, _steps),
      title: 'onboarding.dobTitle'.tr(),
      subtitle: 'onboarding.dobSubtitle'.tr(),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _PillDropdown<int>(
                  hint: 'onboarding.day'.tr(),
                  value: _day,
                  items: [for (var d = 1; d <= 31; d++) (d, '$d')],
                  onChanged: (v) => setState(() => _day = v),
                ),
              ),
              const SizedBox(width: GmSpace.m),
              Expanded(
                child: _PillDropdown<int>(
                  hint: 'onboarding.month'.tr(),
                  value: _month,
                  items: [for (var m = 1; m <= 12; m++) (m, 'months.$m'.tr())],
                  onChanged: (v) => setState(() => _month = v),
                ),
              ),
              const SizedBox(width: GmSpace.m),
              Expanded(
                child: _PillDropdown<int>(
                  hint: 'onboarding.year'.tr(),
                  value: _year,
                  items: [for (var y = thisYear - 18; y >= thisYear - 100; y--) (y, '$y')],
                  onChanged: (v) => setState(() => _year = v),
                ),
              ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: GmSpace.m),
            Text(_error!, style: GmText.micro.copyWith(color: c.danger)),
          ],
        ],
      ),
      footer: GmPrimaryButton(label: 'common.saveContinue'.tr(), onPressed: _submit),
    );
  }
}

class _PillDropdown<T> extends StatelessWidget {
  const _PillDropdown({required this.hint, required this.value, required this.items, required this.onChanged});

  final String hint;
  final T? value;
  final List<(T, String)> items;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    return DropdownButtonFormField<T>(
      initialValue: value,
      isExpanded: true,
      hint: Text(hint, style: GmText.bodyS.copyWith(color: c.contentTertiary)),
      icon: Icon(Icons.keyboard_arrow_down_rounded, color: c.contentPrimary),
      dropdownColor: c.bgSecondary,
      menuMaxHeight: 320,
      borderRadius: BorderRadius.circular(GmRadius.m),
      style: GmText.bodyS.copyWith(color: c.contentPrimary),
      decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: GmSpace.l, vertical: GmSpace.ml)),
      items: [for (final (v, label) in items) DropdownMenuItem<T>(value: v, child: Text(label))],
      onChanged: onChanged,
    );
  }
}

/// Step 3: "What is your gender?"
class OnboardingGenderPage extends StatelessWidget {
  const OnboardingGenderPage({super.key});

  static const options = ['MALE', 'FEMALE', 'PREFER_NOT_TO_SAY'];

  @override
  Widget build(BuildContext context) {
    final selected = context.select((OnboardingCubit c) => c.state.gender);
    return FlowScaffold(
      progress: (3, _steps),
      title: 'onboarding.genderTitle'.tr(),
      subtitle: 'onboarding.genderSubtitle'.tr(),
      body: Column(
        children: [
          for (final g in options) ...[
            GmOptionTile(
              label: 'gender.$g'.tr(),
              isSelected: selected == g,
              onTap: () => context.read<OnboardingCubit>().setGender(g),
            ),
            const SizedBox(height: GmSpace.ml),
          ],
        ],
      ),
      footer: GmPrimaryButton(
        label: 'common.saveContinue'.tr(),
        onPressed: selected == null ? null : () => context.push(AppRoutes.onboardingInterests),
      ),
    );
  }
}

/// Loads the catalogue for the steps that choose from it.
class _WithCatalog extends StatelessWidget {
  const _WithCatalog({required this.builder});

  final Widget Function(BuildContext context, Catalog catalog) builder;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CatalogCubit, CatalogState>(
      builder: (context, state) => switch (state) {
        CatalogSuccess(:final catalog) => builder(context, catalog),
        CatalogFailure(:final message) => Scaffold(
            body: GmErrorView(message: message, onRetry: () => context.read<CatalogCubit>().retry()),
          ),
        CatalogInitial() || CatalogLoading() => const Scaffold(body: GmLoadingView()),
      },
    );
  }
}

/// Step 4: "<Name>, let's pick your favourite interests!"
class OnboardingInterestsPage extends StatefulWidget {
  const OnboardingInterestsPage({super.key});

  @override
  State<OnboardingInterestsPage> createState() => _OnboardingInterestsPageState();
}

class _OnboardingInterestsPageState extends State<OnboardingInterestsPage> {
  String _query = '';

  @override
  void initState() {
    super.initState();
    context.read<CatalogCubit>().load();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    return _WithCatalog(
      builder: (context, catalog) {
        final state = context.watch<OnboardingCubit>().state;
        final q = _query.trim().toLowerCase();
        final groups = catalog.interestsByGroup.map(
          (group, list) => MapEntry(group, q.isEmpty ? list : list.where((i) => i.name.toLowerCase().contains(q)).toList()),
        )..removeWhere((_, list) => list.isEmpty);
        final count = state.interestIds.length;
        return FlowScaffold(
          progress: (4, _steps),
          titleColor: c.accent,
          title: 'onboarding.interestsTitle'.tr(args: [state.firstName]),
          subtitle: 'onboarding.interestsSubtitle'.tr(),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                onChanged: (v) => setState(() => _query = v),
                style: GmText.bodyL.copyWith(color: c.contentPrimary),
                decoration: InputDecoration(
                  hintText: 'onboarding.searchInterests'.tr(),
                  prefixIcon: Icon(Icons.search_rounded, color: c.contentTertiary),
                ),
              ),
              const SizedBox(height: GmSpace.m),
              Text(
                'onboarding.interestsLimits'.tr(args: ['${catalog.interestMin}', '${catalog.interestMax}']),
                style: GmText.micro.copyWith(color: c.contentSecondary),
              ),
              for (final entry in groups.entries) ...[
                const SizedBox(height: GmSpace.l),
                if (entry.key.isNotEmpty) ...[
                  Text(entry.key, style: GmText.bodyS.copyWith(color: c.contentSecondary)),
                  const SizedBox(height: GmSpace.m),
                ],
                Wrap(
                  spacing: GmSpace.m,
                  runSpacing: GmSpace.m,
                  children: [
                    for (final i in entry.value)
                      GmChip(
                        label: i.name,
                        isSelected: state.interestIds.contains(i.id),
                        onTap: () => context.read<OnboardingCubit>().toggleInterest(i.id, max: catalog.interestMax),
                      ),
                  ],
                ),
              ],
              if (groups.isEmpty) ...[
                const SizedBox(height: GmSpace.xl),
                Text('onboarding.noInterestMatch'.tr(), style: GmText.bodyS.copyWith(color: c.contentTertiary)),
              ],
            ],
          ),
          footer: GmPrimaryButton(
            label: 'common.saveContinue'.tr(),
            onPressed: count >= catalog.interestMin ? () => context.push(AppRoutes.onboardingRestrictions) : null,
          ),
        );
      },
    );
  }
}

/// Step 5: "Do you have any culinary restrictions?" (optional).
class OnboardingRestrictionsPage extends StatelessWidget {
  const OnboardingRestrictionsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    return _WithCatalog(
      builder: (context, catalog) {
        final selected = context.watch<OnboardingCubit>().state.restrictions;
        return FlowScaffold(
          progress: (5, _steps),
          trailing: TextButton(onPressed: () => context.push(AppRoutes.onboardingCuisines), child: Text('common.skip'.tr())),
          title: 'onboarding.restrictionsTitle'.tr(),
          subtitle: 'onboarding.restrictionsSubtitle'.tr(),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('onboarding.selectAny'.tr(), style: GmText.micro.copyWith(color: c.contentSecondary)),
              const SizedBox(height: GmSpace.ml),
              for (final r in catalog.restrictions) ...[
                GmOptionTile(
                  label: r,
                  isSelected: selected.contains(r),
                  onTap: () => context.read<OnboardingCubit>().toggleRestriction(r),
                ),
                const SizedBox(height: GmSpace.ml),
              ],
            ],
          ),
          footer: GmPrimaryButton(label: 'common.saveContinue'.tr(), onPressed: () => context.push(AppRoutes.onboardingCuisines)),
        );
      },
    );
  }
}

/// Step 6: "Choose your top 3 favourite cuisines", then the account is created.
class OnboardingCuisinesPage extends StatelessWidget {
  const OnboardingCuisinesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    return _WithCatalog(
      builder: (context, catalog) {
        return BlocConsumer<OnboardingCubit, OnboardingState>(
          listenWhen: (a, b) => a.status != b.status,
          listener: (context, state) {
            if (state.status == OnboardingStatus.success) {
              context.read<SessionCubit>().registered(state.mingler!);
            } else if (state.status == OnboardingStatus.failure) {
              showGmSnack(context, state.fieldErrors.values.firstOrNull ?? state.errorMessage ?? '');
              if (state.fieldErrors.containsKey('dateOfBirth')) context.go(AppRoutes.onboardingDob);
            }
          },
          builder: (context, state) {
            final selected = state.favouriteCuisines;
            final submitting = state.status == OnboardingStatus.submitting;
            void submit() => context.read<OnboardingCubit>().submit();
            return FlowScaffold(
              progress: (6, _steps),
              trailing: TextButton(onPressed: submitting ? null : submit, child: Text('common.skip'.tr())),
              title: 'onboarding.cuisinesTitle'.tr(args: ['${catalog.cuisineLimit}']),
              subtitle: 'onboarding.cuisinesSubtitle'.tr(),
              body: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('onboarding.cuisinesLimits'.tr(args: ['${catalog.cuisineLimit}']), style: GmText.micro.copyWith(color: c.contentSecondary)),
                  const SizedBox(height: GmSpace.ml),
                  for (final cuisine in catalog.cuisines) ...[
                    GmOptionTile(
                      label: cuisine,
                      isSelected: selected.contains(cuisine),
                      onTap: () => context.read<OnboardingCubit>().toggleCuisine(cuisine, max: catalog.cuisineLimit),
                    ),
                    const SizedBox(height: GmSpace.ml),
                  ],
                ],
              ),
              footer: GmPrimaryButton(
                label: 'common.saveContinue'.tr(),
                isLoading: submitting,
                onPressed: selected.isEmpty ? null : submit,
              ),
            );
          },
        );
      },
    );
  }
}
