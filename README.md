# ReelX v2
تشغيل محلي:
```
flutter create . --platforms=android --org com.reelx --project-name reelx
python3 tools/patch_android.py
flutter pub get && flutter run
```
على GitHub: ارفع محتويات المشروع كما هي، وقم بتشغيل Workflow "Build ReelX AAB". أضف أسرار: KEYSTORE_BASE64, KEYSTORE_PASSWORD, KEY_PASSWORD, KEY_ALIAS لتوقيع Play.
