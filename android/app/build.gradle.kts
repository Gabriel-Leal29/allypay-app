import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Credenciais da chave de upload. O arquivo fica fora do git (ver .gitignore) e
// só existe na máquina de quem publica — por isso tudo abaixo é condicional:
// sem ele, o build de release cai na chave de debug e continua funcionando.
val keystorePropertiesFile = rootProject.file("key.properties")
val temKeystore = keystorePropertiesFile.exists()
val keystoreProperties = Properties().apply {
    if (temKeystore) {
        FileInputStream(keystorePropertiesFile).use { load(it) }
    }
}

android {
    namespace = "br.com.allypay.app"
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
        // Permanente depois da publicação na Play Store: não mudar.
        applicationId = "br.com.allypay.app"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (temKeystore) {
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (temKeystore) {
                signingConfigs.getByName("release")
            } else {
                // Sem key.properties o release sai assinado em debug: serve para
                // instalar na mão, mas a Play Store recusa.
                signingConfigs.getByName("debug")
            }
        }
    }
}

flutter {
    source = "../.."
}
