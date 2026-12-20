plugins {
    alias(libs.plugins.kotlin.jvm)
    alias(libs.plugins.kotlin.serialization)
}

kotlin {
    jvmToolchain(21)
}

dependencies {
    api(project(":core:common"))
    api(project(":core:ledger"))
    api(project(":core:ai"))
    implementation(libs.kotlinx.serialization.json)
    testImplementation(libs.junit)
}
