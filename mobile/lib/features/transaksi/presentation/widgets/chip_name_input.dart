import 'package:material_ui/material_ui.dart';

final class ChipNameInput extends StatefulWidget {
  const ChipNameInput({
    super.key,
    required this.label,
    required this.hintText,
    required this.names,
    required this.onAdd,
    required this.onRemoveAt,
  });

  final String label;
  final String hintText;
  final List<String> names;
  final ValueChanged<String> onAdd;
  final ValueChanged<int> onRemoveAt;

  @override
  State<ChipNameInput> createState() => _ChipNameInputState();
}

final class _ChipNameInputState extends State<ChipNameInput> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleAdd() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    widget.onAdd(text);
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          widget.label,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        Row(
          children: <Widget>[
            Expanded(
              child: TextField(
                controller: _controller,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _handleAdd(),
                decoration: InputDecoration(
                  hintText: widget.hintText,
                  isDense: true,
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.tonal(
              onPressed: _handleAdd,
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 48),
                padding: const EdgeInsets.symmetric(horizontal: 14),
              ),
              child: const Text('Tambah'),
            ),
          ],
        ),
        if (widget.names.isNotEmpty) ...<Widget>[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              for (var i = 0; i < widget.names.length; i++)
                InputChip(
                  label: Text(widget.names[i]),
                  onDeleted: () => widget.onRemoveAt(i),
                  deleteIconColor: const Color(0xFF64748B),
                  backgroundColor: const Color(0xFFECFDF5),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
