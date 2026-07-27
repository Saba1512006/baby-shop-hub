import 'dart:convert';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../change_password_screen.dart';

class AdminProfileScreen extends StatefulWidget {
  const AdminProfileScreen({super.key});

  @override
  State<AdminProfileScreen> createState() => _AdminProfileScreenState();
}

class _AdminProfileScreenState extends State<AdminProfileScreen> {
  final cloudName = "dg4eabcip";
  final uploadPreset = "flutter_upload";

  bool uploadingImage = false;
  Uint8List? pickedImageBytes;
  String? imageUrl;

  String get cloudinaryURL =>
      "https://api.cloudinary.com/v1_1/$cloudName/image/upload";

  // ----------------------------------------------------------------
  // PICK IMAGE
  // ----------------------------------------------------------------
  Future<void> pickImage() async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: false,
      withData: true,
    );

    if (res == null) return;

    pickedImageBytes = res.files.single.bytes;
    setState(() {});

    await uploadToCloudinary(pickedImageBytes!);
  }

  // ----------------------------------------------------------------
  // UPLOAD TO CLOUDINARY
  // ----------------------------------------------------------------
  Future<void> uploadToCloudinary(Uint8List bytes) async {
    try {
      setState(() => uploadingImage = true);

      final req = http.MultipartRequest("POST", Uri.parse(cloudinaryURL));
      req.fields["upload_preset"] = uploadPreset;

      req.files.add(
        http.MultipartFile.fromBytes(
          "file",
          bytes,
          filename: "admin_${DateTime.now().millisecondsSinceEpoch}.jpg",
        ),
      );

      final streamed = await req.send();
      final body = await streamed.stream.bytesToString();
      final data = jsonDecode(body);

      if (streamed.statusCode == 200) {
        imageUrl = data["secure_url"];

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Admin photo updated"),
            backgroundColor: Colors.green,
          ),
        );

        await context.read<AuthProvider>().updateProfile({
          "imageUrl": imageUrl,
        });

        setState(() {});
      } else {
        throw "Upload failed";
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Image upload error: $e")),
      );
    } finally {
      setState(() => uploadingImage = false);
    }
  }

  // ----------------------------------------------------------------
  // REMOVE IMAGE
  // ----------------------------------------------------------------
  Future<void> removeImage() async {
    pickedImageBytes = null;
    imageUrl = "";

    await context.read<AuthProvider>().updateProfile({
      "imageUrl": "",
    });

    setState(() {});

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Admin photo removed"),
        backgroundColor: Colors.red,
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().appUser;
    imageUrl = user?.imageUrl;
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.appUser;

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text("No admin data found")),
      );
    }

    final primary = const Color(0xFF3A86FF);

    return Scaffold(
      backgroundColor: const Color(0xFFF7FAFF),

      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        title: const Text("Admin Profile", style: TextStyle(color: Colors.black)),
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.black),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // ----------------------------------------------------
            // PROFILE IMAGE WITH PREVIEW
            // ----------------------------------------------------
            GestureDetector(
              onTap: () {
                if (pickedImageBytes != null ||
                    (imageUrl != null && imageUrl!.isNotEmpty)) {
                  showDialog(
                    context: context,
                    builder: (_) => GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        color: Colors.black.withOpacity(0.9),
                        alignment: Alignment.center,
                        child: InteractiveViewer(
                          child: pickedImageBytes != null
                              ? Image.memory(pickedImageBytes!)
                              : Image.network(imageUrl!),
                        ),
                      ),
                    ),
                  );
                }
              },
              child: CircleAvatar(
                radius: 70,
                backgroundColor: primary.withOpacity(0.15),
                backgroundImage: pickedImageBytes != null
                    ? MemoryImage(pickedImageBytes!)
                    : (imageUrl != null && imageUrl!.isNotEmpty
                        ? NetworkImage(imageUrl!)
                        : null),
                child: (pickedImageBytes == null &&
                        (imageUrl == null || imageUrl!.isEmpty))
                    ? Icon(Icons.person, size: 60, color: primary)
                    : null,
              ),
            ),

            const SizedBox(height: 14),

            // CHANGE PHOTO BUTTON
            ElevatedButton.icon(
              onPressed: pickImage,
              icon: const Icon(Icons.camera_alt, size: 20),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue.shade600,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              label: const Text("Change Photo"),
            ),

            const SizedBox(height: 8),

            if ((imageUrl != null && imageUrl!.isNotEmpty) ||
                pickedImageBytes != null)
              TextButton.icon(
                onPressed: removeImage,
                icon: const Icon(Icons.delete_outline, color: Colors.red),
                label: const Text(
                  "Remove Photo",
                  style: TextStyle(color: Colors.red),
                ),
              ),

            if (uploadingImage)
              const Padding(
                padding: EdgeInsets.only(top: 10),
                child: CircularProgressIndicator(),
              ),

            const SizedBox(height: 20),

            // ----------------------------------------------------
            // USER DETAILS
            // ----------------------------------------------------
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 8,
                    offset: Offset(0, 3),
                  )
                ],
              ),
              child: Column(
                children: [
                  _infoTile(Icons.person, "Name", user.name),
                  _divider(),
                  _infoTile(Icons.email_outlined, "Email (Locked)", user.email),
                  _divider(),
                  _infoTile(Icons.verified_user, "Role", "Admin"),
                  _divider(),
                  _infoTile(Icons.calendar_month, "Joined",
                      user.createdAt.toString()),
                ],
              ),
            ),

            const SizedBox(height: 30),

            // ----------------------------------------------------
            // CHANGE PASSWORD BUTTON
            // ----------------------------------------------------
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.orange.shade700,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ChangePasswordScreen(),
                    ),
                  );
                },
                child: const Text(
                  "Change Password",
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ),

            const SizedBox(height: 20),

            // ----------------------------------------------------
            // LOGOUT BUTTON
            // ----------------------------------------------------
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.red.shade500,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () async {
                  await auth.logout();
                  if (context.mounted) {
                    Navigator.pushNamedAndRemoveUntil(
                      context,
                      '/home',
                      (route) => false,
                    );
                  }
                },
                child: const Text(
                  "Logout",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _infoTile(IconData icon, String title, String value) {
    return Row(
      children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: Colors.blue.withOpacity(0.08),
          child: Icon(icon, color: Colors.blue, size: 20),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  )),
              const SizedBox(height: 4),
              Text(
                value,
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _divider() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Container(
        height: 1,
        color: Colors.grey.shade300,
      ),
    );
  }
}
