terraform {
  required_version = ">= 1.11"
  required_providers {
    authentik = {
      source  = "goauthentik/authentik"
      version = "~> 2026.11.0"
    }
    onepassword = {
      source  = "1Password/onepassword"
      version = "~> 3.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}
