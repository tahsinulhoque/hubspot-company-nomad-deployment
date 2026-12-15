
job "hubspot-company" {
  datacenters = ["dc1"]
  type        = "service"

  group "hubspot-company" {
    count = 1

    network {
      port "http" {
        static = 5104
        to     = 5104
      }
    }

    service {
      name     = "hubspot-company"
      provider = "consul"
      port     = "http"

      check {
        name     = "hubspot-company-health"
        type     = "http"
        path     = "/scan/health"
        interval = "10s"
        timeout  = "2s"
      }
    }

    task "web" {
      driver = "docker"

      config {
        image      = "tahsinuldev/hubspot-company-nomad-deployment:staging-v2"
        ports      = ["http"]
        force_pull = true
      }

      env {
        FLASK_ENV = "staging"
      }

      template {
        data = <<-EOF
        {{ with nomadVar "nomad/jobs/hubspot-company" }}
        DATABASE_URL={{ .DATABASE_URL }}
        {{ end }}
        EOF

        destination = "secrets/database.env"
        env         = true
      }

      resources {
        cpu    = 500
        memory = 768
      }
    }
  }
}
