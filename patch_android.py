# يشغَّل من جذر المشروع بعد: flutter create . --platforms=android
import re, shutil, pathlib
a = pathlib.Path('android')
(a/'app/build.gradle').write_text(r'''plugins {
    id "com.android.application"
    id "kotlin-android"
    id "dev.flutter.flutter-gradle-plugin"
}
def kp = new Properties()
def kf = rootProject.file("key.properties")
if (kf.exists()) { kf.withInputStream { kp.load(it) } }
android {
    namespace = "com.reelx.videomaker"
    compileSdk = 36
    ndkVersion = flutter.ndkVersion
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    kotlinOptions { jvmTarget = "17" }
    defaultConfig {
        applicationId = "com.reelx.videomaker"
        minSdk = 24
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }
    signingConfigs {
        release {
            if (kf.exists()) {
                keyAlias kp["keyAlias"]
                keyPassword kp["keyPassword"]
                storeFile file(kp["storeFile"])
                storePassword kp["storePassword"]
            }
        }
    }
    buildTypes {
        release {
            signingConfig kf.exists() ? signingConfigs.release : signingConfigs.debug
        }
    }
}
flutter { source = "../.." }
dependencies { implementation "androidx.activity:activity-ktx:1.9.3" }
''')
(a/'settings.gradle').write_text(r'''pluginManagement {
    def flutterSdkPath = {
        def properties = new Properties()
        file("local.properties").withInputStream { properties.load(it) }
        def p = properties.getProperty("flutter.sdk")
        assert p != null, "flutter.sdk not set in local.properties"
        return p
    }()
    includeBuild("$flutterSdkPath/packages/flutter_tools/gradle")
    repositories { google(); mavenCentral(); gradlePluginPortal() }
}
plugins {
    id "dev.flutter.flutter-plugin-loader" version "1.0.0"
    id "com.android.application" version "8.9.1" apply false
    id "org.jetbrains.kotlin.android" version "2.0.21" apply false
}
include ":app"
''')
w = a/'gradle/wrapper/gradle-wrapper.properties'
w.write_text(re.sub(r'distributionUrl=.*', r'distributionUrl=https\\://services.gradle.org/distributions/gradle-8.11.1-all.zip', w.read_text()))
shutil.rmtree(a/'app/src/main/kotlin', ignore_errors=True)
k = a/'app/src/main/kotlin/com/reelx/videomaker'
k.mkdir(parents=True)
(k/'MainActivity.kt').write_text('''package com.reelx.videomaker

import android.os.Bundle
import androidx.activity.enableEdgeToEdge
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        enableEdgeToEdge()
        super.onCreate(savedInstanceState)
    }
}
'''.replace('\n          ', '\n'))
(a/'app/src/main/AndroidManifest.xml').write_text(r'''<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <uses-permission android:name="android.permission.READ_MEDIA_IMAGES"/>
    <uses-permission android:name="android.permission.READ_MEDIA_AUDIO"/>
    <uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" android:maxSdkVersion="32"/>
    <uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE" android:maxSdkVersion="28"/>
    <application android:label="ReelX" android:name="${applicationName}" android:icon="@mipmap/ic_launcher">
        <activity android:name=".MainActivity" android:exported="true" android:launchMode="singleTop"
            android:taskAffinity="" android:theme="@style/LaunchTheme"
            android:configChanges="orientation|keyboardHidden|keyboard|screenSize|smallestScreenSize|locale|layoutDirection|fontScale|screenLayout|density|uiMode"
            android:hardwareAccelerated="true" android:windowSoftInputMode="adjustResize">
            <meta-data android:name="io.flutter.embedding.android.NormalTheme" android:resource="@style/NormalTheme"/>
            <intent-filter>
                <action android:name="android.intent.action.MAIN"/>
                <category android:name="android.intent.category.LAUNCHER"/>
            </intent-filter>
        </activity>
        <meta-data android:name="flutterEmbedding" android:value="2"/>
    </application>
    <queries>
        <intent><action android:name="android.intent.action.PROCESS_TEXT"/><data android:mimeType="text/plain"/></intent>
        <intent><action android:name="android.intent.action.SENDTO"/><data android:scheme="mailto"/></intent>
        <intent><action android:name="android.intent.action.VIEW"/><data android:scheme="https"/></intent>
    </queries>
</manifest>
''')
g = a/'gradle.properties'
g.write_text('org.gradle.jvmargs=-Xmx4G\nandroid.useAndroidX=true\nandroid.enableJetifier=false\n')
