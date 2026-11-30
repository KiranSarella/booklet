import 'package:flutter/material.dart';

enum PreviewSize {
  small('Small', 280),
  medium('Medium', 480),
  large('Large', 720);

  const PreviewSize(this.label, this.maxExtent);

  final String label;
  final double maxExtent;

  static PreviewSize fromName(Object? value) => switch (value) {
    'small' => small,
    'large' => large,
    _ => medium,
  };
}

class PreviewSizeButton extends StatelessWidget {
  const PreviewSizeButton({
    super.key,
    required this.size,
    required this.selected,
    required this.onPressed,
  });

  final PreviewSize size;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        backgroundColor: selected
            ? Theme.of(context).colorScheme.primaryContainer
            : Colors.transparent,
      ),
      child: Text(size.label),
    );
  }
}
