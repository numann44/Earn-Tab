# Cloudinary Profile Photo Upload Setup

Since Firebase Storage requires payment and Imgur no longer accepts new app registrations, this app uses Cloudinary as a free alternative for profile photo storage.

## Why Cloudinary?

- **Generous free tier**: 25GB storage + 25GB bandwidth/month
- **No API key required** for unsigned uploads
- **Automatic image optimization**
- **Easy setup process**
- **Reliable and fast CDN**

## Setup Instructions

### 1. Create a Cloudinary Account
   - Go to https://cloudinary.com
   - Click "Sign up for free"
   - Complete the registration

### 2. Get Your Cloud Name
   - After login, you'll see your dashboard
   - Your **Cloud Name** is displayed at the top (e.g., `dxxxxxxx`)
   - Copy this cloud name

### 3. Create an Upload Preset
   - Go to **Settings** (gear icon) → **Upload**
   - Scroll down to **Upload presets**
   - Click **Add upload preset**
   - Configure the preset:
     - **Preset name**: Give it a name (e.g., `earntab_profiles`)
     - **Signing Mode**: Select **Unsigned**
     - **Folder**: (Optional) Enter `earntab/profiles` to organize uploads
   - Click **Save**

### 4. Configure the App
   - Open `lib/config/cloudinary_config.dart`
   - Replace the placeholder values:
   ```dart
   static const String cloudName = 'your-cloud-name'; // e.g., 'dxxxxxxx'
   static const String uploadPreset = 'your-preset-name'; // e.g., 'earntab_profiles'
   ```

### 5. Test the Upload
   - Run the app
   - Go to Profile screen
   - Click Edit
   - Tap the camera icon to upload a profile photo

## Free Tier Limitations

- **Storage**: 25GB total
- **Bandwidth**: 25GB/month
- **Transformations**: 25,000/month
- **File size**: Max 10MB per image (can be increased)

## Advanced Features (Optional)

Cloudinary offers many features you can use:

1. **Automatic format conversion**: Serve WebP to supported browsers
2. **Responsive images**: Different sizes for different devices
3. **Face detection**: Auto-crop to faces
4. **Effects**: Filters, overlays, etc.

## Troubleshooting

- **"Cloudinary not configured" error**: Make sure you've updated both cloud name and upload preset in `cloudinary_config.dart`
- **Upload fails with 401**: Check that your upload preset is set to "Unsigned"
- **Image doesn't appear**: Verify the returned URL is correct and accessible

## Alternative Solutions

If Cloudinary doesn't meet your needs:

1. **ImageKit.io** - Similar to Cloudinary with 20GB bandwidth/month free
2. **Uploadcare** - 5GB storage free
3. **Base64 in Firestore** - For very small images only (not recommended)
4. **Supabase Storage** - If you're already using Supabase for auth
