
job "alloy" {
  datacenters = ["dc1"]
  type        = "service"

  group "alloy" {
    count = 1

    task "alloy" {
      driver = "docker"

      config {
        image        = "grafana/alloy:v1.12.2"
        network_mode = "host"

        args = [
          "run",
          "/etc/alloy/config.alloy",
          "--server.http.listen-addr=0.0.0.0:12345"
        ]

        volumes = [
          "/var/run/docker.sock:/var/run/docker.sock",
          "/mnt/c/Users/DCL/Desktop/hubspot-company-nomad-deployment/monitoring/alloy/config.alloy:/etc/alloy/config.alloy:ro"
        ]
      }

      resources {
        cpu    = 300
        memory = 256
      }
    }
  }
}
