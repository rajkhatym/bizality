# GitHub Setup Instructions

## Step 1: Create GitHub Repository

1. Go to https://github.com/new
2. Repository name: `bizality` (or any name you want)
3. Description: `Business Management System - Flutter App`
4. **Keep it Public** (for free GitHub Actions)
5. **DO NOT** initialize with README (we have one)
6. Click **Create repository**

## Step 2: Push Code to GitHub

After creating repository, GitHub shows you commands. Use these:

```bash
# Extract the project
tar -xzf bizality-github-ready.tar.gz
cd bizality_v2

# Add GitHub remote (replace YOUR-USERNAME and REPO-NAME)
git remote add origin https://github.com/YOUR-USERNAME/REPO-NAME.git

# Rename branch to main
git branch -M main

# Push code
git push -u origin main
```

**Example:**
If your username is `fitnessempire` and repo is `bizality`:
```bash
git remote add origin https://github.com/fitnessempire/bizality.git
git branch -M main
git push -u origin main
```

## Step 3: GitHub Actions Auto-Build

**Immediately after push:**

1. Go to your repo on GitHub
2. Click **Actions** tab
3. You'll see "Build & Release APK" workflow running! ⏳
4. Wait ~5-10 minutes for first build
5. Build completes → APK automatically created!

## Step 4: Download APK

**After build completes:**

1. Go to **Releases** section (right sidebar)
2. Click latest release (e.g., `v1.0.1`)
3. Download `app-release.apk`
4. Install on Android device! 📱

## Step 5: Automatic Future Builds

**From now on:**

Every time you push code changes:
```bash
# Make changes to code
# Then:
git add .
git commit -m "Added new feature"
git push
```

GitHub Actions automatically:
1. ✅ Analyzes code
2. ✅ Builds APK
3. ✅ Creates new release
4. ✅ Uploads APK

**You just download and install!** 🎉

## Troubleshooting

### Build Failed?

1. Go to **Actions** tab
2. Click the failed workflow
3. Check error logs
4. Usually Flutter version or dependency issues

### Can't Push?

If it asks for login:
```bash
# Use personal access token instead of password
# Create token at: https://github.com/settings/tokens
```

### Want to Change App Icon/Name?

Edit these files:
- `android/app/src/main/AndroidManifest.xml` (app name)
- `android/app/src/main/res/mipmap-*/ic_launcher.png` (icon)

Then push changes → New build automatically!

## Advanced: Local Development

**After cloning:**
```bash
git clone https://github.com/YOUR-USERNAME/REPO-NAME.git
cd REPO-NAME
flutter pub get
flutter run
```

**Make changes:**
```bash
# Edit code
flutter pub get  # if you added dependencies
flutter analyze  # check for errors
git add .
git commit -m "Your change description"
git push
```

GitHub Actions builds APK automatically! 🚀

## Notes

- **First build takes 5-10 mins** (downloads Flutter SDK)
- **Later builds take 3-5 mins** (cached)
- **Free for public repos** (unlimited builds!)
- **APK size:** ~50-60MB
- **Auto-versioning:** v1.0.1, v1.0.2, etc.

## Summary

```
1. Create GitHub repo
2. Push code (1 command)
3. Wait for auto-build
4. Download APK from Releases
5. Future changes = auto-rebuild!
```

**Boss, professional CI/CD pipeline ready!** ✅
