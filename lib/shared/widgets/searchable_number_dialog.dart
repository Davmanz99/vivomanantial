import 'package:flutter/material.dart';

/// Generic "search by number" dialog, shared by the Bible chapter search and
/// the hymn number search — both are the same interaction with different
/// copy.
class SearchableNumberDialog extends StatefulWidget {
  const SearchableNumberDialog({
    required this.title,
    required this.label,
    super.key,
  });

  final String title;
  final String label;

  @override
  State<SearchableNumberDialog> createState() => _SearchableNumberDialogState();

  /// Shows the dialog and returns the parsed number, or `null` if the user
  /// cancelled or entered an invalid value.
  static Future<int?> show(
    BuildContext context, {
    required String title,
    required String label,
  }) {
    return showDialog<int>(
      context: context,
      builder: (_) => SearchableNumberDialog(title: title, label: label),
    );
  }
}

class _SearchableNumberDialogState extends State<SearchableNumberDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final value = int.tryParse(_controller.text);
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        keyboardType: TextInputType.number,
        autofocus: true,
        decoration: InputDecoration(hintText: widget.label),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        TextButton(onPressed: _submit, child: const Text('Buscar')),
      ],
    );
  }
}
