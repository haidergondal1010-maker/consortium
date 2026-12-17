import 'package:consortium/core/widgets/popup.dart';

import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

/// Profile pictures are stored on the user's Firestore profile so they follow
/// the account across devices without requiring Firebase Storage.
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
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadPhoto();
  }

  Future<void> _loadPhoto() async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) {
        if (mounted)
        {
          setState(() => _loading = false);
        }
        return;
      }
      final profile = await FirebaseFirestore.instance
          .collection('Users')
          .doc(uid)
          .get();
      if (!mounted)
      {
        return;
      }
      setState(() {
        _photo = profile.data()?['photoBase64']?.toString();
        _loading = false;
      });
    } catch (_) {
      if (mounted)
      {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _choosePhoto() async {
    if (_saving)
    {
      return;
    }
    try {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 55,
        maxWidth: 256,
        maxHeight: 256,
      );
      if (image == null)
      {
        return;
      }
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) {
        throw StateError('Sign in to update your profile picture.');
      }

      final encoded = base64Encode(await image.readAsBytes());
      if (encoded.length > 700000) {
        throw StateError(
          'The selected image is too large. Choose a smaller picture.',
        );
      }
      setState(() => _saving = true);
      await FirebaseFirestore.instance.collection('Users').doc(uid).update({
        'photoBase64': encoded,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (!mounted)
      {
        return;
      }
      setState(() => _photo = encoded);
      showPopup(
        context,
        const SnackBar(
          content: Text('Profile picture synced to your account.'),
        ),
      );
    } catch (error) {
      if (!mounted)
      {
        return;
      }
      showPopup(
        context,
        SnackBar(content: Text('Could not update profile picture: $error')),
      );
    } finally {
      if (mounted)
      {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final avatar = CircleAvatar(
      radius: widget.radius,
      backgroundColor: Colors.white,
      backgroundImage: _photo == null || _photo!.isEmpty
          ? null
          : MemoryImage(base64Decode(_photo!)),
      child: _loading || _saving
          ? SizedBox(
              width: widget.radius * .55,
              height: widget.radius * .55,
              child: const CircularProgressIndicator(strokeWidth: 2),
            )
          : _photo == null || _photo!.isEmpty
          ? Icon(
              Icons.person_rounded,
              color: const Color(0xFF142B52),
              size: widget.radius * 1.1,
            )
          : null,
    );

    if (!widget.editable)
    {
      return avatar;
    }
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
