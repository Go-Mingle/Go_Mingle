import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:gomingle_customer_mobile/app/router/routes.dart';
import 'package:gomingle_customer_mobile/core/theme/theme.dart';
import 'package:gomingle_customer_mobile/core/widgets/widgets.dart';
import 'package:gomingle_customer_mobile/features/auth/domain/entities/mingler.dart';
import 'package:gomingle_customer_mobile/features/auth/presentation/bloc/session_cubit.dart';
import 'package:gomingle_customer_mobile/features/profile/presentation/bloc/profile_cubit.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

/// Profile tab (Figma: Profile).
class ProfilePage extends StatelessWidget {
  const ProfilePage({required this.themeMode, required this.onThemeMode, super.key});

  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeMode;

  static final _terms = Uri.parse('https://gomingle-admin.vercel.app/terms');
  static final _privacy = Uri.parse('https://gomingle-admin.vercel.app/privacy');
  static final _support = Uri(scheme: 'mailto', path: 'support@gomingle.com');

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionCubit>().state;
    final mingler = switch (session) {
      SessionAuthenticated(:final mingler) => mingler,
      _ => null,
    };
    return Scaffold(
      body: SafeArea(
        child: mingler == null
            ? GmMessageView(
                icon: Icons.person_outline_rounded,
                title: 'profile.guestTitle'.tr(),
                message: 'profile.guestMessage'.tr(),
                actionLabel: 'profile.guestAction'.tr(),
                onAction: () => context.read<SessionCubit>().leave(),
              )
            : BlocListener<ProfileCubit, ProfileState>(
                listenWhen: (a, b) => a.status != b.status,
                listener: (context, state) {
                  if (state.status == ProfileStatus.success && state.mingler != null) {
                    context.read<SessionCubit>().minglerUpdated(state.mingler!);
                  } else if (state.status == ProfileStatus.failure) {
                    showGmSnack(context, state.errorMessage ?? '');
                  }
                },
                child: _Profile(mingler: mingler, themeMode: themeMode, onThemeMode: onThemeMode),
              ),
      ),
    );
  }
}

class _Profile extends StatelessWidget {
  const _Profile({required this.mingler, required this.themeMode, required this.onThemeMode});

  final Mingler mingler;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeMode;

  Future<void> _pickPhoto(BuildContext context) async {
    final cubit = context.read<ProfileCubit>();
    final file = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1024, imageQuality: 85);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    final name = file.name.toLowerCase();
    final type = name.endsWith('.png') ? 'image/png' : (name.endsWith('.webp') ? 'image/webp' : 'image/jpeg');
    await cubit.setPhoto(bytes, type);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    final loading = context.select((ProfileCubit p) => p.state.status == ProfileStatus.loading);
    return ListView(
      padding: const EdgeInsets.fromLTRB(GmSpace.l, GmSpace.xxl, GmSpace.l, GmSpace.xxxl),
      children: [
        Center(
          child: Stack(
            children: [
              MinglerAvatar(mingler: mingler, size: 100),
              Positioned(
                right: 0,
                bottom: 0,
                child: GmIconButton(
                  icon: Icons.photo_camera_outlined,
                  tooltip: 'profile.changePhoto'.tr(),
                  size: 36,
                  isSoft: true,
                  onPressed: loading ? null : () => _pickPhoto(context),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: GmSpace.xl),
        Text(mingler.fullName, textAlign: TextAlign.center, style: GmText.h3.copyWith(color: c.contentPrimary)),
        const SizedBox(height: GmSpace.xs),
        Text(mingler.phone ?? mingler.email ?? '', textAlign: TextAlign.center, style: GmText.bodyS.copyWith(color: c.contentSecondary)),
        const SizedBox(height: GmSpace.xl),
        Row(
          children: [
            Expanded(child: _Score(label: 'profile.points'.tr(), value: '${mingler.loyaltyPoints}')),
            const SizedBox(width: GmSpace.xs),
            Expanded(child: _Score(label: 'profile.interests'.tr(), value: '${mingler.interests.length}')),
            const SizedBox(width: GmSpace.xs),
            Expanded(child: _Score(label: 'profile.cuisines'.tr(), value: '${mingler.favouriteCuisines.length}')),
          ],
        ),
        const SizedBox(height: GmSpace.xxl),
        _Group(
          title: 'profile.details'.tr(),
          items: [
            _Item(
              icon: Icons.badge_outlined,
              title: 'profile.viewProfile'.tr(),
              subtitle: 'profile.viewProfileSub'.tr(),
              onTap: () => context.push(AppRoutes.editProfile),
            ),
            _Item(
              icon: Icons.auto_awesome_outlined,
              title: 'profile.interests'.tr(),
              subtitle: 'profile.selected'.plural(mingler.interests.length),
              onTap: () => context.push('${AppRoutes.editProfile}/interests'),
            ),
            _Item(
              icon: Icons.restaurant_menu_outlined,
              title: 'profile.eating'.tr(),
              subtitle: [...mingler.restrictions, ...mingler.favouriteCuisines].join(', ').ifEmpty('profile.notSet'.tr()),
              onTap: () => context.push('${AppRoutes.editProfile}/food'),
            ),
          ],
        ),
        _Group(
          title: 'profile.manage'.tr(),
          items: [
            _Item(
              icon: Icons.dark_mode_outlined,
              title: 'profile.darkMode'.tr(),
              trailing: Switch(
                value: themeMode != ThemeMode.light,
                activeTrackColor: c.brand,
                onChanged: (on) => onThemeMode(on ? ThemeMode.dark : ThemeMode.light),
              ),
            ),
          ],
        ),
        _Group(
          title: 'profile.settings'.tr(),
          items: [
            _Item(icon: Icons.description_outlined, title: 'profile.terms'.tr(), onTap: () => launchUrl(ProfilePage._terms)),
            _Item(icon: Icons.privacy_tip_outlined, title: 'profile.privacy'.tr(), onTap: () => launchUrl(ProfilePage._privacy)),
            _Item(
              icon: Icons.support_agent_outlined,
              title: 'profile.contact'.tr(),
              subtitle: 'profile.contactSub'.tr(),
              onTap: () => launchUrl(ProfilePage._support),
            ),
          ],
        ),
        _Group(
          items: [
            _Item(
              icon: Icons.logout_rounded,
              title: 'profile.logout'.tr(),
              subtitle: 'profile.logoutSub'.tr(),
              onTap: () => _confirmLogout(context),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final c = context.gm;
    final yes = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => Padding(
        padding: const EdgeInsets.fromLTRB(GmSpace.l, 0, GmSpace.l, GmSpace.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('profile.logoutTitle'.tr(), style: GmText.h4.copyWith(color: c.contentPrimary)),
            const SizedBox(height: GmSpace.m),
            Text('profile.logoutMessage'.tr(), style: GmText.bodyS.copyWith(color: c.contentSecondary)),
            const SizedBox(height: GmSpace.xl),
            GmPrimaryButton(label: 'profile.logout'.tr(), onPressed: () => Navigator.pop(sheet, true)),
            const SizedBox(height: GmSpace.m),
            GmSecondaryButton(label: 'common.cancel'.tr(), onPressed: () => Navigator.pop(sheet, false)),
          ],
        ),
      ),
    );
    if ((yes ?? false) && context.mounted) await context.read<SessionCubit>().signOut();
  }
}

extension on String {
  String ifEmpty(String fallback) => isEmpty ? fallback : this;
}

/// The Mingler's photo, or their initials on their colour.
class MinglerAvatar extends StatelessWidget {
  const MinglerAvatar({required this.mingler, this.size = 40, super.key});

  final Mingler mingler;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    final hex = int.tryParse(mingler.avatarColor.replaceFirst('#', ''), radix: 16);
    final colour = hex == null ? c.brand : Color(0xFF000000 | hex);
    if (mingler.photoUrl != null) {
      return GmNetworkImage(url: mingler.photoUrl, width: size, height: size, radius: size / 2, icon: Icons.person_rounded);
    }
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: colour, shape: BoxShape.circle),
      child: Text(mingler.initials, style: GmText.h3.copyWith(color: c.onBrand, fontSize: size * 0.36)),
    );
  }
}

class _Score extends StatelessWidget {
  const _Score({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: GmSpace.l, horizontal: GmSpace.s),
      decoration: BoxDecoration(color: c.bgSecondary, borderRadius: BorderRadius.circular(GmRadius.m), border: Border.all(color: c.borderSecondary)),
      child: Column(
        children: [
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: GmText.micro.copyWith(color: c.contentSecondary)),
          const SizedBox(height: GmSpace.xs),
          Text(value, style: GmText.h3.copyWith(color: c.contentPrimary)),
        ],
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.items, this.title});

  final String? title;
  final List<_Item> items;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    return Padding(
      padding: const EdgeInsets.only(bottom: GmSpace.xxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Text(title!, style: GmText.h5.copyWith(color: c.contentPrimary)),
            const SizedBox(height: GmSpace.m),
          ],
          DecoratedBox(
            decoration: BoxDecoration(
              color: c.bgSecondary,
              borderRadius: BorderRadius.circular(GmRadius.l),
              border: Border.all(color: c.borderSecondary),
            ),
            child: Column(
              children: [
                for (var i = 0; i < items.length; i++) ...[
                  if (i > 0) Divider(height: 1, color: c.borderSecondary),
                  items[i],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({required this.icon, required this.title, this.subtitle, this.onTap, this.trailing});

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: GmSpace.l, vertical: GmSpace.xs),
      leading: DecoratedBox(
        decoration: BoxDecoration(color: c.brandSoft, shape: BoxShape.circle),
        child: Padding(padding: const EdgeInsets.all(GmSpace.m), child: Icon(icon, size: 20, color: c.brand)),
      ),
      title: Text(title, style: GmText.h6.copyWith(color: c.contentPrimary)),
      subtitle: subtitle == null ? null : Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis, style: GmText.micro.copyWith(color: c.contentSecondary)),
      trailing: trailing ?? (onTap == null ? null : Icon(Icons.chevron_right_rounded, color: c.contentSecondary)),
    );
  }
}
