#############################
# Shared data sources
#############################

data "authentik_flow" "default_authorization" {
  slug = "default-provider-authorization-implicit-consent"
}

data "authentik_flow" "default_invalidation" {
  slug = "default-provider-invalidation-flow"
}


# Individual OAuth2 scope mappings for OIDC providers
data "authentik_property_mapping_provider_scope" "openid" {
  name = "authentik default OAuth Mapping: OpenID 'openid'"
}

# Authentik's default email mapping always sends email_verified as false, and
# some apps reject or won't match an account to an unverified email. Users here
# are created by the admin, so their emails count as verified.
resource "authentik_property_mapping_provider_scope" "email" {
  name       = "OpenID 'email' (verified)"
  scope_name = "email"
  expression = <<-EOF
    return {
        "email": request.user.email,
        "email_verified": True,
    }
  EOF
}

data "authentik_property_mapping_provider_scope" "profile" {
  name = "authentik default OAuth Mapping: OpenID 'profile'"
}

# Signing key for OAuth2 providers
data "authentik_certificate_key_pair" "self_signed" {
  name = "authentik Self-signed Certificate"
}

# Kubernetes service connection for outpost
data "authentik_service_connection_kubernetes" "local" {
  name = "Local Kubernetes Cluster"
}
