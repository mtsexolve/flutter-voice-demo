import 'package:flutter/material.dart';

class DropdownMenuStyled extends StatelessWidget {
  final String labelText;
  final Function onChanged;
  final String value;
  final List<String> items;
  final TextEditingController? controller;
  final bool enabled;
  const DropdownMenuStyled({
    super.key,
    required this.labelText,
    required this.onChanged,
    required this.value,
    required this.items,
    this.controller,
    this.enabled = true,
  });
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      children: <Widget>[
        Text("$labelText ", style: Theme.of(context).textTheme.titleSmall),
        SizedBox(width: 20),
        Expanded(
          child: DropdownMenu<String>(
            initialSelection: value,
            controller: controller,
            enabled: enabled,
            dropdownMenuEntries: items.map((String value) {
              return DropdownMenuEntry<String>(value: value, label: value);
            }).toList(),
            onSelected: (String? newValue) {
              if (newValue != null) {
                onChanged(newValue);
              }
            },
          ),
        ),
      ],
    );
  }
}
