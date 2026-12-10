
job "node-exporter" {
  datacenters = ["dc1"]
  type        = "service"

  group "node-exporter" {
    count = 1

    network {
      mode = "host"

      port "metrics" {
        static = 9100
      }
    }

    service {
      name     = "node-exporter"
      provider = "consul"
      port     = "metrics"
    }

    task "node-exporter" {
      driver = "docker"

      config {
        image        = "prom/node-exporter:latest"
        network_mode = "bridge"
        ports        = ["metrics"]

        args = [
          "--path.procfs=/proc",
          "--path.sysfs=/sys",
          "--path.rootfs=/",
          "--collector.filesystem.mount-points-exclude=^/(sys|proc|dev|host|etc)($|/)"
        ]
      }

      resources {
        cpu    = 200
        memory = 128
      }
    }
  }
}
