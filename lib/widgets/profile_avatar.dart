import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A profile photo saved locally for the current prototype.
/// Later, the same UI can be connected to Firebase Storage.
class ProfileAvatar extends StatefulWidget {
  final String role;
  final double radius;
  final bool editable;

  const ProfileAvatar({
    super.key,
    required this.role,
    this.radius = 40,
    this.editable = false,
  });

  @override
  State<ProfileAvatar> createState() => _ProfileAvatarState();
}

class _ProfileAvatarState extends State<ProfileAvatar> {
  String? _photo;
  bool _loading = true;
  String get _key => 'consortium_profile_photo_${widget.role.toLowerCase()}';

  @override
  void initState() {
    super.initState();
    _loadPhoto();
  }

  Future<void> _loadPhoto() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _photo = prefs.getString(_key);
      _loading = false;
    });
  }

  Future<void> _choosePhoto() async {
    try {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 75,
        maxWidth: 512,
        maxHeight: 512,
      );
      if (image == null) return;
      final bytes = await image.readAsBytes();
      final encoded = base64Encode(bytes);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, encoded);
      if (!mounted) return;
      setState(() => _photo = encoded);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile picture updated on this device.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not select picture: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final avatar = CircleAvatar(
      radius: widget.radius,
      backgroundColor: Colors.white,
      backgroundImage: _photo == null
          ? null
          : MemoryImage(base64Decode(_photo!)),
      child: _loading
          ? SizedBox(
              width: widget.radius * .55,
              height: widget.radius * .55,
              child: const CircularProgressIndicator(strokeWidth: 2),
            )
          : _photo == null
          ? Icon(
              Icons.person_rounded,
              color: const Color(0xFF142B52),
              size: widget.radius * 1.1,
            )
          : null,
    );

    if (!widget.editable) return avatar;
    return GestureDetector(
      onTap: _choosePhoto,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          avatar,
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              padding: const EdgeInsets.all(5),
              decoration: const BoxDecoration(
                color: Color(0xFF142B52),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.camera_alt,
                color: Colors.white,
                size: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
