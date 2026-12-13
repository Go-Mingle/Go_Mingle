import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart';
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

  Future<void> _pick(int thisYear) async {
    final picked = await DobPickerSheet.show(
      context,
      firstYear: thisYear - 100,
      lastYear: thisYear - 18,
      initial: _day != null && _month != null && _year != null ? (_day!, _month!, _year!) : null,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _day = picked.$1;
      _month = picked.$2;
      _year = picked.$3;
      _error = null;
    });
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
              Expanded(child: _DobPill(hint: 'onboarding.day'.tr(), value: _day == null ? null : '$_day', onTap: () => _pick(thisYear))),
              const SizedBox(width: GmSpace.m),
              Expanded(
                flex: 2,
                child: _DobPill(hint: 'onboarding.month'.tr(), value: _month == null ? null : 'months.$_month'.tr(), onTap: () => _pick(thisYear)),
              ),
              const SizedBox(width: GmSpace.m),
              Expanded(child: _DobPill(hint: 'onboarding.year'.tr(), value: _year == null ? null : '$_year', onTap: () => _pick(thisYear))),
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

/// One of the Day / Month / Year boxes. Tapping any of them opens the picker.
class _DobPill extends StatelessWidget {
  const _DobPill({required this.hint, required this.value, required this.onTap});

  final String hint;
  final String? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    return Semantics(
      button: true,
      label: value == null ? hint : '$hint: $value',
      child: Material(
        color: c.bgInput,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(GmRadius.m), side: BorderSide(color: c.borderSecondary)),
        child: InkWell(
          borderRadius: BorderRadius.circular(GmRadius.m),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: GmSpace.ml, vertical: 14),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    value ?? hint,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GmText.bodyS.copyWith(color: value == null ? c.contentTertiary : c.contentPrimary),
                  ),
                ),
                Icon(Icons.keyboard_arrow_down_rounded, size: 20, color: c.contentSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The date of birth as three scrolling wheels in a bottom sheet: nothing is
/// cut off, however narrow the phone or long the month name.
class DobPickerSheet extends StatefulWidget {
  const DobPickerSheet({required this.firstYear, required this.lastYear, this.initial, super.key});

  final int firstYear;
  final int lastYear;
  final (int, int, int)? initial;

  /// Shows the sheet; returns (day, month, year) or null when dismissed.
  static Future<(int, int, int)?> show(BuildContext context, {required int firstYear, required int lastYear, (int, int, int)? initial}) {
    return showModalBottomSheet<(int, int, int)>(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(GmRadius.l))),
      builder: (_) => DobPickerSheet(firstYear: firstYear, lastYear: lastYear, initial: initial),
    );
  }

  @override
  State<DobPickerSheet> createState() => _DobPickerSheetState();
}

class _DobPickerSheetState extends State<DobPickerSheet> {
  late int _day = widget.initial?.$1 ?? 1;
  late int _month = widget.initial?.$2 ?? 1;
  late int _year = widget.initial?.$3 ?? widget.lastYear - 7;

  List<int> get _years => [for (var y = widget.lastYear; y >= widget.firstYear; y--) y];

  static int _daysIn(int month, int year) => DateTime(year, month + 1, 0).day;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    final days = _daysIn(_month, _year);
    if (_day > days) _day = days;
    Widget wheel({required int count, required int selected, required String Function(int) label, required ValueChanged<int> onChanged}) {
      return CupertinoPicker.builder(
        itemExtent: 40,
        scrollController: FixedExtentScrollController(initialItem: selected),
        selectionOverlay: CupertinoPickerDefaultSelectionOverlay(background: c.brand.withValues(alpha: 0.10)),
        onSelectedItemChanged: onChanged,
        childCount: count,
        itemBuilder: (_, i) => Center(child: Text(label(i), style: GmText.bodyL.copyWith(color: c.contentPrimary))),
      );
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(GmSpace.xl, 0, GmSpace.xl, GmSpace.l),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('onboarding.dobTitle'.tr(), style: GmText.h5.copyWith(color: c.contentPrimary)),
            const SizedBox(height: GmSpace.m),
            SizedBox(
              height: 200,
              child: Row(
                children: [
                  Expanded(
                    child: wheel(
                      count: days,
                      selected: _day - 1,
                      label: (i) => '${i + 1}',
                      onChanged: (i) => setState(() => _day = i + 1),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: wheel(
                      count: 12,
                      selected: _month - 1,
                      label: (i) => 'months.${i + 1}'.tr(),
                      onChanged: (i) => setState(() => _month = i + 1),
                    ),
                  ),
                  Expanded(
                    child: wheel(
                      count: _years.length,
                      selected: _years.indexOf(_year).clamp(0, _years.length - 1),
                      label: (i) => '${_years[i]}',
                      onChanged: (i) => setState(() => _year = _years[i]),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: GmSpace.l),
            GmPrimaryButton(label: 'common.done'.tr(), onPressed: () => Navigator.of(context).pop((_day, _month, _year))),
          ],
        ),
      ),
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
                'onboarding.interestsHint'.tr(args: ['${catalog.interestMin}', '$count']),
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
