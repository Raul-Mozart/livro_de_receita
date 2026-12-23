import java.util.Properties

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

/**
 * Chave de upload da Play (mesmo padrão do Finanças, T-382 / SEC-T382-01/02). Fica FORA do repositório e da pasta
 * do projeto (o espelho do OneDrive copia a pasta): `LIVRO_KEY_PROPERTIES` ou
 * `~/.keys/livro_de_receitas/key.properties`, com storeFile, storePassword, keyAlias e keyPassword. Sem o arquivo,
 * o release sai com a chave de debug (só para testar no aparelho; a Play recusa) e o build avisa.
 */
val uploadKey: Properties? = run {
    val path = System.getenv("LIVRO_KEY_PROPERTIES")
        ?: "${System.getProperty("user.home")}/.keys/livro_de_receitas/key.properties"
    val file = File(path)
    if (!file.isFile) return@run null
    Properties().apply {
        file.inputStream().use { load(it) }
        // storeFile relativo é relativo ao key.properties, nunca à pasta do projeto (espelho do OneDrive)
        getProperty("storeFile")?.takeIf { it.isNotBlank() && !File(it).isAbsolute }?.let {
            setProperty("storeFile", File(file.parentFile, it).path)
        }
    }.takeIf { props ->
        listOf("storeFile", "storePassword", "keyAlias", "keyPassword").all { !props.getProperty(it).isNullOrBlank() }
    } ?: throw GradleException("Chave de upload incompleta em $path: precisa de storeFile, storePassword, keyAlias e keyPassword.")
}

// O pacote da Play (bundleRelease) nunca sai com a chave de debug
gradle.taskGraph.whenReady {
    if (uploadKey == null && allTasks.any { it.path == ":app:bundleRelease" }) {
        throw GradleException("Sem chave de upload da Play; veja docs/arquitetura/ASSINATURA.md.")
    }
}

android {
    ndkVersion = flutter.ndkVersion
    namespace = "com.raulmozart.livro_de_receitas"
    compileSdk = flutter.compileSdkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Identificador do app na loja e no Firebase (mudar = outro app no aparelho, sem os dados do anterior)
        applicationId = "com.raulmozart.livro_de_receitas"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (uploadKey != null) {
            create("upload") {
                storeFile = file(uploadKey.getProperty("storeFile"))
                storePassword = uploadKey.getProperty("storePassword")
                keyAlias = uploadKey.getProperty("keyAlias")
                keyPassword = uploadKey.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (uploadKey != null) {
                signingConfigs.getByName("upload")
            } else {
                logger.warn("Sem chave de upload; release assinado com a chave de debug (não serve para a Play).")
                signingConfigs.getByName("debug")
            }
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
