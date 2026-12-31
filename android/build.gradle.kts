plugins {
    id("com.android.library")
}

group = "com.inttegro.flutter"
version = "0.6.1"

android {
    namespace = "com.inttegro.flutter"
    compileSdk = 37

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        minSdk = 26
    }
}

dependencies {
    add("implementation", "com.inttegro:inttegro-android:0.5.1")
}
