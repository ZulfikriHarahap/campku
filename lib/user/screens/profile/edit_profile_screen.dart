import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:campku/shared/widgets/curved_layout.dart';

import 'package:campku/shared/theme/app_theme.dart';
import 'package:campku/shared/widgets/photo_permission.dart';
import 'package:campku/shared/services/auth_service.dart';
import 'package:campku/shared/widgets/user_avatar.dart';

/// Form untuk mengubah nama dan foto profil akun yang sedang masuk.
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  Uint8List? _photo;
  bool _photoChanged = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: AuthService.currentUser?.name);
    _photo = AuthService.currentUser?.photoBytes;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;
    FocusScope.of(context).unfocus();

    setState(() => _saving = true);
    final error = await AuthService.updateProfile(
      name: _name.text,
      photo: _photoChanged ? _photo : null,
      removePhoto: _photoChanged && _photo == null,
    );
    if (!mounted) return;
    if (error != null) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    Navigator.pop(context, true);
  }

  Future<void> _pickPhoto() async {
    final messenger = ScaffoldMessenger.of(context);
    if (!await askPhotoPermission(context)) return;
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 80,
      );
      if (file == null) return; // dibatalkan
      final bytes = await file.readAsBytes();
      if (bytes.length > kMaxAvatarBytes) {
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(
            content: Text('Ukuran foto terlalu besar (maks. 300 KB). Pilih foto lain.'),
          ));
        return;
      }
      if (!mounted) return;
      setState(() {
        _photo = bytes;
        _photoChanged = true;
      });
    } catch (e) {
      debugPrint('EditProfileScreen._pickPhoto: $e');
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(
          content: Text('Gagal membuka galeri. Coba lagi.'),
        ));
    }
  }

  void _removePhoto() => setState(() {
        _photo = null;
        _photoChanged = true;
      });

  @override
  Widget build(BuildContext context) {
    final user = AuthService.currentUser;
    return Scaffold(
      body: SafeArea(
        top: false,
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: CurvedListView(
title: 'Edit profil',
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: [
              Center(
                child: Semantics(
                  button: true,
                  label: 'Ganti foto profil',
                  child: GestureDetector(
                    onTap: _saving ? null : _pickPhoto,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        UserAvatar(
                          photo: _photo,
                          initial: user?.initial ?? '?',
                          radius: 48,
                          fontSize: 38,
                        ),
                        const Positioned(
                          right: -2,
                          bottom: -2,
                          child: CircleAvatar(
                            radius: 16,
                            backgroundColor: kPrimary,
                            child: Icon(Icons.camera_alt_outlined,
                                size: 16, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.center,
                children: [
                  TextButton.icon(
                    onPressed: _saving ? null : _pickPhoto,
                    icon: const Icon(Icons.photo_library_outlined, size: 18),
                    label: Text(_photo == null ? 'Pilih foto' : 'Ganti foto'),
                  ),
                  if (_photo != null)
                    TextButton(
                      onPressed: _saving ? null : _removePhoto,
                      child: const Text('Hapus foto'),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _name,
                decoration: fieldDecoration(
                  label: 'Nama',
                  icon: Icons.person_outline,
                ),
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _save(),
                validator: (v) {
                  final t = (v ?? '').trim();
                  if (t.isEmpty) return 'Nama wajib diisi';
                  if (t.length < 3) return 'Nama minimal 3 karakter';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                initialValue: user?.email,
                enabled: false,
                decoration: fieldDecoration(
                  label: 'Email',
                  icon: Icons.mail_outline,
                  helper: 'Email tidak bisa diubah.',
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(_saving ? 'Menyimpan...' : 'Simpan perubahan'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
