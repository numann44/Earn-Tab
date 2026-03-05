import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../providers/auth_provider.dart';
import '../models/user.dart';
import '../config/cloudinary_config.dart';
import '../l10n/app_localizations.dart';
import '../data/constants/usa_locations.dart';
import '../widgets/dialogs/email_change_dialog.dart';
import '../widgets/dialogs/password_change_dialog.dart';
import '../widgets/dialogs/job_dialog.dart';
import '../widgets/profile/profile_form_widgets.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nicknameController;
  late TextEditingController _stateController;
  late TextEditingController _cityController;
  late TextEditingController _companyController;
  bool _isEditing = false;
  bool _isLoading = false;
  bool _isUploadingPhoto = false;
  
  String? _selectedState;
  String? _selectedCity;

  @override
  void initState() {
    super.initState();
    _nicknameController = TextEditingController();
    _stateController = TextEditingController();
    _cityController = TextEditingController();
    _companyController = TextEditingController();
    
    // Widget build olduktan sonra profil verilerini yükle
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadProfileData();
    });
  }
  
  void _loadProfileData() {
    final userProfile = context.read<AuthProvider>().userProfile;
    if (userProfile != null) {
      _nicknameController.text = userProfile.nickname;
      _stateController.text = userProfile.state ?? '';
      _cityController.text = userProfile.city ?? '';
      _companyController.text = userProfile.company ?? '';
      
      // Set dropdown values
      _selectedState = userProfile.state?.isNotEmpty == true ? userProfile.state : null;
      _selectedCity = userProfile.city?.isNotEmpty == true ? userProfile.city : null;
    }
  }

  @override
  void dispose() {
    _nicknameController.dispose();
    _stateController.dispose();
    _cityController.dispose();
    _companyController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    
    try {
      // Galeri'den resim seç
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 75,
      );
      
      if (image == null) return;
      
      setState(() {
        _isUploadingPhoto = true;
      });
      
      if (!mounted) return;
      
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final user = authProvider.user;
      
      if (user == null) {
        setState(() {
          _isUploadingPhoto = false;
        });
        return;
      }
      
      // Upload to Cloudinary
      try {
        // Check if Cloudinary is configured
        if (!CloudinaryConfig.isConfigured) {
          throw Exception('Cloudinary not configured');
        }
        
        // Read image file
        final File imageFile = File(image.path);
        
        // Create multipart request
        final request = http.MultipartRequest(
          'POST',
          Uri.parse(CloudinaryConfig.uploadUrl),
        );
        
        // Add upload preset
        request.fields['upload_preset'] = CloudinaryConfig.uploadPreset;
        request.fields['folder'] = 'earntab/profiles'; // Optional: organize in folders
        request.fields['public_id'] = 'profile_${user.uid}_${DateTime.now().millisecondsSinceEpoch}';
        
        // Add file
        request.files.add(
          await http.MultipartFile.fromPath(
            'file',
            imageFile.path,
          ),
        );
        
        // Send request
        final streamedResponse = await request.send();
        final response = await http.Response.fromStream(streamedResponse);
        
        if (response.statusCode == 200) {
          final responseData = json.decode(response.body);
          
          if (responseData['secure_url'] != null) {
            final photoUrl = responseData['secure_url'];
            debugPrint('Photo uploaded successfully to Cloudinary. URL: $photoUrl');
            
            // Update profile with new photo URL
            final success = await authProvider.updateProfilePhoto(photoUrl);
            
            setState(() {
              _isUploadingPhoto = false;
            });
            
            if (success) {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(AppLocalizations.of(context)!.profilePhotoUpdated)),
                );
              }
            } else {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(authProvider.error ?? AppLocalizations.of(context)!.failedToUpdateProfile),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            }
          } else {
            throw Exception('Cloudinary upload failed: ${responseData['error']?['message'] ?? 'Unknown error'}');
          }
        } else {
          throw Exception('HTTP ${response.statusCode}: ${response.reasonPhrase}');
        }
      } catch (e) {
        setState(() {
          _isUploadingPhoto = false;
        });
        
        if (mounted) {
          String errorMessage = AppLocalizations.of(context)!.failedToUploadPhoto;
          if (e.toString().contains('Cloudinary not configured')) {
            errorMessage = AppLocalizations.of(context)!.configureCloudinary;
          } else {
            errorMessage = '${AppLocalizations.of(context)!.uploadError}: ${e.toString()}';
          }
          
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorMessage),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
        debugPrint('Cloudinary upload error: $e');
      }
      }
    } catch (e) {
      setState(() {
        _isUploadingPhoto = false;
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${AppLocalizations.of(context)!.errorSelectingImage}: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
      debugPrint('Image picker error: $e');
    }
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final currentProfile = authProvider.userProfile!;
    
    final updatedProfile = currentProfile.copyWith(
      nickname: _nicknameController.text.trim(),
      state: _stateController.text.trim(),
      city: _cityController.text.trim(),
      company: _companyController.text.trim(),
      updatedAt: DateTime.now(),
    );

    final success = await authProvider.updateUserProfile(updatedProfile);

    setState(() {
      _isLoading = false;
      if (success) {
        _isEditing = false;
      }
    });

    if (success) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.profileUpdated)),
        );
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(authProvider.error ?? AppLocalizations.of(context)!.updateFailed),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showEmailChangeDialogWrapper() => showEmailChangeDialog(context);
  
  void _showPasswordChangeDialogWrapper() => showPasswordChangeDialog(context);
  
  void _showJobDialogWrapper({Job? job}) => showJobDialog(context, job: job, companyName: _companyController.text.trim());

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, _) {
        final user = authProvider.user;
        final userProfile = authProvider.userProfile;
        
        if (user == null || userProfile == null) {
          return const Center(child: CircularProgressIndicator());
        }
        
        // Profil verileri değiştiğinde controller'ları güncelle
        if (!_isEditing) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (_nicknameController.text != userProfile.nickname) {
              _nicknameController.text = userProfile.nickname;
            }
            if (_stateController.text != (userProfile.state ?? '')) {
              _stateController.text = userProfile.state ?? '';
            }
            if (_cityController.text != (userProfile.city ?? '')) {
              _cityController.text = userProfile.city ?? '';
            }
            if (_companyController.text != (userProfile.company ?? '')) {
              _companyController.text = userProfile.company ?? '';
            }
          });
        }

        return Container(
          color: Colors.white,
          child: Column(
            children: [
              // Header with gradient background
              Container(
                width: double.infinity,
                padding: const EdgeInsets.only(top: 40, bottom: 24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.blue[700]!,
                      Colors.blue[500]!,
                      Colors.blue[400]!,
                    ],
                    stops: const [0.0, 0.5, 1.0],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Color.fromRGBO(33, 150, 243, 0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Profile Picture and Name
                    Stack(
                      children: [
                        GestureDetector(
                          onTap: _isUploadingPhoto ? null : _pickImage,
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 3),
                              boxShadow: [
                                BoxShadow(
                                  color: Color.fromRGBO(0, 0, 0, 0.2),
                                  blurRadius: 8,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: CircleAvatar(
                              radius: 35,
                              backgroundColor: Colors.white,
                              backgroundImage: userProfile.photoUrl != null && userProfile.photoUrl!.isNotEmpty
                                  ? NetworkImage(userProfile.photoUrl!)
                                  : null,
                              child: userProfile.photoUrl == null || userProfile.photoUrl!.isEmpty
                                  ? Text(
                                      userProfile.nickname.isNotEmpty 
                                        ? userProfile.nickname[0].toUpperCase()
                                        : 'U',
                                      style: TextStyle(
                                        fontSize: 28,
                                        color: Colors.blue[600],
                                        fontWeight: FontWeight.bold,
                                      ),
                                    )
                                  : null,
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: GestureDetector(
                            onTap: _isUploadingPhoto ? null : _pickImage,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Color.fromRGBO(0, 0, 0, 0.1),
                                    blurRadius: 4,
                                  ),
                                ],
                              ),
                              child: _isUploadingPhoto
                                  ? SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor: AlwaysStoppedAnimation<Color>(Colors.blue[600]!),
                                      ),
                                    )
                                  : Icon(
                                      Icons.camera_alt,
                                      size: 20,
                                      color: Colors.blue[600],
                                    ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      userProfile.nickname,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      user.email ?? '',
                      style: TextStyle(
                        fontSize: 13,
                        color: Color.fromRGBO(255, 255, 255, 0.9),
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Logout button
                    ProfileActionButton(
                      icon: Icons.logout,
                      label: AppLocalizations.of(context)!.logout,
                      onPressed: () => authProvider.signOut(),
                    ),
                  ],
                ),
              ),
              
              // Email verification warning
              if (!authProvider.isEmailVerified)
                Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.orange[50],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.orange[200]!),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.orange[100],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(Icons.warning_amber_rounded, color: Colors.orange[700]),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppLocalizations.of(context)!.emailNotVerified,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              AppLocalizations.of(context)!.pleaseVerifyEmail,
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.black54,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        children: [
                          TextButton(
                            onPressed: () async {
                              // Loading indicator göster
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Row(
                                    children: [
                                      SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                        ),
                                      ),
                                      SizedBox(width: 12),
                                      Text('Email durumu kontrol ediliyor...'),
                                    ],
                                  ),
                                  backgroundColor: Colors.blue,
                                  duration: Duration(seconds: 2),
                                ),
                              );
                              
                              // Kısa bir bekleme ekle (iOS için)
                              await Future.delayed(Duration(milliseconds: 500));
                              
                              final success = await authProvider.checkEmailVerification();
                              
                              if (!context.mounted) return;
                              // Önceki snackbar'ı kaldır
                              ScaffoldMessenger.of(context).removeCurrentSnackBar();
                              
                              if (success) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('✅ ${AppLocalizations.of(context)!.emailVerified}'),
                                    backgroundColor: Colors.green,
                                  ),
                                );
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('❌ ${AppLocalizations.of(context)!.emailNotVerifiedYet}'),
                                    backgroundColor: Colors.red,
                                    duration: Duration(seconds: 4),
                                  ),
                                );
                              }
                            },
                            style: TextButton.styleFrom(
                              backgroundColor: Colors.blue,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            child: Text(AppLocalizations.of(context)!.checkStatus, style: const TextStyle(fontSize: 12)),
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: () async {
                              await authProvider.resendEmailVerification();
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('📧 ${AppLocalizations.of(context)!.verificationEmailSent}'),
                                  ),
                                );
                              }
                            },
                            style: TextButton.styleFrom(
                              backgroundColor: Colors.orange,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            child: Text(AppLocalizations.of(context)!.resendEmail, style: const TextStyle(fontSize: 12)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Account Settings Card
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.grey[50],
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.grey[200]!),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppLocalizations.of(context)!.accountSettings,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 16),
                              InkWell(
                                onTap: () => _showEmailChangeDialogWrapper(),
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Color.fromRGBO(158, 158, 158, 0.05),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          color: Colors.blue[50],
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: Icon(Icons.email, color: Colors.blue[600]),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              AppLocalizations.of(context)!.changeEmail,
                                              style: TextStyle(
                                                fontWeight: FontWeight.w600,
                                                fontSize: 16,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              AppLocalizations.of(context)!.updateYourEmail,
                                              style: TextStyle(
                                                color: Colors.grey[600],
                                                fontSize: 14,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Icon(Icons.chevron_right, color: Colors.grey[400]),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              InkWell(
                                onTap: () => _showPasswordChangeDialogWrapper(),
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Color.fromRGBO(158, 158, 158, 0.05),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          color: Colors.green[50],
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: Icon(Icons.lock, color: Colors.green[600]),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              AppLocalizations.of(context)!.changePassword,
                                              style: TextStyle(
                                                fontWeight: FontWeight.w600,
                                                fontSize: 16,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              AppLocalizations.of(context)!.updateYourPassword,
                                              style: TextStyle(
                                                color: Colors.grey[600],
                                                fontSize: 14,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Icon(Icons.chevron_right, color: Colors.grey[400]),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        
                        // Personal Information Section
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              AppLocalizations.of(context)!.personalInformation,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (!_isEditing)
                              TextButton.icon(
                                onPressed: () => setState(() => _isEditing = true),
                                icon: const Icon(Icons.edit, size: 18),
                                label: Text(AppLocalizations.of(context)!.edit),
                                style: TextButton.styleFrom(
                                  foregroundColor: Colors.blue,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                  
                        // Nickname
                        ProfileFormField(
                          controller: _nicknameController,
                          label: AppLocalizations.of(context)!.username,
                          icon: Icons.person,
                          enabled: _isEditing,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return AppLocalizations.of(context)!.usernameRequired;
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        
                        Row(
                          children: [
                            Expanded(
                              child: ProfileDropdownField(
                                value: _selectedState,
                                label: AppLocalizations.of(context)!.state,
                                icon: Icons.location_on,
                                enabled: _isEditing,
                                items: usaStatesAndCities.keys.toList()..sort(),
                                onChanged: (value) {
                                  setState(() {
                                    _selectedState = value;
                                    _selectedCity = null; // Reset city when state changes
                                    _stateController.text = value ?? '';
                                    _cityController.text = '';
                                  });
                                },
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: ProfileDropdownField(
                                value: _selectedCity,
                                label: AppLocalizations.of(context)!.city,
                                icon: Icons.location_city,
                                enabled: _isEditing && _selectedState != null,
                                items: _selectedState != null ? usaStatesAndCities[_selectedState]! : [],
                                onChanged: (value) {
                                  setState(() {
                                    _selectedCity = value;
                                    _cityController.text = value ?? '';
                                  });
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        
                        ProfileFormField(
                          controller: _companyController,
                          label: AppLocalizations.of(context)!.company,
                          icon: Icons.business,
                          enabled: _isEditing,
                        ),
                        const SizedBox(height: 24),
                  
                  // Jobs Section
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        AppLocalizations.of(context)!.myJobs,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Row(
                        children: [
                          if (userProfile.jobs.length < 5)
                            IconButton(
                              icon: const Icon(Icons.add_circle, color: Colors.blue),
                              onPressed: () => _showJobDialogWrapper(),
                            ),
                          if (userProfile.jobs.length >= 5)
                            Tooltip(
                              message: AppLocalizations.of(context)!.maxJobsAllowed,
                              child: IconButton(
                                icon: const Icon(Icons.add_circle, color: Colors.grey),
                                onPressed: null,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  
                  // Job count info
                  if (userProfile.jobs.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
'${userProfile.jobs.length}/5 ${AppLocalizations.of(context)!.jobsSuffix}',
                        style: TextStyle(
                          fontSize: 12,
                          color: userProfile.jobs.length >= 5 ? Colors.red : Colors.grey[600],
                          fontWeight: userProfile.jobs.length >= 5 ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    ),
                  
                  // Jobs List
                  ...userProfile.jobs.map((job) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: Colors.blue,
                        child: Icon(Icons.work, color: Colors.white),
                      ),
                      title: Text(job.position),
                      subtitle: job.hourlyRate != null 
? Text('\$${job.hourlyRate!.toStringAsFixed(2)}/${AppLocalizations.of(context)!.perHour}')
                        : null,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit, color: Colors.blue),
                            onPressed: () => _showJobDialogWrapper(job: job),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () async {
                              final confirmed = await showDialog<bool>(
                                context: context,
                                builder: (context) => AlertDialog(
                                  title: Text(AppLocalizations.of(context)!.deleteJob),
                                  content: Text(AppLocalizations.of(context)!.deleteJobConfirm),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(context, false),
                                      child: Text(AppLocalizations.of(context)!.cancel),
                                    ),
                                    ElevatedButton(
                                      onPressed: () => Navigator.pop(context, true),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.red,
                                      ),
                                      child: Text(AppLocalizations.of(context)!.delete, style: const TextStyle(color: Colors.white)),
                                    ),
                                  ],
                                ),
                              );
                              
                              if (confirmed == true) {
                                await authProvider.deleteJob(job.id);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  )).toList(),
                  
                  const SizedBox(height: 24),
                  
                  // Save Button
                  if (_isEditing)
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _saveProfile,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          backgroundColor: Colors.blue,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: _isLoading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : Text(
                              AppLocalizations.of(context)!.saveChanges,
                              style: const TextStyle(fontSize: 16),
                            ),
                      ),
                    ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
