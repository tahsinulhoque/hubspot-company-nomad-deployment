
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
        image = "prom/prometheus:latest"
        ports = ["http"]

        args = [
          "--config.file=/etc/prometheus/prometheus.yml",
          "--storage.tsdb.path=/prometheus"
        ]

        volumes = [
          "local/prometheus.yml:/etc/prometheus/prometheus.yml:ro"
        ]
      }

      template {
        destination = "local/prometheus.yml"
        change_mode = "restart"

        data = <<-EOF
global:
  scrape_interval: 15s

scrape_configs:
  - job_name: "prometheus"
    static_configs:
      - targets: ["localhost:9090"]

  - job_name: "nomad"
    metrics_path: "/v1/metrics"
    params:
      format: ["prometheus"]
    static_configs:
      - targets: ["172.23.28.192:4646"]

  - job_name: "consul"
    metrics_path: "/v1/agent/metrics"
    params:
      format: ["prometheus"]
    static_configs:
      - targets: ["172.23.28.192:8500"]

  - job_name: "hubspot-company"
    metrics_path: "/metrics"
    static_configs:
      - targets: ["172.23.28.192:5104"]

  - job_name: "node-exporter"
    static_configs:
      - targets: ["172.23.28.192:9100"]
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
