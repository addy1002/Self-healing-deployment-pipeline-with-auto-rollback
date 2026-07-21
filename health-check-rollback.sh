#!/bin/bash

DEPLOYMENT_NAME="shd-app"
APP_URL="http://<your-loadbalancer-url>/health"
MAX_RETRIES=5
RETRY_INTERVAL=6

echo "Waiting for rollout to complete..."
kubectl rollout status deployment/$DEPLOYMENT_NAME --timeout=90s

if [ $? -ne 0 ]; then
    echo "Rollout failed/stuck - rolling back"
    kubectl rollout undo deployment/$DEPLOYMENT_NAME
    exit 1
fi

echo "Running health checks..."
success=false
for i in $(seq 1 $MAX_RETRIES); do
    STATUS_CODE=$(curl -s -o /dev/null -w "%{http_code}" $APP_URL)
    echo "Attempt $i: $STATUS_CODE"
    if [ "$STATUS_CODE" == "200" ]; then
        success=true
        break
    fi
    sleep $RETRY_INTERVAL
done

if [ "$success" = true ]; then
    echo "Deployment healthy."
    exit 0
else
    echo "Health check failed. Rolling back..."
    kubectl rollout undo deployment/$DEPLOYMENT_NAME
    kubectl rollout status deployment/$DEPLOYMENT_NAME --timeout=90s
    echo "Rollback complete."
    exit 1
fi
