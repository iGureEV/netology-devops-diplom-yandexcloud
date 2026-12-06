import jetbrains.buildServer.configs.kotlin.BuildType
import jetbrains.buildServer.configs.kotlin.DslContext
import jetbrains.buildServer.configs.kotlin.buildSteps.script
import jetbrains.buildServer.configs.kotlin.project
import jetbrains.buildServer.configs.kotlin.triggers.vcs
import jetbrains.buildServer.configs.kotlin.version

/*
 * Kotlin DSL для TeamCity.
 *
 * Подключение: Project Settings -> Versioned Settings -> Enable, Kotlin,
 * Settings format: Kotlin, root: ci/.teamcity.
 *
 * BuildAndPush — при любом коммите собирает образ и пушит в Yandex Container Registry.
 * Deploy       — при создании тега v* (например, v1.0.0) деплоит образ с этим тегом в кластер.
 */

version = "2024.12"

project {
    buildType(BuildAndPush)
    buildType(Deploy)
}

object BuildAndPush : BuildType({
    name = "Build and Push Docker image"
    description = "Сборка docker-образа при коммите и push в Container Registry"

    params {
        param("env.REGISTRY", "cr.yandex/crpmbpt8e4i39p84htmp")
        param("env.IMAGE_NAME", "diplom-app")
        param("env.APP_VERSION", "%build.number%")
    }

    vcs {
        root(DslContext.settingsRoot)
    }

    steps {
        script {
            name = "docker build & push"
            scriptContent = """
                #!/usr/bin/env bash
                set -euo pipefail
                ./ci/build.sh
            """.trimIndent()
        }
    }

    triggers {
        vcs {
            branchFilter = "+:*"
        }
    }

    artifactRules = "image.env"
})

object Deploy : BuildType({
    name = "Deploy on tag"
    description = "Деплой образа в Kubernetes при создании тега v*"

    params {
        param("env.NAMESPACE", "diplom")
        param("env.DEPLOYMENT", "diplom-app")
        param("env.TEAMCITY_BRANCH", "%teamcity.build.branch%")
    }

    vcs {
        root(DslContext.settingsRoot)
        cleanCheckout = true
    }

    steps {
        script {
            name = "deploy tagged image"
            scriptContent = """
                #!/usr/bin/env bash
                set -euo pipefail
                APP_VERSION="${'$'}{TEAMCITY_BRANCH#v}"
                IMAGE="cr.yandex/crpmbpt8e4i39p84htmp/diplom-app:${'$'}{APP_VERSION}"
                export IMAGE APP_VERSION
                ./ci/deploy.sh
            """.trimIndent()
        }
    }

    triggers {
        vcs {
            branchFilter = "+:refs/tags/v*"
        }
    }

    dependencies {
        artifacts(BuildAndPush) {
            artifactRules = "image.env"
        }
    }
})
