buildscript {
    repositories {
        google()
        mavenCentral()
    }
    dependencies {
        classpath("com.android.tools.build:gradle:9.1.0")
        classpath("org.jetbrains.kotlin:kotlin-gradle-plugin:2.4.0")
    }
}

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    if (project.projectDir.toPath().root == newBuildDir.asFile.toPath().root) {
        val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
        project.layout.buildDirectory.value(newSubprojectBuildDir)
    }
}

// Cloud-sync tools (e.g. Google Drive mirroring D:\) can set the Windows Read-Only
// attribute on generated build directories, causing Gradle clean/merge tasks
// such as :app:cleanMergeDebugAssets to fail with IOException.
object WindowsReadOnlyCleaner {
    fun clear(dir: java.io.File) {
        if (!dir.exists() || !System.getProperty("os.name").lowercase().contains("win")) return
        java.nio.file.Files.walkFileTree(
            dir.toPath(),
            object : java.nio.file.SimpleFileVisitor<java.nio.file.Path>() {
                private fun clearAttr(path: java.nio.file.Path) {
                    try {
                        val view = java.nio.file.Files.getFileAttributeView(
                            path,
                            java.nio.file.attribute.DosFileAttributeView::class.java
                        )
                        if (view != null && view.readAttributes().isReadOnly) {
                            view.setReadOnly(false)
                        }
                    } catch (_: Exception) {
                    }
                }

                override fun preVisitDirectory(
                    d: java.nio.file.Path,
                    attrs: java.nio.file.attribute.BasicFileAttributes
                ): java.nio.file.FileVisitResult {
                    clearAttr(d)
                    return java.nio.file.FileVisitResult.CONTINUE
                }

                override fun visitFile(
                    file: java.nio.file.Path,
                    attrs: java.nio.file.attribute.BasicFileAttributes
                ): java.nio.file.FileVisitResult {
                    clearAttr(file)
                    return java.nio.file.FileVisitResult.CONTINUE
                }

                override fun visitFileFailed(
                    file: java.nio.file.Path,
                    exc: java.io.IOException
                ): java.nio.file.FileVisitResult = java.nio.file.FileVisitResult.CONTINUE
            }
        )
    }
}

subprojects {
    val subBuildDirProvider = layout.buildDirectory.asFile
    val subIntermediatesDirProvider = layout.buildDirectory.dir("intermediates").map { it.asFile }
    tasks.matching {
        it.name.startsWith("clean") ||
            it.name.startsWith("copyFlutterAssets") ||
            (it.name.startsWith("merge") && (
                it.name.endsWith("Assets") ||
                it.name.endsWith("Resources") ||
                it.name.endsWith("JniLibFolders") ||
                it.name.endsWith("Shaders")
            ))
    }.configureEach {
        val targetDir = if (name == "clean") subBuildDirProvider else subIntermediatesDirProvider
        doFirst {
            WindowsReadOnlyCleaner.clear(targetDir.get())
        }
    }
}

subprojects {
    project.evaluationDependsOn(":app")
}

val rootBuildDirProvider = rootProject.layout.buildDirectory.asFile

tasks.register<Delete>("clean") {
    doFirst {
        WindowsReadOnlyCleaner.clear(rootBuildDirProvider.get())
    }
    delete(rootProject.layout.buildDirectory)
}
