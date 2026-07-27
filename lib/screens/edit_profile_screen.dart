// lib/screens/edit_profile_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:typed_data';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final cloudName = "dg4eabcip";
  final uploadPreset = "flutter_upload";

  String get cloudinaryURL =>
      "https://api.cloudinary.com/v1_1/$cloudName/image/upload";

  String? imageUrl;
  bool uploadingImage = false;
  Uint8List? pickedImageBytes;

  Future<void> pickProfileImage() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: false,
      withData: true,
    );

    if (result == null) return;

    pickedImageBytes = result.files.single.bytes;
    setState(() {});

    await uploadToCloudinary(pickedImageBytes!);
  }

  Future<void> uploadToCloudinary(Uint8List fileBytes) async {
    try {
      setState(() => uploadingImage = true);

      final req = http.MultipartRequest("POST", Uri.parse(cloudinaryURL));
      req.fields["upload_preset"] = uploadPreset;

      req.files.add(
        http.MultipartFile.fromBytes(
          "file",
          fileBytes,
          filename: "profile_${DateTime.now().millisecondsSinceEpoch}.jpg",
        ),
      );

      final response = await req.send();
      final body = await response.stream.bytesToString();
      final jsonData = jsonDecode(body);

      if (response.statusCode == 200) {
        imageUrl = jsonData["secure_url"];
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Profile image updated"),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        throw "Upload failed";
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Image upload error: $e")));
    } finally {
      setState(() => uploadingImage = false);
    }
  }

  final _formKey = GlobalKey<FormState>();

  final name = TextEditingController();
  final phone = TextEditingController();
  final city = TextEditingController();
  final country = TextEditingController();

  String selectedGender = "Male";
  DateTime? pickedDob;
  final dobController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().appUser;
    imageUrl = user?.imageUrl;

    name.text = user?.name ?? "";
    phone.text = user?.phone ?? "";
    city.text = user?.city ?? "";
    country.text = user?.country ?? "";

    selectedGender = (user?.gender ?? "").isEmpty ? "" : user!.gender;

    if (user?.dob != null) {
      pickedDob = user!.dob;
      dobController.text = DateFormat("yyyy-MM-dd").format(user.dob!);
    }
  }

  void removeProfileImage() {
    setState(() {
      imageUrl = "";
      pickedImageBytes = null;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Profile image removed"),
        backgroundColor: Colors.red,
      ),
    );
  }

  bool isValidPakPhone(String number) {
    final regex = RegExp(r'^03[0-9]{9}$');
    return regex.hasMatch(number);
  }

  Future<void> pickDob() async {
    final now = DateTime.now();
    final initialPick = pickedDob ?? DateTime(now.year - 20);

    final d = await showDatePicker(
      context: context,
      initialDate: initialPick,
      firstDate: DateTime(1950),
      lastDate: now,
    );

    if (d != null) {
      pickedDob = d;
      dobController.text = DateFormat("yyyy-MM-dd").format(d);
      setState(() {});
    }
  }

  Widget box(Widget child) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black12.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text("Edit Profile"),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),

      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // ---------------- PROFILE IMAGE SECTION ------------------
            Padding(
              padding: const EdgeInsets.only(top: 10, bottom: 20),
              child: Column(
                children: [
                  GestureDetector(
                    onTap: () {
                      if ((pickedImageBytes != null) ||
                          (imageUrl != null && imageUrl!.isNotEmpty)) {
                        showDialog(
                          context: context,
                          builder: (_) {
                            return GestureDetector(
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
                            );
                          },
                        );
                      }
                    },
                    child: CircleAvatar(
                      radius: 75,
                      backgroundColor: Colors.grey.shade200,
                      backgroundImage: pickedImageBytes != null
                          ? MemoryImage(pickedImageBytes!)
                          : (imageUrl != null && imageUrl!.isNotEmpty
                                ? NetworkImage(imageUrl!)
                                : null),
                      child:
                          (pickedImageBytes == null &&
                              (imageUrl == null || imageUrl!.isEmpty))
                          ? const Icon(
                              Icons.person,
                              size: 60,
                              color: Colors.grey,
                            )
                          : null,
                    ),
                  ),

                  const SizedBox(height: 14),

                  ElevatedButton.icon(
                    onPressed: pickProfileImage,
                    icon: const Icon(Icons.camera_alt, size: 20),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue.shade600,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    label: Text(
                      (pickedImageBytes == null && (imageUrl == null || imageUrl!.isEmpty))
                          ? "Upload Photo"
                          : "Change Photo",
                    ),
                  ),

                  const SizedBox(height: 8),

                  if ((imageUrl != null && imageUrl!.isNotEmpty) ||
                      pickedImageBytes != null)
                    TextButton.icon(
                      onPressed: removeProfileImage,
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
                ],
              ),
            ),

            box(
              TextFormField(
                controller: name,
                decoration: const InputDecoration(
                  labelText: "Full Name",
                  border: InputBorder.none,
                ),
                validator: (v) {
                  final text = v?.trim() ?? "";

                  if (text.isEmpty) return "Full name is required";
                  if (text.length < 3) return "Minimum 3 characters";
                  if (text.length > 25) return "Maximum 25 characters allowed";

                  if (!RegExp(r'^[A-Za-z ]+$').hasMatch(text)) {
                    return "Only letters allowed";
                  }

                  return null;
                },
              ),
            ),

            SizedBox(height: 14),

            // EMAIL (READ ONLY)
            box(
              TextFormField(
                initialValue: auth.appUser?.email ?? "",
                readOnly: true,
                decoration: const InputDecoration(
                  labelText: "Email",
                  border: InputBorder.none,
                ),
              ),
            ),

            const SizedBox(height: 14),

            // PHONE
            box(
              TextFormField(
                controller: phone,
                decoration: const InputDecoration(
                  labelText: "Phone (03xxxxxxxxx)",
                  border: InputBorder.none,
                ),
                keyboardType: TextInputType.phone,
                inputFormatters: [
                  LengthLimitingTextInputFormatter(11),
                  FilteringTextInputFormatter.digitsOnly,
                ],
                validator: (v) {
                  if (v == null || v.isEmpty) return "Required field";
                  if (!isValidPakPhone(v)) {
                    return "Enter valid Pakistani number";
                  }
                  return null;
                },
              ),
            ),

            const SizedBox(height: 14),

            // GENDER DROPDOWN
            box(
              DropdownButtonFormField<String>(
                value: selectedGender.isEmpty ? null : selectedGender,
                items: const [
                  DropdownMenuItem(value: "", child: Text("Select Gender")),
                  DropdownMenuItem(value: "Male", child: Text("Male")),
                  DropdownMenuItem(value: "Female", child: Text("Female")),
                  DropdownMenuItem(value: "Other", child: Text("Other")),
                ],
                onChanged: (v) {
                  setState(() => selectedGender = v ?? "");
                },
                decoration: const InputDecoration(
                  labelText: "Gender",
                  hintText: "Select Gender",
                  border: InputBorder.none,
                ),
                validator: (v) {
                  if (selectedGender.isEmpty) return "Please select gender";
                  return null;
                },
              ),
            ),

            const SizedBox(height: 14),

            // DOB PICKER
            box(
              TextFormField(
                controller: dobController,
                readOnly: true,
                decoration: const InputDecoration(
                  labelText: "Date of Birth",
                  border: InputBorder.none,
                ),
                onTap: pickDob,
                validator: (v) {
                  if (v == null || v.isEmpty) {
                    return "Select your date of birth";
                  }
                  return null;
                },
              ),
            ),

            const SizedBox(height: 14),

            // CITY
            box(
              TextFormField(
                controller: city,
                decoration: const InputDecoration(
                  labelText: "City",
                  border: InputBorder.none,
                ),
                validator: (v) {
                  final text = v?.trim() ?? "";

                  if (text.isEmpty) return "City is required";
                  if (text.length < 3) return "Minimum 3 characters";
                  if (text.length > 40) return "Maximum 40 characters allowed";

                  if (!RegExp(r'^[A-Za-z ]+$').hasMatch(text)) {
                    return "Only letters allowed";
                  }

                  return null;
                },
              ),
            ),

            const SizedBox(height: 14),

            // COUNTRY
            box(
              DropdownButtonFormField<String>(
                value: "Pakistan",
                items: const [
                  DropdownMenuItem(value: "Pakistan", child: Text("Pakistan")),
                ],
                onChanged: (v) {
                  country.text = v ?? "Pakistan";
                },
                decoration: const InputDecoration(
                  labelText: "Country",
                  border: InputBorder.none,
                ),
              ),
            ),

            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                onPressed: () async {
                  if (!_formKey.currentState!.validate()) return;

                  await auth.updateProfile({
                    "name": name.text.trim(),
                    "phone": phone.text.trim(),
                    "gender": selectedGender,
                    "city": city.text.trim(),
                    "country": "Pakistan", // Restricted to Pakistan
                    "dob": pickedDob,
                    "imageUrl": imageUrl,
                  });

                  if (mounted) Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(
                    0xffdbeafe,
                  ), 
                  foregroundColor: Colors.black87,
                  elevation: 4, 
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  "Save Changes",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
