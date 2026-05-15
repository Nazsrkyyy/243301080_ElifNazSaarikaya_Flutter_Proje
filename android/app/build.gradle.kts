plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.smartelevator.maintenance"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    kotlinOptions {
        jvmTarget = "17"
    }

    defaultConfig {
        applicationId = "com.smartelevator.maintenance"
        minSdk = maxOf(flutter.minSdkVersion, 24)
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}

// Flutter CLI (gradle.dart getApkDirectory) APK'yı <repo>/build/app/outputs/flutter-apk/ altında arar;
// Flutter Gradle eklentisi ise android/app/build/outputs/flutter-apk/ üretir. Çıktıyı kök build'e kopyala.
afterEvaluate {
    val flutterRepoRoot = rootProject.projectDir.parentFile
    val destDir = flutterRepoRoot.resolve("build/app/outputs/flutter-apk")
    listOf(
        "assembleDebug" to "app-debug.apk",
        "assembleRelease" to "app-release.apk",
        "assembleProfile" to "app-profile.apk",
    ).forEach { (taskName, apkName) ->
        tasks.findByName(taskName)?.doLast {
            val src = layout.buildDirectory.get().asFile.resolve("outputs/flutter-apk/$apkName")
            if (src.isFile) {
                destDir.mkdirs()
                src.copyTo(destDir.resolve(apkName), overwrite = true)
            }
        }
    }
}

// jvmToolchain(17) yok: toolchain eşleme hatasını önlemek için JDK 17 org.gradle.java.home ile verilir.
