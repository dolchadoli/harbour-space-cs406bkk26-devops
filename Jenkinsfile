pipeline {
    agent any

    environment {
        DOCKER_ID   = 'dolchadoli'
        IMAGE       = "docker.io/${DOCKER_ID}/cs406-app:${BUILD_NUMBER}"
        DEPLOY_HOST = 'docker'
        CONTAINER   = 'cs406-app'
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

        stage('Deploy') {
            steps {
                withCredentials([sshUserPrivateKey(credentialsId: 'target-ssh', keyFileVariable: 'SSH_KEY', usernameVariable: 'SSH_USER')]) {
                    sh '''
                        set -eu
                        SSH_OPTS="-o BatchMode=yes -o StrictHostKeyChecking=yes -o IdentitiesOnly=yes -i $SSH_KEY"

                        # Pull the exact tag we just pushed, then replace the old container.
                        # rm -f first makes the deploy safe to re-run (no name or port clash).
                        ssh $SSH_OPTS "$SSH_USER@$DEPLOY_HOST" "
                            set -eu
                            docker pull $IMAGE
                            docker rm -f $CONTAINER >/dev/null 2>&1 || true
                            docker run -d --name $CONTAINER --restart unless-stopped -p 4444:4444 $IMAGE
                        "
                    '''
                }
            }
        }

        stage('Health check') {
            steps {
                // A green build must mean the container is serving, not only that it started.
                sh '''
                    set -eu
                    for i in $(seq 1 15); do
                        if curl -fsS "http://$DEPLOY_HOST:4444/" | grep -q '"Name":"Hello","Description":"World"'; then
                            echo "Container is serving the expected JSON on $DEPLOY_HOST:4444"
                            exit 0
                        fi
                        sleep 2
                    done
                    echo "Container did not return the expected JSON on $DEPLOY_HOST:4444" >&2
                    exit 1
                '''
            }
        }
    }
}
