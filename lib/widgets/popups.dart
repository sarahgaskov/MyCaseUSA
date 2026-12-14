import 'package:flutter/material.dart';

Future<String?> showInputPopup(BuildContext context, String header, String prompt) async {
    String input = '';

    return showDialog<String>(
        context: context,
        barrierDismissible: false,

        builder: (BuildContext dialogContext) {
            return AlertDialog(
                title: Text(header),
                    
                content: TextField(
                    autofocus: true,
                    onChanged: (value) => input = value,
                    decoration: InputDecoration(
                        hintText: prompt,
                    ),
                ),

                actions: <Widget>[
                    TextButton(
                        onPressed: () => Navigator.of(dialogContext).pop(null),
                        child: const Text('Cancel'),
                    ),
                    TextButton(
                        onPressed: () => Navigator.of(dialogContext).pop(input),
                        child: const Text('Confirm'),
                    ),
                ],
            );
        }
    );
}
