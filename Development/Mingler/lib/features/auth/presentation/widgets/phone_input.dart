import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gomingle_customer_mobile/core/theme/theme.dart';
import 'package:gomingle_customer_mobile/core/widgets/widgets.dart';

/// The +92 mobile number field (Figma: Contact Input).
class PhoneInput extends StatelessWidget {
  const PhoneInput({required this.controller, this.errorText, this.onSubmitted, super.key});

  final TextEditingController controller;
  final String? errorText;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final c = context.gm;
    return TextField(
      controller: controller,
      autofocus: true,
      keyboardType: TextInputType.phone,
      textInputAction: TextInputAction.done,
      autofillHints: const [AutofillHints.telephoneNumberNational],
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9 ]')), LengthLimitingTextInputFormatter(12)],
      style: GmText.bodyL.copyWith(color: c.contentPrimary),
      onSubmitted: onSubmitted,
      decoration: InputDecoration(
        hintText: 'auth.phoneHint'.tr(),
        errorText: errorText,
        prefixIcon: Padding(
          padding: const EdgeInsetsDirectional.only(start: GmSpace.l, end: GmSpace.m),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const PakistanFlag(),
              const SizedBox(width: GmSpace.m),
              Text('+92', style: GmText.bodyL.copyWith(color: c.contentPrimary)),
              const SizedBox(width: GmSpace.m),
              Container(width: 1, height: 24, color: c.borderPrimary),
            ],
          ),
        ),
      ),
    );
  }
}
