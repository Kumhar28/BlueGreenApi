#!/bin/bash
# scripts/deploy.sh — runs inside CodeBuild, deploys to EC2 via SSM
set -euo pipefail

INSTANCE_ID="${EC2_INSTANCE_ID}"   # set in CodeBuild environment variable
REGION="us-east-1"

echo '==> Copying artifact to EC2 via SSM...'
# Package artifact as tar and upload to S3 first
tar -czf /tmp/app.tar.gz -C $CODEBUILD_SRC_DIR .
aws s3 cp /tmp/app.tar.gz s3://${ARTIFACT_BUCKET}/deploy/app.tar.gz

echo '==> Running deploy commands on EC2 via SSM Run Command...'
CMD_ID=$(aws ssm send-command \
  --instance-ids "$INSTANCE_ID" \
  --document-name "AWS-RunShellScript" \
  --region "$REGION" \
  --parameters 'commands=[
    "aws s3 cp s3://${ARTIFACT_BUCKET}/deploy/app.tar.gz /tmp/app.tar.gz",
    "rm -rf /opt/bluegreen/green/*",
    "tar -xzf /tmp/app.tar.gz -C /opt/bluegreen/green/",
    "sudo systemctl restart bluegreen-green",
    "sleep 5",
    "HTTP=$(curl -s -o /dev/null -w \'%{http_code}\' http://localhost:5001/health)",
    "if [ \"$HTTP\" = \'200\' ]; then echo HEALTH_OK; else echo HEALTH_FAIL; exit 1; fi",
    "sudo sed -i \'s/127.0.0.1:500[01]/127.0.0.1:5001/\' /etc/nginx/conf.d/bluegreen.conf",
    "sudo nginx -t && sudo systemctl reload nginx",
    "echo DEPLOY_COMPLETE"
  ]' \
  --query 'Command.CommandId' --output text)

echo "SSM Command ID: $CMD_ID"

# Wait for command to complete
for i in $(seq 1 20); do
  STATUS=$(aws ssm get-command-invocation \
    --command-id "$CMD_ID" --instance-id "$INSTANCE_ID" \
    --region "$REGION" \
    --query 'Status' --output text 2>/dev/null || echo Pending)
  echo "Attempt $i: $STATUS"
  if [ "$STATUS" = 'Success' ]; then echo 'Deploy succeeded!'; exit 0; fi
  if [ "$STATUS" = 'Failed' ];  then echo 'Deploy FAILED - rolling back...'; break; fi
  sleep 10
done

# Rollback: switch nginx back to blue
echo '==> ROLLBACK: switching nginx back to Blue (port 5000)'
aws ssm send-command \
  --instance-ids "$INSTANCE_ID" \
  --document-name "AWS-RunShellScript" \
  --region "$REGION" \
  --parameters 'commands=[
    "sudo sed -i \'s/127.0.0.1:5001/127.0.0.1:5000/\' /etc/nginx/conf.d/bluegreen.conf",
    "sudo nginx -t && sudo systemctl reload nginx",
    "echo ROLLBACK_COMPLETE"
  ]'

exit 1   # fail the CodeBuild job so pipeline shows red
