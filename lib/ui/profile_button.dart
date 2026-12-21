import 'package:flutter/material.dart';

import '../account.dart';
import '../routes.dart';
import 'kit.dart';
import 'ph.dart';

/// دکمه‌ی پروفایل کاربر بالای همه‌ی صفحه‌ها؛ تنظیمات و حساب کاربری را باز می‌کند.
/// اگر کاربر وارد شده باشد، حرف اول اسمش را نشان می‌دهد.
class ProfileButton extends StatelessWidget {
  final bool glass;
  const ProfileButton({super.key, this.glass = false});

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: Account.I,
        builder: (context, _) {
          final acc = Account.I;
          final initial = acc.signedIn && acc.displayName.isNotEmpty ? acc.displayName.characters.first : null;
          final fg = glass ? Colors.white : K.fg;
          return KTap(
            label: 'پروفایل و تنظیمات',
            onTap: () => openSettings(context),
            scale: 0.9,
            child: Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: ShapeDecoration(
                color: glass ? Colors.white.withOpacity(0.14) : (initial != null ? K.leafSubtle : Colors.white),
                shape: CircleBorder(side: BorderSide(color: glass ? Colors.white.withOpacity(0.22) : K.border)),
              ),
              child: initial != null
                  ? Text(initial, style: KT.pb.copyWith(color: glass ? Colors.white : K.leaf, height: 1))
                  : Icon(Ph.userCircle, size: 24, color: fg),
            ),
          );
        },
      );
}
