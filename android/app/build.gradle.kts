import java.util.Base64
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// flutter build ... --dart-define=PLAY=true baut die Fassung für den Play Store, ohne eigene Updates
val play = (findProperty("dart-defines") as String? ?: "").split(",").any { String(Base64.getDecoder().decode(it)) == "PLAY=true" }

val key = Properties().apply {
    val f = rootProject.file(if (play) "play-key.properties" else "key.properties")
    if (f.exists()) f.inputStream().use { load(it) }
}

android {
    namespace = "de.zechkumpel.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "de.zechkumpel.app"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Verkleinert den Download auf etwa die Hälfte
    packaging.jniLibs.useLegacyPackaging = !play
    if (project.hasProperty("nurArm")) packaging.jniLibs.excludes += "lib/x86*/**"

    for (art in listOf("debug", "profile", "release")) sourceSets.getByName(art) {
        kotlin.directories.add(if (play) "src/play/kotlin" else "src/web/kotlin")
        if (!play) manifest.srcFile("src/web/AndroidManifest.xml")
    }

    testOptions { unitTests.isIncludeAndroidResources = true }

    signingConfigs {
        if (key.isNotEmpty()) create("release") {
            storeFile = rootProject.file(key.getProperty("storeFile"))
            storePassword = key.getProperty("storePassword")
            keyAlias = key.getProperty("keyAlias")
            keyPassword = key.getProperty("keyPassword")
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName(if (key.isNotEmpty()) "release" else "debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

dependencies {
    implementation("androidx.core:core:1.18.0")
    if (play) implementation("com.google.android.play:app-update:2.1.0")
    testImplementation("junit:junit:4.13.2")
    testImplementation("org.robolectric:robolectric:4.16.1")
}

// Bilder der Widgets neu erzeugen: WIDGET_BILDER=/ordner ./gradlew :app:testDebugUnitTest
tasks.withType<Test>().configureEach {
    systemProperty("robolectric.graphicsMode", "NATIVE")
    System.getProperty("robolectric.dependency.repo.url")?.let { systemProperty("robolectric.dependency.repo.url", it) }
}
