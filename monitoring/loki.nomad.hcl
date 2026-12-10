
job "loki" {
  datacenters = ["dc1"]
  type        = "service"

  group "loki" {
    count = 1

    network {
      port "http" {
        static = 3100
        to     = 3100
      }
    }

    service {
      name     = "loki"
      provider = "consul"
      port     = "http"
    }

    task "loki" {
      driver = "docker"

      config {
        image = "grafana/loki:latest"
        ports = ["http"]
        args = [
          "-config.file=/etc/loki/local-config.yaml"
        ]

        volumes = [
          "local/loki-config.yaml:/etc/loki/local-config.yaml:ro"
        ]
      }

      template {
        destination = "local/loki-config.yaml"
        change_mode = "restart"

        data = <<-EOF
auth_enabled: false

server:
  http_listen_port: 3100

common:
  path_prefix: /loki
  storage:
    filesystem:
      chunks_directory: /loki/chunks
      rules_directory: /loki/rules
  replication_factor: 1
  ring:
    kvstore:
      store: inmemory

schema_config:
  configs:
    - from: "2024-01-01"
      store: tsdb
      object_store: filesystem
      schema: v13
      index:
        prefix: index_
        period: 24h

limits_config:
  allow_structured_metadata: true
EOF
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
