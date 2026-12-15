
job "grafana" {
  datacenters = ["dc1"]
  type        = "service"

  group "grafana" {
    count = 1

    network {
      port "http" {
        static = 3000
        to     = 3000
      }
    }

    service {
      name     = "grafana"
      provider = "consul"
      port     = "http"
    }

    task "grafana" {
      driver = "docker"

      config {
        image = "grafana/grafana:12.3.1"
        ports = ["http"]

        volumes = [
          "/mnt/c/Users/DCL/Desktop/hubspot-company-nomad-deployment/monitoring/grafana/provisioning:/etc/grafana/provisioning:ro",
          "/mnt/c/Users/DCL/Desktop/hubspot-company-nomad-deployment/monitoring/grafana/dashboards:/var/lib/grafana/dashboards:ro"
        ]
      }

      template {
        data = <<-EOF
        {{ with nomadVar "nomad/jobs/grafana" }}
        GF_SECURITY_ADMIN_USER={{ .username }}
        GF_SECURITY_ADMIN_PASSWORD={{ .password }}
        {{ end }}
        EOF

        destination = "secrets/grafana.env"
        env         = true
      }

      resources {
        cpu    = 500
        memory = 512
      }
    }
  }
}
