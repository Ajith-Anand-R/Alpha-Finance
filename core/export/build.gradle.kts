plugins {
    alias(libs.plugins.kotlin.jvm)
}

kotlin {
    jvmToolchain(21)
}

dependencies {
    api(project(":core:common"))
    api(project(":core:ledger"))
    testImplementation(libs.junit)
}
