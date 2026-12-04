import java.util.Properties
import org.gradle.api.GradleException

plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
val hasKeystoreProperties = keystorePropertiesFile.exists()

if (hasKeystoreProperties) {
    keystorePropertiesFile.inputStream().use { keystoreProperties.load(it) }
}

gradle.taskGraph.whenReady {
    val isReleaseBuildRequested = allTasks.any { task ->
        task.name.contains("Release", ignoreCase = true)
    }
    if (isReleaseBuildRequested && !hasKeystoreProperties) {
        throw GradleException(
            "Release build aborted: 'android/key.properties' was not found. " +
                "Silent fallback to debug signing is disabled. " +
                "Create 'android/key.properties' locally or configure signing secrets in CI."
        )
    }
}

android {
    // Must match lib/core/app_info.dart and MUST NOT change after the first signed release.
    namespace = "com.coderming.minevraquran"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "com.coderming.minevraquran"
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            if (hasKeystoreProperties) {
                val storeFilePath = keystoreProperties.getProperty("storeFile")?.trim().orEmpty()
                val storePwd = keystoreProperties.getProperty("storePassword")?.trim().orEmpty()
                val alias = keystoreProperties.getProperty("keyAlias")?.trim().orEmpty()
                val keyPwd = keystoreProperties.getProperty("keyPassword")?.trim().orEmpty()

                if (storeFilePath.isEmpty() || storePwd.isEmpty() || alias.isEmpty() || keyPwd.isEmpty()) {
                    throw GradleException(
                        "Invalid 'android/key.properties': storeFile, storePassword, keyAlias, and keyPassword are all required."
                    )
                }

                val resolvedStoreFile = rootProject.file(storeFilePath)
                if (!resolvedStoreFile.exists()) {
                    throw GradleException(
                        "Keystore file not found at '${resolvedStoreFile.absolutePath}'. " +
                            "Check 'storeFile' in 'android/key.properties'."
                    )
                }

                storeFile = resolvedStoreFile
                storePassword = storePwd
                keyAlias = alias
                keyPassword = keyPwd
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
            isMinifyEnabled = true
            isShrinkResources = true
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
