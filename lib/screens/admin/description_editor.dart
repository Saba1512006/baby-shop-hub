import 'package:flutter/material.dart';
import 'package:html_editor_enhanced/html_editor.dart';

class DescriptionEditor extends StatefulWidget {
  final String initialHtml;
  const DescriptionEditor({super.key, required this.initialHtml});

  @override
  State<DescriptionEditor> createState() => _DescriptionEditorState();
}

class _DescriptionEditorState extends State<DescriptionEditor> {
  final controller = HtmlEditorController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Edit Description"),
        actions: [
          TextButton(
            onPressed: () async {
              final text = await controller.getText();
              Navigator.pop(context, text);
            },
            child: const Text("SAVE", style: TextStyle(color: Colors.white)),
          )
        ],
      ),
      body: HtmlEditor(
        controller: controller,
        htmlEditorOptions: HtmlEditorOptions(
          initialText: widget.initialHtml,
          hint: "Write product description...",
        ),
        htmlToolbarOptions: const HtmlToolbarOptions(
          toolbarPosition: ToolbarPosition.aboveEditor,
          defaultToolbarButtons: [
            StyleButtons(),
            FontButtons(),
            ListButtons(),
            ParagraphButtons(),
            InsertButtons(),
          ],
        ),
      ),
    );
  }
}
