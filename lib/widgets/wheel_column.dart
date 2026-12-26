import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';

/// A flat wheel with the chosen item in green.
class WheelColumn extends StatelessWidget {
  const WheelColumn({
    required this.controller,
    required this.items,
    required this.selected,
    required this.onSelected,
    required this.title,
    this.empty = '',
    super.key,
  });

  final String title;
  final String empty;
  final FixedExtentScrollController controller;
  final List<String> items;
  final int selected;
  final ValueChanged<int> onSelected;

  static const _extent = 46.0;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text(title, style: rubik(14, weight: 600, color: c.textSoft)),
        ),
        Expanded(
          child: items.isEmpty
              ? Center(
                  child: Text(empty, style: rubik(14, color: c.textFaint)),
                )
              : LayoutBuilder(
                  builder: (context, constraints) => GestureDetector(
                    onTapUp: (details) {
                      final by =
                          (details.localPosition.dy -
                              constraints.maxHeight / 2) /
                          _extent;
                      controller.animateToItem(
                        (controller.selectedItem + by.round()).clamp(
                          0,
                          items.length - 1,
                        ),
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeOut,
                      );
                    },
                    child: ListWheelScrollView.useDelegate(
                      controller: controller,
                      itemExtent: _extent,
                      diameterRatio: 100,
                      perspective: 0.0001,
                      physics: const FixedExtentScrollPhysics(),
                      onSelectedItemChanged: onSelected,
                      childDelegate: ListWheelChildBuilderDelegate(
                        childCount: items.length,
                        builder: (context, i) => _item(c, i),
                      ),
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _item(Palette c, int i) => Center(
    child: Container(
      height: 40,
      constraints: const BoxConstraints(minWidth: 90),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: i == selected
          ? BoxDecoration(
              color: c.primarySoft,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: c.primary),
            )
          : null,
      child: Center(
        widthFactor: 1,
        child: Text(
          items[i],
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: rubik(
            16,
            weight: i == selected ? 600 : 400,
            color: i == selected ? c.text : c.textFaint,
          ),
        ),
      ),
    ),
  );
}
