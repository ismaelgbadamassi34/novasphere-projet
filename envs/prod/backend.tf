terraform {
  backend "s3" {
    bucket       = "novasphere-tfstate-725800966484"
    key          = "novasphere/prod/terraform.tfstate"
    region       = "eu-west-3"
    encrypt      = true
    use_lockfile = true
  }
}
