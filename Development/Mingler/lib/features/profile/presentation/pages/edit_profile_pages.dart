import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:gomingle_customer_mobile/core/theme/theme.dart';
import 'package:gomingle_customer_mobile/core/utils/validators.dart';
import 'package:gomingle_customer_mobile/core/widgets/widgets.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/entities/mingler.dart';
import 'package:gomingle_customer_mobile/features/auth/presentation/bloc/session_cubit.dart';
import 'package:gomingle_customer_mobile/features/auth/presentation/widgets/flow_scaffold.dart';
import 'package:gomingle_customer_mobile/features/catalog/domain/entities/catalog.dart';
import 'package:gomingle_customer_mobile/features/catalog/presentation/bloc/catalog_cubit.dart';
import 'package:gomingle_customer_mobile/features/profile/domain/entities/profile_changes.dart';
import 'package:gomingle_customer_mobile/features/profile/presentation/bloc/profile_cubit.dart';

Mingler? _current(BuildContext context) => switch (context.read<SessionCubit>().state) {
      SessionAuthenticated(:final mingler) => mingler,
      _ => null,
    };

/// Saves through [ProfileCubit], updates the session and closes on success.
class _SaveListener extends StatelessWidget {
  const _SaveListener({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocListener<ProfileCubit, ProfileState>(
      listenWhen: (a, b) => a.status != b.status,
      listener: (context, state) {
        if (state.status == ProfileStatus.success && state.mingler != null) {
          context.read<SessionCubit>().minglerUpdated(state.mingler!);
          showGmSnack(context, 'profile.saved'.tr());
          context.pop();
        } else if (state.status == ProfileStatus.failure && state.fieldErrors.isEmpty) {
          showGmSnack(context, state.errorMessage ?? '');
        }
      },
      child: child,
    );
  }
}

/// "View Profile": name, email, gender and area (GM-3).
class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  late final Mingler? _m = _current(context);
  late final _name = TextEditingController(text: _m?.fullName);
  late final _email = TextEditingController(text: _m?.email);
  late final _city = TextEditingController(text: _m?.city);
  late final _area = TextEditingController(text: _m?.area);
  late String? _gender = _m?.gender;
  final _errors = <String, String>{};

  @override
  void dispose() {
    for (final c in [_name, _email, _city, _area]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    final errors = <String, String>{
      if (!GmValidators.isName(_name.text)) 'fullName': 'onboarding.nameInvalid'.tr(),
      if (_email.text.trim().isNotEmpty && !GmValidators.isEmail(_email.text)) 'email': 'auth.emailInvalid'.tr(),
    };
    setState(() => _errors
      ..clear()
      ..addAll(errors));
    if (errors.isNotEmpty) return;
    context.read<ProfileCubit>().save(
          ProfileChanges(
            fullName: _name.text.trim(),
            email: _email.text.trim().isEmpty ? null : _email.text.trim().toLowerCase(),
            gender: _gender,
            city: _city.text.trim(),
            area: _area.text.trim(),
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    InputDecoration deco(String label, String key, Map<String, String> server) =>
        InputDecoration(labelText: label.tr(), errorText: _errors[key] ?? server[key]);
    return _SaveListener(
      child: BlocConsumer<ProfileCubit, ProfileState>(
        // "Use my current location": fill city and area, or say why not.
        listenWhen: (a, b) => a.foundPlace != b.foundPlace || a.locateError != b.locateError,
        listener: (context, state) {
          final place = state.foundPlace;
          if (place != null) {
            if (place.city.isNotEmpty) _city.text = place.city;
            if (place.areaDistrict.isNotEmpty) _area.text = place.areaDistrict;
            showGmSnack(context, 'profile.locationFilled'.tr());
          } else if (state.locateError != null) {
            showGmSnack(context, state.locateError!);
          }
        },
        builder: (context, state) => FlowScaffold(
          title: 'profile.viewProfile'.tr(),
          subtitle: 'profile.editSubtitle'.tr(),
          body: Column(
            children: [
              TextField(controller: _name, textCapitalization: TextCapitalization.words, style: GmText.bodyL.copyWith(color: c.contentPrimary), decoration: deco('profile.name', 'fullName', state.fieldErrors)),
              const SizedBox(height: GmSpace.l),
              TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                style: GmText.bodyL.copyWith(color: c.contentPrimary),
                decoration: deco('profile.email', 'email', state.fieldErrors),
              ),
              const SizedBox(height: GmSpace.l),
              TextFormField(
                enabled: false,
                initialValue: _m?.phone ?? '',
                style: GmText.bodyL.copyWith(color: c.contentTertiary),
                decoration: InputDecoration(labelText: 'profile.phone'.tr()),
              ),
              const SizedBox(height: GmSpace.l),
              TextField(controller: _city, style: GmText.bodyL.copyWith(color: c.contentPrimary), decoration: deco('profile.city', 'city', state.fieldErrors)),
              const SizedBox(height: GmSpace.l),
              TextField(controller: _area, style: GmText.bodyL.copyWith(color: c.contentPrimary), decoration: deco('profile.area', 'area', state.fieldErrors)),
              const SizedBox(height: GmSpace.s),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: state.isLocating ? null : () => context.read<ProfileCubit>().useMyLocation(),
                  icon: state.isLocating
                      ? SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2, color: c.brand))
                      : Icon(Icons.my_location_rounded, size: 18, color: c.brand),
                  label: Text((state.isLocating ? 'profile.locating' : 'profile.useMyLocation').tr()),
                ),
              ),
              const SizedBox(height: GmSpace.l),
              Align(alignment: Alignment.centerLeft, child: Text('profile.gender'.tr(), style: GmText.h6.copyWith(color: c.contentPrimary))),
              const SizedBox(height: GmSpace.m),
              for (final g in const ['MALE', 'FEMALE', 'PREFER_NOT_TO_SAY']) ...[
                GmOptionTile(label: 'gender.$g'.tr(), isSelected: _gender == g, onTap: () => setState(() => _gender = g)),
                const SizedBox(height: GmSpace.m),
              ],
            ],
          ),
          footer: GmPrimaryButton(label: 'common.save'.tr(), isLoading: state.status == ProfileStatus.loading, onPressed: _save),
        ),
      ),
    );
  }
}

Widget _withCatalog(BuildContext context, Widget Function(Catalog catalog) builder) {
  return BlocBuilder<CatalogCubit, CatalogState>(
    builder: (context, state) => switch (state) {
      CatalogSuccess(:final catalog) => builder(catalog),
      CatalogFailure(:final message) => Scaffold(body: GmErrorView(message: message, onRetry: () => context.read<CatalogCubit>().retry())),
      CatalogInitial() || CatalogLoading() => const Scaffold(body: GmLoadingView()),
    },
  );
}

/// "Update Interests" (Figma: Profile → Update Interests).
class EditInterestsPage extends StatefulWidget {
  const EditInterestsPage({super.key});

  @override
  State<EditInterestsPage> createState() => _EditInterestsPageState();
}

class _EditInterestsPageState extends State<EditInterestsPage> {
  late final List<String> _selected = [...?_current(context)?.interestIds];

  @override
  void initState() {
    super.initState();
    context.read<CatalogCubit>().load();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    return _SaveListener(
      child: _withCatalog(
        context,
        (catalog) => BlocBuilder<ProfileCubit, ProfileState>(
          builder: (context, state) => FlowScaffold(
            title: 'profile.interests'.tr(),
            subtitle: 'onboarding.interestsHint'.tr(args: ['${catalog.interestMin}', '${_selected.length}']),
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final entry in catalog.interestsByGroup.entries) ...[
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
                          isSelected: _selected.contains(i.id),
                          onTap: () => setState(() {
                            if (!_selected.remove(i.id) && (catalog.interestMax == null || _selected.length < catalog.interestMax!)) _selected.add(i.id);
                          }),
                        ),
                    ],
                  ),
                  const SizedBox(height: GmSpace.l),
                ],
              ],
            ),
            footer: GmPrimaryButton(
              label: 'common.save'.tr(),
              isLoading: state.status == ProfileStatus.loading,
              onPressed: _selected.length < catalog.interestMin ? null : () => context.read<ProfileCubit>().save(ProfileChanges(interestIds: _selected)),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Eating preferences": culinary restrictions and favourite cuisines.
class EditFoodPage extends StatefulWidget {
  const EditFoodPage({super.key});

  @override
  State<EditFoodPage> createState() => _EditFoodPageState();
}

class _EditFoodPageState extends State<EditFoodPage> {
  late final List<String> _restrictions = [...?_current(context)?.restrictions];
  late final List<String> _cuisines = [...?_current(context)?.favouriteCuisines];

  @override
  void initState() {
    super.initState();
    context.read<CatalogCubit>().load();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    return _SaveListener(
      child: _withCatalog(
        context,
        (catalog) => BlocBuilder<ProfileCubit, ProfileState>(
          builder: (context, state) => FlowScaffold(
            title: 'profile.eating'.tr(),
            subtitle: 'onboarding.restrictionsSubtitle'.tr(),
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('profile.restrictions'.tr(), style: GmText.h6.copyWith(color: c.contentPrimary)),
                const SizedBox(height: GmSpace.m),
                for (final r in catalog.restrictions) ...[
                  GmOptionTile(
                    label: r,
                    isSelected: _restrictions.contains(r),
                    onTap: () => setState(() {
                      if (!_restrictions.remove(r)) _restrictions.add(r);
                    }),
                  ),
                  const SizedBox(height: GmSpace.m),
                ],
                const SizedBox(height: GmSpace.l),
                Text('onboarding.cuisinesLimits'.tr(args: ['${catalog.cuisineLimit}']), style: GmText.h6.copyWith(color: c.contentPrimary)),
                const SizedBox(height: GmSpace.m),
                for (final cu in catalog.cuisines) ...[
                  GmOptionTile(
                    label: cu,
                    isSelected: _cuisines.contains(cu),
                    onTap: () => setState(() {
                      if (!_cuisines.remove(cu) && _cuisines.length < catalog.cuisineLimit) _cuisines.add(cu);
                    }),
                  ),
                  const SizedBox(height: GmSpace.m),
                ],
              ],
            ),
            footer: GmPrimaryButton(
              label: 'common.save'.tr(),
              isLoading: state.status == ProfileStatus.loading,
              onPressed: () => context.read<ProfileCubit>().save(ProfileChanges(restrictions: _restrictions, favouriteCuisines: _cuisines)),
            ),
          ),
        ),
      ),
    );
  }
}
