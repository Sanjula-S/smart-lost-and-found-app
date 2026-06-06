import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'dart:io';
import '../services/api_service.dart';

class PostItemScreen extends StatefulWidget {
  const PostItemScreen({super.key});
  @override
  State<PostItemScreen> createState() => _PostItemScreenState();
}

class _PostItemScreenState extends State<PostItemScreen> {
  final _nameCtrl     = TextEditingController();
  final _descCtrl     = TextEditingController();
  final _locationCtrl = TextEditingController();
  String     _type    = 'lost';
  bool       _loading = false;
  XFile?     _pickedFile;
  Uint8List? _webBytes;

  Future<void> _pickImage() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery, imageQuality: 80);
    if (picked != null) {
      if (kIsWeb) {
        final bytes = await picked.readAsBytes();
        setState(() { _pickedFile = picked; _webBytes = bytes; });
      } else {
        setState(() => _pickedFile = picked);
      }
    }
  }

  Future<String?> _uploadImage() async {
    if (_pickedFile == null) return null;
    try {
      return await context.read<ApiService>()
        .uploadImage(_pickedFile!.path, _pickedFile!.name);
    } catch (_) { return null; }
  }

  Future<void> _submit() async {
    if (_nameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter an item name')));
      return;
    }
    setState(() => _loading = true);
    try {
      final api      = context.read<ApiService>();
      final imageUrl = await _uploadImage();
      final result   = await api.postItem({
        'name':        _nameCtrl.text.trim(),
        'description': _descCtrl.text.trim(),
        'type':        _type,
        'location':    _locationCtrl.text.trim(),
        'date': DateTime.now().toIso8601String().split('T')[0],
        'image_url':   imageUrl,
      });
      final matchCount = (result['matches'] as List).length;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(matchCount > 0
            ? '🎉 Posted! $matchCount match(es) found!'
            : '✅ Posted! We\'ll notify you when a match is found.'),
          backgroundColor: matchCount > 0
            ? const Color(0xFF1D9E75) : null,
          duration: const Duration(seconds: 3),
        ));
        _nameCtrl.clear();
        _descCtrl.clear();
        _locationCtrl.clear();
        setState(() {
          _type = 'lost';
          _pickedFile = null;
          _webBytes = null;
        });
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'),
          backgroundColor: Colors.red));
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF1D9E75),
                  const Color(0xFF1D9E75).withOpacity(0.7)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.campaign_outlined,
                  color: Colors.white, size: 32),
                SizedBox(height: 8),
                Text('Post an Item',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700)),
                Text('Help reunite lost items with their owners',
                  style: TextStyle(
                    color: Colors.white70, fontSize: 13)),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Lost / Found toggle
          Container(
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.all(4),
            child: Row(children: [
              Expanded(child: _typeButton('lost', '🔍 I Lost Something',
                Colors.red)),
              Expanded(child: _typeButton('found', '✅ I Found Something',
                Colors.green)),
            ]),
          ),
          const SizedBox(height: 20),

          // Form fields
          _formField(_nameCtrl, 'Item name *',
            Icons.label_outline, false),
          const SizedBox(height: 14),
          _formField(_descCtrl, 'Description',
            Icons.description_outlined, true),
          const SizedBox(height: 14),
          _formField(_locationCtrl, 'Location (e.g. Library Block B)',
            Icons.location_on_outlined, false),
          const SizedBox(height: 20),

          // Image picker
          GestureDetector(
            onTap: _pickImage,
            child: Container(
              height: 160,
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                border: Border.all(
                  color: _pickedFile != null
                    ? const Color(0xFF1D9E75)
                    : Colors.grey.shade300,
                  width: _pickedFile != null ? 2 : 1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: _pickedFile != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(11),
                    child: kIsWeb && _webBytes != null
                      ? Image.memory(_webBytes!,
                          fit: BoxFit.cover,
                          width: double.infinity)
                      : Image.file(File(_pickedFile!.path),
                          fit: BoxFit.cover,
                          width: double.infinity),
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_photo_alternate_outlined,
                        size: 48,
                        color: Colors.grey.shade400),
                      const SizedBox(height: 8),
                      Text('Add Photo',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade600)),
                      Text('Improves matching accuracy',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade400)),
                    ],
                  ),
            ),
          ),
          const SizedBox(height: 28),

          // Submit button
          ElevatedButton(
            onPressed: _loading ? null : _submit,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1D9E75),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
              elevation: 2,
            ),
            child: _loading
              ? const SizedBox(height: 22, width: 22,
                  child: CircularProgressIndicator(
                    color: Colors.white, strokeWidth: 2))
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.send_rounded),
                    const SizedBox(width: 8),
                    Text(
                      _type == 'lost'
                        ? 'Post Lost Item'
                        : 'Post Found Item',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600)),
                  ],
                ),
          ),
        ],
      ),
    );
  }

  Widget _typeButton(
      String value, String label, MaterialColor color) {
    final selected = _type == value;
    return GestureDetector(
      onTap: () => setState(() => _type = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: selected
            ? [BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 8, offset: const Offset(0, 2))]
            : [],
        ),
        child: Text(label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            fontWeight: selected
              ? FontWeight.w700 : FontWeight.w400,
            color: selected ? color : Colors.grey)),
      ),
    );
  }

  Widget _formField(TextEditingController ctrl,
      String label, IconData icon, bool multiline) {
    return TextField(
      controller: ctrl,
      maxLines: multiline ? 3 : 1,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: const Color(0xFF1D9E75)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: Color(0xFF1D9E75), width: 2)),
        filled: true,
        fillColor: Colors.grey.shade50,
      ),
    );
  }
}