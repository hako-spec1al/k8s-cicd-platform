# send a request to the health endpoint every second to check if the rollout has completed
while true; do curl -s -o /dev/null -w "%{http_code}\n" -H "Host: platform-dev.local" http://localhost/health; sleep 1; done

# Restart the deployment and wait for it to complete
kubectl rollout restart deployment/platform-api-dev-platform-api -n platform-dev
kubectl rollout status deployment/platform-api-dev-platform-api -n platform-dev