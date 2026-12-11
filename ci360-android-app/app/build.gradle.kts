plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
}

val collectorJar = layout.projectDirectory.file("libs/SASCollector.jar").asFile.absolutePath

android {
    namespace = "com.example.ci360simple"
    compileSdk = 35

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.example.ci360simple"
        minSdk = 24
        targetSdk = 35
        versionCode = 1
        versionName = "1.0"
    }
}

kotlin {
    jvmToolchain(17)
}

dependencies {
    implementation("androidx.core:core-ktx:1.15.0")
    implementation("androidx.appcompat:appcompat:1.7.0")
    implementation("com.google.android.material:material:1.12.0")
    // SASCollector.jar needs GSON on the classpath at runtime -- it's not bundled in the jar.
    implementation("com.google.code.gson:gson:2.8.9")
    implementation(files(collectorJar))
}
