// Cloudinary API Configuration
// To use Cloudinary for profile photo uploads:
// 1. Go to https://cloudinary.com and sign up for free
// 2. Get your cloud name from the dashboard
// 3. Create an unsigned upload preset (Settings > Upload > Upload presets)
// 4. Fill in the values below

class CloudinaryConfig {
  // Replace these with your actual Cloudinary credentials
  static const String cloudName = 'dk3n3iril'; // e.g., 'dxxxxxxx'
  static const String uploadPreset = 'earn_tab_profile_pictures'; // e.g., 'ml_default'
  
  // API endpoint
  static String get uploadUrl => 'https://api.cloudinary.com/v1_1/$cloudName/image/upload';
  
  // Check if Cloudinary is configured
  static bool get isConfigured => 
      cloudName != 'YOUR_CLOUD_NAME' && 
      uploadPreset != 'YOUR_UPLOAD_PRESET';
}
