import 'package:material_ui/material_ui.dart';

/// [IndexedStack] that also stops the tickers of the tabs that are not
/// showing. The stack keeps every tab alive (state, scroll) but, on its own,
/// lets their loaders, flames and running lights keep drawing frames behind
/// the visible one.
class ActiveTabStack extends StatelessWidget {
  const ActiveTabStack({
    required this.index,
    required this.children,
    super.key,
  });

  final int index;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => IndexedStack(
    index: index,
    children: [
      for (var i = 0; i < children.length; i++)
        TickerMode(enabled: i == index, child: children[i]),
    ],
  );
}
