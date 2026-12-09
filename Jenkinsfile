pipeline {
    agent any

    environment {
        TARGET_HOST = 'target'
        // Go is installed on the Jenkins machine but not on Jenkins' default PATH.
        PATH = "/usr/local/go/bin:${env.PATH}"
    }

    stages {
        stage('Build') {
            steps {
                sh 'CGO_ENABLED=0 GOOS=linux go build -o main main.go'
                archiveArtifacts artifacts: 'main', fingerprint: true
            }
        }

        stage('Deploy') {
            steps {
                withCredentials([sshUserPrivateKey(credentialsId: 'target-ssh', keyFileVariable: 'SSH_KEY', usernameVariable: 'SSH_USER')]) {
                    sh '''
                        set -eu
                        SSH_OPTS="-o BatchMode=yes -o StrictHostKeyChecking=yes -o IdentitiesOnly=yes -i $SSH_KEY"
                        DEST="$SSH_USER@$TARGET_HOST"

                        # Copy to a temporary name first, so a half-copied file never replaces the running binary.
                        scp $SSH_OPTS main "$DEST:/tmp/main.new"
                        scp $SSH_OPTS deploy/myapp.service "$DEST:/tmp/myapp.service"

                        # Every step below is safe to run again (idempotent deploy).
                        ssh $SSH_OPTS "$DEST" '
                            set -eu
                            id myapp >/dev/null 2>&1 || sudo useradd --system --no-create-home --shell /usr/sbin/nologin myapp
                            sudo install -d -o root -g root -m 0755 /opt/myapp
                            sudo install -o root -g root -m 0755 /tmp/main.new /opt/myapp/main
                            sudo install -o root -g root -m 0644 /tmp/myapp.service /etc/systemd/system/myapp.service
                            rm -f /tmp/main.new /tmp/myapp.service
                            sudo systemctl daemon-reload
                            sudo systemctl enable myapp
                            sudo systemctl restart myapp
                        '
                    '''
                }
            }
        }

        stage('Health check') {
            steps {
                // A green build must mean the app is serving, not only that the binary was copied.
                sh '''
                    set -eu
                    for i in $(seq 1 15); do
                        if curl -fsS "http://$TARGET_HOST:4444/" | grep -q '"Name":"Hello","Description":"World"'; then
                            echo "App is serving the expected JSON on $TARGET_HOST:4444"
                            exit 0
                        fi
                        sleep 2
                    done
                    echo "App did not return the expected JSON on $TARGET_HOST:4444" >&2
                    exit 1
                '''
            }
        }
    }
}
