import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing inputs, in priority order:
//   1. Environment variables (CI): ANDROID_KEYSTORE_PATH, ANDROID_KEYSTORE_PASSWORD,
//      ANDROID_KEY_ALIAS, ANDROID_KEY_PASSWORD
//   2. android/key.properties (local maintainer builds; git-ignored)
// Neither is ever committed. See docs/RELEASE_SIGNING.md.
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
}

fun signingValue(envName: String, propertyName: String): String? =
    System.getenv(envName)?.takeIf { it.isNotBlank() }
        ?: (keystoreProperties[propertyName] as String?)?.takeIf { it.isNotBlank() }

val releaseStoreFile = signingValue("ANDROID_KEYSTORE_PATH", "storeFile")
val releaseStorePassword = signingValue("ANDROID_KEYSTORE_PASSWORD", "storePassword")
val releaseKeyAlias = signingValue("ANDROID_KEY_ALIAS", "keyAlias")
val releaseKeyPassword = signingValue("ANDROID_KEY_PASSWORD", "keyPassword")
val hasReleaseSigning = listOf(
    releaseStoreFile, releaseStorePassword, releaseKeyAlias, releaseKeyPassword
).all { it != null }

// Official release builds pass -Prelease.requireSigning=true. They must fail
// loudly instead of quietly producing a debug-signed APK.
val requireReleaseSigning =
    (project.findProperty("release.requireSigning") as String?) == "true"
if (requireReleaseSigning && !hasReleaseSigning) {
    throw GradleException(
        "Release signing is required but no keystore was provided. Set the " +
            "ANDROID_KEYSTORE_* environment variables or create android/key.properties. " +
            "Refusing to fall back to the debug key."
    )
}

android {
    namespace = "com.pocketllm.pocketllm_lite"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_1_8
        targetCompatibility = JavaVersion.VERSION_1_8
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_1_8.toString()
    }

    defaultConfig {
        applicationId = "app.blorple.android"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Keep versionCode above the 4xxx builds some local APKs were made
        // with (v1.0.58 -> 4058). A plain patch number (58) is treated as a
        // downgrade by Android and makes `flutter run` uninstall the app,
        // deleting local chats and models. The offset grows with the patch,
        // so versionCode stays monotonic for every future release.
        versionCode = flutter.versionCode + 4000
        versionName = flutter.versionName
        // Play does not allow an app to install its own updates. With this
        // false the APK installer is never wired up and R8 removes it.
        buildConfigField(
            "boolean",
            "SELF_UPDATE",
            (project.findProperty("store") != "play").toString(),
        )
    }

    buildFeatures {
        buildConfig = true
    }

    signingConfigs {
        if (hasReleaseSigning) {
            create("release") {
                keyAlias = releaseKeyAlias
                keyPassword = releaseKeyPassword
                storeFile = file(releaseStoreFile!!)
                storePassword = releaseStorePassword
            }
        }
    }

    // Google Play build: `flutter build appbundle --release
    // --dart-define=STORE=play --android-project-arg=store=play`. Removes the
    // self-update install permission and its file provider, which Play does
    // not allow.
    if (project.findProperty("store") == "play") {
        sourceSets.getByName("release").manifest.srcFile("src/play/AndroidManifest.xml")
    }

    buildTypes {
        debug {
            buildConfigField("boolean", "ENFORCE_SIGNATURE", "false")
        }
        getByName("profile") {
            buildConfigField("boolean", "ENFORCE_SIGNATURE", "false")
        }
        release {
            // Signing config - using release keystore if available, fallback to debug for development
            // Without a release keystore (and without -Prelease.requireSigning)
            // local builds use the debug key. Such APKs are engineering
            // builds only and cannot be upgraded to a properly signed build.
            signingConfig = if (hasReleaseSigning) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
            
            // Enable ProGuard/R8 for shrinking, optimization, and obfuscation
            isMinifyEnabled = true
            isShrinkResources = true

            // Official builds refuse to run once re-signed (SignatureGuard).
            buildConfigField("boolean", "ENFORCE_SIGNATURE", requireReleaseSigning.toString())
            
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    implementation("com.google.mlkit:text-recognition:16.0.1")
    implementation("com.google.mlkit:translate:17.0.3")
    implementation("com.google.mlkit:language-id:17.0.6")
    implementation("com.google.android.gms:play-services-mlkit-subject-segmentation:16.0.0-beta1")
    // Downloads that survive the app being closed or killed (ModelDownloadWorker).
    implementation("androidx.work:work-runtime-ktx:2.9.1")
    implementation("com.google.guava:guava:33.0.0-android")
}
