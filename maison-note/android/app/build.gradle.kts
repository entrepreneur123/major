import java.util.Properties
import javax.inject.Inject

plugins {
    alias(libs.plugins.android.application)
}

// ---------------------------------------------------------------------------------------------
// Web app -> assets/www
//
// maison-note/web/ is the single source of truth. It is copied (Sync = mirror,
// stale files deleted) into build/generated/webAssets/<task>/www and registered as a generated
// asset source dir for every variant, so Android Studio builds and tools/build_android.sh
// produce the same APK and nothing generated ever lands in src/.
// Override the source with -Pmaison.webDir=/abs/or/relative/path (relative to this module).
// ---------------------------------------------------------------------------------------------
abstract class SyncWebAssetsTask : DefaultTask() {
    @get:InputDirectory
    @get:PathSensitive(PathSensitivity.RELATIVE)
    abstract val webDir: DirectoryProperty

    @get:OutputDirectory
    abstract val outputDir: DirectoryProperty

    @get:Inject
    abstract val fs: FileSystemOperations

    @TaskAction
    fun sync() {
        val src = webDir.get().asFile
        if (!src.resolve("index.html").isFile) {
            throw GradleException("Web app entry point missing: ${src.resolve("index.html")} (web/ must contain index.html)")
        }
        fs.sync {
            from(src) {
                into("www")
                exclude("**/.*", "**/Thumbs.db", "**/*.md", "**/node_modules/**")
            }
            into(outputDir)
        }
    }
}

val syncWebAssets = tasks.register<SyncWebAssetsTask>("syncWebAssets") {
    group = "build"
    description = "Mirrors maison-note/web/ into the APK's assets/www/."
    webDir.set(layout.projectDirectory.dir(providers.gradleProperty("maison.webDir").orElse("../../web")))
}

// ---------------------------------------------------------------------------------------------
// Release signing: android/keystore.properties (gitignored) or environment variables.
// Missing -> release is signed with the debug key so the APK still installs (with a warning).
// ---------------------------------------------------------------------------------------------
val keystoreProps = Properties().apply {
    val f = rootProject.file("keystore.properties")
    if (f.isFile) f.inputStream().use { load(it) }
}

fun signingValue(prop: String, env: String): String? =
    (keystoreProps.getProperty(prop) ?: System.getenv(env))?.takeIf { it.isNotBlank() }

val releaseStoreFile = signingValue("storeFile", "MAISONNOTE_KEYSTORE_FILE")
val releaseStorePassword = signingValue("storePassword", "MAISONNOTE_KEYSTORE_PASSWORD")
val releaseKeyAlias = signingValue("keyAlias", "MAISONNOTE_KEY_ALIAS")
val releaseKeyPassword = signingValue("keyPassword", "MAISONNOTE_KEY_PASSWORD")
val hasReleaseKey = listOf(releaseStoreFile, releaseStorePassword, releaseKeyAlias, releaseKeyPassword)
    .all { it != null } && rootProject.file(releaseStoreFile!!).isFile

if (!hasReleaseKey) {
    logger.warn("MaisonNote: no release keystore configured (android/keystore.properties or MAISONNOTE_* env); release will be DEBUG-signed.")
}

android {
    namespace = "com.maisonnote.app"

    buildToolsVersion = "37.0.0"

    compileSdk {
        version = release(37)
    }

    defaultConfig {
        // The licensed edition (tools/public.mjs, EDITION=licensed tools/build_android.sh) can stand beside the test version on one phone.
        val licensed = providers.gradleProperty("maison.edition").orNull == "licensed"
        applicationId = if (licensed) "com.maisonnote.app.licensed" else "com.maisonnote.app" // placeholder: confirm the name (trademark) before Play
        manifestPlaceholders["appLabel"] = if (licensed) "메종 노트 공개판" else "@string/app_name"
        minSdk {
            version = release(24)
        }
        // Play requires API 36+ for new apps/updates since 2026-08-31. 36 (not 37) is deliberate:
        // it keeps the portrait lock honoured on tablets/foldables via the
        // PROPERTY_COMPAT_ALLOW_RESTRICTED_RESIZABILITY opt-out, which API 37 removes. See README.
        targetSdk {
            version = release(36)
        }
        versionCode = 17
        versionName = "0.15.0-proto"
    }

    signingConfigs {
        if (hasReleaseKey) {
            create("release") {
                storeFile = rootProject.file(releaseStoreFile!!)
                storePassword = releaseStorePassword
                keyAlias = releaseKeyAlias
                keyPassword = releaseKeyPassword
                // v2 covers every device from API 24 (our minSdk), so AGP omits v1 (JAR) signing.
                enableV2Signing = true
                enableV3Signing = true
            }
        }
    }

    packaging {
        // kotlinx-coroutines debug-agent probes: unused at runtime
        resources.excludes += "DebugProbesKt.bin"
    }

    buildTypes {
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
            signingConfig = if (hasReleaseKey) signingConfigs.getByName("release") else signingConfigs.getByName("debug")
        }
    }

    buildFeatures {
        buildConfig = true
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    androidResources {
        // The native shell only ships Korean strings; drop library translations we never show.
        localeFilters += listOf("ko")
    }

    dependenciesInfo {
        // Encrypted dependency report: keep it for Play (AAB), leave it out of sideloaded APKs.
        includeInApk = false
        includeInBundle = true
    }

    lint {
        abortOnError = true
        warningsAsErrors = false
        checkReleaseBuilds = true
    }
}

androidComponents {
    onVariants { variant ->
        variant.sources.assets?.addGeneratedSourceDirectory(syncWebAssets, SyncWebAssetsTask::outputDir)
    }
}

dependencies {
    implementation(libs.androidx.core.ktx)
    implementation(libs.androidx.activity.ktx)
    implementation(libs.androidx.webkit)
    implementation(libs.androidx.core.splashscreen)
}
