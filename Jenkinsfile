pipeline {
  agent { label 'kind' }
  stages {
    stage('Test, scan and promote') {
      steps { sh 'bash pipeline.sh' }
    }
  }
}
