
import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/profile_service.dart';

class EditProfilePage extends StatefulWidget {
  final ProfileData profile;

  const EditProfilePage({
    super.key,
    required this.profile,
  });

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _usernameController;
  late final TextEditingController _phoneController;

  final _nameFocusNode = FocusNode();
  final _usernameFocusNode = FocusNode();
  final _phoneFocusNode = FocusNode();

  bool _loading = false;

  static const _navy = Color(0xFF0B1F3A);
  static const _blue = Color(0xFF2459E8);
  static const _bg = Color(0xFFF5F7FA);
  static const _muted = Color(0xFF64748B);
  static const _black = Color(0xFF111827);

    void _clearOnFocus(
    FocusNode focusNode,
    TextEditingController controller,
    String originalValue,
  ) {
    focusNode.addListener(() {
      if (focusNode.hasFocus) {
        if (controller.text == originalValue) {
          controller.clear();
        }
      } else {
        if (controller.text.trim().isEmpty) {
          controller.text = originalValue;
        }
      }
    });
  }

  @override
  void initState() {
    super.initState();

    _nameController = TextEditingController(
      text: widget.profile.name,
    );

    _usernameController = TextEditingController(
      text: widget.profile.username,
    );

    _phoneController = TextEditingController(
  text: widget.profile.phone,
);

  _nameController.addListener(_onChanged);
  _usernameController.addListener(_onChanged);
  _phoneController.addListener(_onChanged);

  _clearOnFocus(
    _nameFocusNode,
    _nameController,
    widget.profile.name,
  );

  _clearOnFocus(
    _usernameFocusNode,
    _usernameController,
    widget.profile.username,
  );

  _clearOnFocus(
    _phoneFocusNode,
    _phoneController,
    widget.profile.phone,
  );
  }

void _onChanged() {
  if (mounted) setState(() {});
}

 @override
void dispose() {
  _nameFocusNode.dispose();
  _usernameFocusNode.dispose();
  _phoneFocusNode.dispose();

  _nameController.dispose();
  _usernameController.dispose();
  _phoneController.dispose();

  super.dispose();
}

  bool _changed(TextEditingController controller, String original) {
  final value = controller.text.trim();

    return value.isNotEmpty && value != original.trim();
  }

  bool get _hasChanges =>
      _changed(_nameController, widget.profile.name) ||
      _changed(_usernameController, widget.profile.username) ||
      _changed(_phoneController, widget.profile.phone);

  TextStyle _fieldStyle(bool changed) {
    return TextStyle(
      color: changed ? _black : _muted,
      fontWeight: changed ? FontWeight.w600 : FontWeight.normal,
      fontSize: 14,
    );
  }

  InputDecoration _decoration(
    String label,
    IconData icon, {
    bool changed = false,
    bool readOnly = false,
  }) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: _blue),

      suffixIcon: changed
          ? const Icon(
              Icons.edit_rounded,
              color: _blue,
              size: 19,
            )
          : null,

      helperText: readOnly
          ? 'Email akun tidak dapat diubah di sini'
          : changed
              ? 'Belum disimpan'
              : 'Data saat ini',

      helperStyle: TextStyle(
        color: changed ? _blue : _muted,
        fontSize: 10.5,
      ),

      filled: true,
      fillColor: readOnly
          ? const Color(0xFFE9EDF3)
          : changed
              ? const Color(0xFFEFF6FF)
              : Colors.white,

      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
      ),

      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: changed
              ? const Color(0xFF93C5FD)
              : const Color(0xFFE2E8F0),
        ),
      ),

      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: _blue,
          width: 1.5,
        ),
      ),
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));

    if (parts.isEmpty || parts.first.isEmpty) return '?';

    return parts
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();
  }

  Future<void> _saveProfile() async {
  if (_loading || !_hasChanges) return;

  FocusScope.of(context).unfocus();

  if (_nameController.text.trim().isEmpty) {
    _nameController.text = widget.profile.name;
  }

  if (_usernameController.text.trim().isEmpty) {
    _usernameController.text = widget.profile.username;
  }

  if (_phoneController.text.trim().isEmpty) {
    _phoneController.text = widget.profile.phone;
  }

  if (!_formKey.currentState!.validate()) return;

  setState(() => _loading = true);

    try {
      await ProfileService.updateProfile(
        fullName: _nameController.text,
        username: _usernameController.text,
        phone: _phoneController.text,
      );

      if (!mounted) return;

      Navigator.pop(context, true);

    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AuthService.friendlyError(e)),
          behavior: SnackBarBehavior.floating,
        ),
      );

    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,

      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: _navy,
        centerTitle: true,
        title: const Text(
          'Akun Saya',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),

      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),

            child: Form(
              key: _formKey,

              child: ListView(
                padding: const EdgeInsets.all(20),

                children: [

                  Center(
                    child: Container(
                      width: 80,
                      height: 80,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(25),
                        gradient: const LinearGradient(
                          colors: [_navy, _blue],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),

                      child: ValueListenableBuilder<TextEditingValue>(
                        valueListenable: _nameController,
                        builder: (context, value, child) {
                          final name = value.text.trim().isEmpty
                              ? widget.profile.name
                              : value.text.trim();

                          return Text(
                            _initials(name),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                            ),
                          );
                        },
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _nameController,
                    builder: (context, value, child) {
                      return Text(
                        value.text.trim().isEmpty
                            ? widget.profile.name
                            : value.text.trim(),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: _navy,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 10),

                  const Text(
                    'Ubah informasi akunmu di bawah ini.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _muted,
                      fontSize: 12,
                    ),
                  ),

                  const SizedBox(height: 28),

                  // NAMA LENGKAP
                  TextFormField(
                    controller: _nameController,
                    focusNode: _nameFocusNode,
                    enabled: !_loading,
                    style: _fieldStyle(
                      _changed(_nameController, widget.profile.name),
                    ),
                    decoration: _decoration(
                      'Nama lengkap',
                      Icons.person_outline,
                      changed: _changed(
                        _nameController,
                        widget.profile.name,
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Nama lengkap wajib diisi';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 20),

                  // USERNAME
                  TextFormField(
                    controller: _usernameController,
                    focusNode: _usernameFocusNode,
                    enabled: !_loading,
                    textCapitalization: TextCapitalization.none,
                    autocorrect: false,
                    style: _fieldStyle(
                      _changed(
                        _usernameController,
                        widget.profile.username,
                      ),
                    ),
                    decoration: _decoration(
                      'Username',
                      Icons.alternate_email,
                      changed: _changed(
                        _usernameController,
                        widget.profile.username,
                      ),
                    ),
                    validator: (value) {
                      final username = (value ?? '').trim();

                      if (username.isEmpty) {
                        return 'Username wajib diisi';
                      }

                      if (username.length < 4) {
                        return 'Username minimal 4 karakter';
                      }

                      if (!RegExp(r'^[a-zA-Z0-9_.]+$')
                          .hasMatch(username)) {
                        return 'Hanya huruf, angka, titik, dan underscore';
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: 20),

                  // EMAIL
                  TextFormField(
                    initialValue: widget.profile.email,
                    readOnly: true,
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 14,
                    ),
                    decoration: _decoration(
                      'Email',
                      Icons.email_outlined,
                      readOnly: true,
                    ),
                  ),

                  const SizedBox(height: 20),

                  // NOMOR TELEPON
                  TextFormField(
                    controller: _phoneController,
                    focusNode: _phoneFocusNode,
                    enabled: !_loading,
                    keyboardType: TextInputType.phone,
                    style: _fieldStyle(
                      _changed(
                        _phoneController,
                        widget.profile.phone,
                      ),
                    ),
                    decoration: _decoration(
                      'Nomor telepon',
                      Icons.phone_outlined,
                      changed: _changed(
                        _phoneController,
                        widget.profile.phone,
                      ),
                    ),
                    validator: (value) {
                      final phone = (value ?? '')
                          .trim()
                          .replaceAll(RegExp(r'[\s-]'), '');

                      if (phone.isEmpty) {
                        return 'Nomor telepon wajib diisi';
                      }

                      if (!RegExp(r'^\+?[0-9]+$')
                          .hasMatch(phone)) {
                        return 'Nomor telepon tidak valid';
                      }

                      final normalized =
                          AuthService.normalizePhone(phone);

                      final digitCount = normalized
                          .replaceAll('+', '')
                          .length;

                      if (digitCount < 10 || digitCount > 15) {
                        return 'Nomor telepon harus 10–15 digit';
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: 30),

                  FilledButton(
                    onPressed: _loading || !_hasChanges
                        ? null
                        : _saveProfile,

                    style: FilledButton.styleFrom(
                      backgroundColor: _blue,
                      disabledBackgroundColor: const Color(0xFFCBD5E1),
                      minimumSize: const Size(double.infinity, 50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),

                    child: Text(
                      _loading
                          ? 'Menyimpan...'
                          : _hasChanges
                              ? 'Simpan Perubahan'
                              : 'Belum Ada Perubahan',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),

                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}