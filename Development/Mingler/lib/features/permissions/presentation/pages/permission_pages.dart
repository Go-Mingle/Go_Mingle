import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:gomingle_customer_mobile/app/router/routes.dart';
import 'package:gomingle_customer_mobile/core/theme/theme.dart';
import 'package:gomingle_customer_mobile/core/widgets/widgets.dart';
import 'package:gomingle_customer_mobile/features/auth/presentation/bloc/session_cubit.dart';
import 'package:gomingle_customer_mobile/features/permissions/presentation/bloc/permissions_cubit.dart';

/// Centered icon, title and text with the action pinned to the bottom.
class _PermissionScaffold extends StatelessWidget {
  const _PermissionScaffold({required this.icon, required this.title, required this.message, required this.action, required this.onAction, required this.onSkip});

  final IconData icon;
  final String title;
  final String message;
  final String action;
  final VoidCallback onAction;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    final busy = context.select((PermissionsCubit p) => p.state is PermissionsLoading);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GmBackdrop(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(GmSpace.l),
            child: Column(
              children: [
                Align(alignment: Alignment.centerRight, child: TextButton(onPressed: onSkip, child: Text('common.skip'.tr()))),
                const Spacer(),
                DecoratedBox(
                  decoration: BoxDecoration(color: c.brandSoft, shape: BoxShape.circle),
                  child: Padding(padding: const EdgeInsets.all(GmSpace.l), child: Icon(icon, color: c.brand, size: 28)),
                ),
                const SizedBox(height: GmSpace.l),
                Text(title, textAlign: TextAlign.center, style: GmText.h3.copyWith(color: c.contentPrimary)),
                const SizedBox(height: GmSpace.m),
                Text(message, textAlign: TextAlign.center, style: GmText.bodyS.copyWith(color: c.contentSecondary)),
                const Spacer(flex: 2),
                GmPrimaryButton(label: action, isLoading: busy, onPressed: onAction),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Find tables near you" (Figma: Location).
class LocationPermissionPage extends StatelessWidget {
  const LocationPermissionPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<PermissionsCubit, PermissionsState>(
      listener: (context, state) {
        if (state is PermissionsSuccess || state is PermissionsFailure) {
          context.read<PermissionsCubit>().reset();
          context.go(AppRoutes.permissionNotifications);
        }
      },
      child: _PermissionScaffold(
        icon: Icons.location_on_outlined,
        title: 'permissions.locationTitle'.tr(),
        message: 'permissions.locationMessage'.tr(),
        action: 'permissions.locationAction'.tr(),
        onAction: () => context.read<PermissionsCubit>().requestLocation(),
        onSkip: () => context.go(AppRoutes.permissionNotifications),
      ),
    );
  }
}

/// "Stay in the loop" (Figma: Notification); the last step before Home.
class NotificationPermissionPage extends StatelessWidget {
  const NotificationPermissionPage({super.key});

  @override
  Widget build(BuildContext context) {
    void done() => context.read<SessionCubit>().welcomed();
    return BlocListener<PermissionsCubit, PermissionsState>(
      listener: (context, state) {
        if (state is PermissionsSuccess || state is PermissionsFailure) done();
      },
      child: _PermissionScaffold(
        icon: Icons.notifications_active_outlined,
        title: 'permissions.notificationsTitle'.tr(),
        message: 'permissions.notificationsMessage'.tr(),
        action: 'permissions.notificationsAction'.tr(),
        onAction: () => context.read<PermissionsCubit>().requestNotifications(),
        onSkip: done,
      ),
    );
  }
}
