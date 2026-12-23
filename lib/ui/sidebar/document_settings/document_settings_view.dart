import 'package:booklet/ui/sidebar/ai/ai_chat_vm.dart';
import 'package:booklet/ui/sidebar/ai/ai_settings.dart';
import 'package:file_selector/file_selector.dart';
import 'package:booklet/ui/sidebar/document_settings/file_import_dialog.dart';
import 'package:booklet/ui/sidebar/document_settings/epub_import_dialog.dart';
import 'package:booklet/ui/sidebar/document_settings/pdf_import_dialog.dart';
import 'package:booklet/ui/sidebar/document_settings/document_information_section.dart';
import 'package:booklet/ui/sidebar/document_settings/deleted_items_section.dart';
import 'package:booklet/ui/sidebar/document_settings/daily_snapshots_section.dart';
import 'package:flutter/material.dart';
import 'package:booklet/ui/sidebar/document_settings/html_import_dialog.dart';
import 'package:booklet/application/document_settings_controller.dart';
import 'package:booklet/ui/sidebar/document_settings/document_settings_vm.dart';

class DocumentSettingsView extends StatelessWidget {
  const DocumentSettingsView({super.key, required this.viewModel, this.chat});
  final AiChatVM? chat;

  final DocumentSettingsVM viewModel;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([
        viewModel.settingsController,
        viewModel.editorController,
      ]),
      builder: (context, _) => SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (chat != null) ...[
              AiSettings(chat: chat!),
              const Divider(height: 32),
            ],
            Text('Import from', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: viewModel.importMarkdown,
                icon: const Icon(Icons.description_outlined),
                label: const Text('Markdown'),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: viewModel.settingsController.isReadOnly
                    ? null
                    : () => showDialog<void>(
                        context: context,
                        barrierDismissible: false,
                        builder: (_) => HtmlImportDialog(
                          controller: viewModel.editorController,
                        ),
                      ),
                icon: const Icon(Icons.code),
                label: const Text('HTML'),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: viewModel.settingsController.isReadOnly
                    ? null
                    : () => showDialog<void>(
                        context: context,
                        barrierDismissible: false,
                        builder: (_) => PdfImportDialog(
                          controller: viewModel.editorController,
                        ),
                      ),
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: const Text('PDF'),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: viewModel.settingsController.isReadOnly
                    ? null
                    : () => showDialog<void>(
                        context: context,
                        barrierDismissible: false,
                        builder: (_) => EpubImportDialog(
                          controller: viewModel.editorController,
                        ),
                      ),
                icon: const Icon(Icons.menu_book_outlined),
                label: const Text('EPUB'),
              ),
            ),
            for (final isDocx in [true, false]) ...[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: viewModel.settingsController.isReadOnly
                      ? null
                      : () => showDialog<void>(
                          context: context,
                          barrierDismissible: false,
                          builder: (_) => FileImportDialog(
                            label: isDocx ? 'DOCX' : 'TXT',
                            typeGroup: isDocx
                                ? const XTypeGroup(
                                    label: 'Word document',
                                    extensions: ['docx'],
                                    uniformTypeIdentifiers: [
                                      'org.openxmlformats.wordprocessingml.document',
                                    ],
                                  )
                                : const XTypeGroup(
                                    label: 'Plain text',
                                    extensions: ['txt'],
                                    uniformTypeIdentifiers: [
                                      'public.plain-text',
                                    ],
                                  ),
                            description: isDocx
                                ? 'Import a Word document into a new editable page, including headings, basic formatting, lists, links, and embedded images. Tables import as text in reading order. Complex layouts may need adjustment. Save legacy .doc or encrypted documents as an unencrypted .docx first. Maximum file size: 50 MB.'
                                : 'Import plain text into a new editable page, preserving paragraphs and line breaks. Supports UTF-8 and UTF-16 with a byte-order mark. Maximum file size: 10 MB.',
                            onImport: isDocx
                                ? viewModel.editorController.importDocx
                                : viewModel.editorController.importTxt,
                          ),
                        ),
                  icon: Icon(
                    isDocx
                        ? Icons.description_outlined
                        : Icons.text_snippet_outlined,
                  ),
                  label: Text(isDocx ? 'DOCX' : 'TXT'),
                ),
              ),
            ],
            const SizedBox(height: 20),
            Text('Mode', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<DocumentEditMode>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: DocumentEditMode.edit,
                    label: Text('Edit'),
                    icon: Icon(Icons.edit_outlined),
                  ),
                  ButtonSegment(
                    value: DocumentEditMode.readOnly,
                    label: Text('Read only'),
                    icon: Icon(Icons.lock_outline),
                  ),
                ],
                selected: {viewModel.editMode},
                onSelectionChanged: (selection) =>
                    viewModel.updateEditMode(selection.first),
              ),
            ),
            const SizedBox(height: 20),
            DocumentInformationSection(controller: viewModel.editorController),
            DailySnapshotsSection(controller: viewModel.editorController),
            DeletedItemsSection(controller: viewModel.editorController),
          ],
        ),
      ),
    );
  }
}
