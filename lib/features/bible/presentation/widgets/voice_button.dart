import 'package:flutter/material.dart';

/// Bright yellow with black: the strongest contrast there is, and a colour
/// nothing else in the app uses, so it reads as "the button" to someone who
/// can barely make out shapes.
const voiceButtonColor = Color(0xFFFFC400);
const voiceButtonInk = Color(0xFF111111);

/// The microphone, as a large yellow disc with a thick black ring.
///
/// Far bigger than a normal floating button on purpose: it is meant to be
/// found by someone with very little sight, by its size and colour alone.
class VoiceButton extends StatelessWidget {
  const VoiceButton({required this.onPressed, this.size = 128, super.key});

  final VoidCallback onPressed;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Pedir por voz',
      child: Semantics(
        button: true,
        label: 'Pedir por voz',
        excludeSemantics: true,
        child: Material(
          color: voiceButtonColor,
          elevation: 10,
          shadowColor: Colors.black,
          shape: CircleBorder(side: BorderSide(color: voiceButtonInk, width: size * 0.045)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            customBorder: const CircleBorder(),
            child: SizedBox.square(
              dimension: size,
              child: Icon(Icons.mic_rounded, size: size * 0.6, color: voiceButtonInk),
            ),
          ),
        ),
      ),
    );
  }
}
