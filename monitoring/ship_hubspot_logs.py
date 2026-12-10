
import json
import subprocess
import time
import urllib.request

CONTAINER = "web-c8157586-8491-c133-1c6e-38b424db2562"
LOKI_URL = "http://172.23.28.192:3100/loki/api/v1/push"

def push_log(line):
    payload = {
        "streams": [{
            "stream": {
                "job": "hubspot-company",
                "service": "hubspot-extraction-service",
                "environment": "staging"
            },
            "values": [[str(time.time_ns()), line]]
        }]
    }

    request = urllib.request.Request(
        LOKI_URL,
        data=json.dumps(payload).encode(),
        headers={"Content-Type": "application/json"},
        method="POST"
    )

    with urllib.request.urlopen(request, timeout=10) as response:
        return response.status

print("Starting HubSpot continuous log collection...")

process = subprocess.Popen(
    ["docker", "logs", "--follow", "--since", "1s", CONTAINER],
    stdout=subprocess.PIPE,
    stderr=subprocess.STDOUT,
    text=True,
    bufsize=1
)

try:
    for line in process.stdout:
        line = line.strip()
        if not line:
            continue

        try:
            push_log(line)
            print("Log sent to Loki")
        except Exception as error:
            print("Loki push failed:", error)

except KeyboardInterrupt:
    print("Log collection stopped.")

finally:
    process.terminate()
