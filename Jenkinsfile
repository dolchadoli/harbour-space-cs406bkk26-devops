pipeline {
    agent any

    environment {
        DOCKER_ID   = 'dolchadoli'
        IMAGE       = "docker.io/${DOCKER_ID}/cs406-app:${BUILD_NUMBER}"
        POD         = 'myapp'
    }

    stages {
        stage('Build image') {
            steps {
                sh 'docker build -t "$IMAGE" .'
                sh 'docker image ls "$IMAGE"'
            }
        }

        stage('Push image') {
            steps {
                withCredentials([usernamePassword(credentialsId: 'dockerhub', usernameVariable: 'HUB_USER', passwordVariable: 'HUB_TOKEN')]) {
                    sh '''
                        set +x
                        set -eu
                        printf '%s' "$HUB_TOKEN" | docker login --username "$HUB_USER" --password-stdin
                        docker push "$IMAGE"
                        docker logout
                    '''
                }
            }
        }

        stage('Deploy to Kubernetes') {
            steps {
                withKubeConfig([credentialsId: '4471c46f-45c3-47fd-8d17-ebc9e0e25715', serverUrl: 'https://kubernetes:6443']) {
                    sh '''
                        set -eu
                        # Use kubectl from the agent if present, otherwise fetch a pinned copy into the workspace.
                        if ! command -v kubectl >/dev/null 2>&1; then
                            curl -fsSLo kubectl "https://dl.k8s.io/release/v1.31.0/bin/linux/amd64/kubectl"
                            chmod +x kubectl
                            export PATH="$PWD:$PATH"
                        fi

                        sed "s|IMAGE_PLACEHOLDER|$IMAGE|" k8s/pod.yaml > pod.rendered.yaml

                        # A Pod's spec is mostly immutable, so replace it instead of patching it.
                        kubectl delete pod "$POD" --ignore-not-found --wait=true
                        kubectl apply -f pod.rendered.yaml
                        kubectl wait --for=condition=Ready "pod/$POD" --timeout=120s
                        kubectl get pod "$POD" -o wide
                    '''
                }
            }
        }
    }
}
