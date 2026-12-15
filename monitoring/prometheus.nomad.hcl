
job "prometheus" {
  datacenters = ["dc1"]
  type        = "service"

  group "prometheus" {
    count = 1

    network {
      port "http" {
        static = 9090
        to     = 9090
      }
    }

    service {
      name     = "prometheus"
      provider = "consul"
      port     = "http"
    }

    task "prometheus" {
      driver = "docker"

      config {
        image = "prom/prometheus:v3.13.7"
        ports = ["http"]

        args = [
          "--config.file=/etc/prometheus/prometheus.yml",
          "--storage.tsdb.path=/prometheus",
          "--web.enable-lifecycle"
        ]

        volumes = [
          "/mnt/c/Users/DCL/Desktop/hubspot-company-nomad-deployment/monitoring/prometheus.yml:/etc/prometheus/prometheus.yml:ro",
          "/mnt/c/Users/DCL/Desktop/hubspot-company-nomad-deployment/monitoring/alerts.yml:/etc/prometheus/alerts.yml:ro"
        ]
      }

      resources {
        cpu    = 500
        memory = 512
      }
    }

    ephemeral_disk {
      size = 500
    }
  }
}
