allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val buildDirectory = rootProject.layout.projectDirectory.dir("../build")
rootProject.layout.buildDirectory.set(buildDirectory)
subprojects {
    layout.buildDirectory.set(buildDirectory.dir(name))
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
