import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Reusable File Picker Form Field with single/multi file support, previews, and removal.
class FilePickerField extends StatefulWidget {
  final String? label;
  final String? hint;
  final String? placeholder;
  final List<String>? initialFiles;
  final bool allowMultiple;
  final List<String>? allowedExtensions;
  final FileType fileType;
  final void Function(List<String> filePaths)? onChanged;
  final String? Function(List<String>)? validator;
  final bool enabled;

  const FilePickerField({
    super.key,
    this.label,
    this.hint = 'Tap to select files',
    this.placeholder,
    this.initialFiles,
    this.allowMultiple = false,
    this.allowedExtensions,
    this.fileType = FileType.any,
    this.onChanged,
    this.validator,
    this.enabled = true,
  });

  @override
  State<FilePickerField> createState() => _FilePickerFieldState();
}

class _FilePickerFieldState extends State<FilePickerField> {
  final List<String> _selectedFiles = [];

  @override
  void initState() {
    super.initState();
    if (widget.initialFiles != null) {
      _selectedFiles.addAll(widget.initialFiles!);
    }
  }

  Future<void> _pickFiles() async {
    if (!widget.enabled) return;

    try {
      final result = await FilePicker.platform.pickFiles(
        allowMultiple: widget.allowMultiple,
        type: widget.allowedExtensions != null ? FileType.custom : widget.fileType,
        allowedExtensions: widget.allowedExtensions,
      );

      if (result != null && result.files.isNotEmpty) {
        setState(() {
          if (!widget.allowMultiple) {
            _selectedFiles.clear();
          }
          for (final file in result.files) {
            if (file.path != null && !_selectedFiles.contains(file.path!)) {
              _selectedFiles.add(file.path!);
            }
          }
        });
        widget.onChanged?.call(_selectedFiles);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to pick file: $e')),
        );
      }
    }
  }

  void _removeFile(int index) {
    setState(() {
      _selectedFiles.removeAt(index);
    });
    widget.onChanged?.call(_selectedFiles);
  }

  String _getFileName(String path) {
    return path.split(RegExp(r'[/\\]')).last;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final inputTheme = theme.inputDecorationTheme;
    final semantic = theme.extension<AppSemanticColors>();
    final border = semantic?.border ?? colorScheme.outline;
    final hintColor = inputTheme.hintStyle?.color ?? colorScheme.onSurface.withValues(alpha: 0.5);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.label != null) ...[
          Text(
            widget.label!.toUpperCase(),
            style: theme.textTheme.labelSmall ??
                const TextStyle(
                  fontFamily: kFontFamily,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.8,
                ),
          ),
          const SizedBox(height: 6),
        ],
        InkWell(
          onTap: widget.enabled ? _pickFiles : null,
          borderRadius: BorderRadius.circular(kRadius),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: inputTheme.fillColor ?? theme.cardTheme.color,
              borderRadius: BorderRadius.circular(kRadius),
              border: Border.all(
                color: border,
                width: 1,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.attach_file,
                  color: colorScheme.primary,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _selectedFiles.isEmpty
                        ? (widget.placeholder ?? widget.hint ?? 'Tap to select files')
                        : '${_selectedFiles.length} file(s) selected',
                    style: TextStyle(
                      fontFamily: kFontFamily,
                      color: _selectedFiles.isEmpty ? hintColor : colorScheme.onSurface,
                      fontSize: 13,
                    ),
                  ),
                ),
                Icon(
                  Icons.cloud_upload_outlined,
                  color: colorScheme.primary,
                  size: 18,
                ),
              ],
            ),
          ),
        ),
        if (_selectedFiles.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: List.generate(_selectedFiles.length, (index) {
              final filePath = _selectedFiles[index];
              final fileName = _getFileName(filePath);

              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: theme.cardTheme.color,
                  borderRadius: BorderRadius.circular(kRadius),
                  border: Border.all(
                    color: border,
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.insert_drive_file, size: 14, color: colorScheme.primary),
                    const SizedBox(width: 6),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 160),
                      child: Text(
                        fileName,
                        style: theme.textTheme.bodySmall ??
                            TextStyle(fontFamily: kFontFamily, fontSize: 11, color: colorScheme.onSurface),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (widget.enabled) ...[
                      const SizedBox(width: 4),
                      InkWell(
                        onTap: () => _removeFile(index),
                        child: Icon(Icons.close, size: 14, color: hintColor),
                      ),
                    ],
                  ],
                ),
              );
            }),
          ),
        ],
      ],
    );
  }
}

