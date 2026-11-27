import 'package:flutter/material.dart';

/// 모든 화면에서 홈으로 바로 가는 버튼. 쌓여 있던 화면을 모두 닫고 홈만 남긴다.
class HomeButton extends StatelessWidget {
  const HomeButton({super.key, this.dark = false});

  /// 어두운 배경(가로 어항 전체 화면) 위에서는 밝게 그린다.
  final bool dark;

  static void goHome(BuildContext context) =>
      Navigator.of(context).pushNamedAndRemoveUntil('/', (_) => false);

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: '홈으로',
    child: Tooltip(
      message: '홈으로',
      child: Material(
        color: dark ? Colors.white : const Color(0xffe8f1fc),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => goHome(context),
          child: const SizedBox.square(
            dimension: 40,
            child: Icon(Icons.home_rounded, size: 22, color: Color(0xff1f6fd0)),
          ),
        ),
      ),
    ),
  );
}
