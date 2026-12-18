#!/usr/bin/env bash
# Removes everything lab 04 created. Run with the lab credentials (e.g. AWS_PROFILE=lab)
# from any shell, or in AWS CloudShell; the region defaults to the lab's region.
set -u

export AWS_REGION="${AWS_REGION:-eu-north-1}"

FUNCTION=worker
ROLE=lab-worker-role
TABLE=lab-orders
QUEUES=(lab-orders lab-orders-dlq)

# The event source mapping first, so nothing polls the queue while it is being deleted.
for UUID in $(aws lambda list-event-source-mappings --function-name "$FUNCTION" \
  --query 'EventSourceMappings[].UUID' --output text); do
  aws lambda delete-event-source-mapping --uuid "$UUID" > /dev/null
  echo "deleted event source mapping $UUID"
done

aws lambda delete-function --function-name "$FUNCTION" && echo "deleted function $FUNCTION"
aws logs delete-log-group --log-group-name "/aws/lambda/$FUNCTION" && echo "deleted log group"

for QUEUE in "${QUEUES[@]}"; do
  URL=$(aws sqs get-queue-url --queue-name "$QUEUE" --query QueueUrl --output text 2> /dev/null)

  if [ -n "$URL" ]; then
    aws sqs delete-queue --queue-url "$URL"
    echo "deleted queue $QUEUE"
  fi
done

aws dynamodb delete-table --table-name "$TABLE" > /dev/null && echo "deleted table $TABLE"

# A role can be deleted only after its inline policies are deleted and managed ones detached.
for POLICY in $(aws iam list-role-policies --role-name "$ROLE" --query 'PolicyNames[]' --output text); do
  aws iam delete-role-policy --role-name "$ROLE" --policy-name "$POLICY"
done

for POLICY in $(aws iam list-attached-role-policies --role-name "$ROLE" \
  --query 'AttachedPolicies[].PolicyArn' --output text); do
  aws iam detach-role-policy --role-name "$ROLE" --policy-arn "$POLICY"
done

aws iam delete-role --role-name "$ROLE" && echo "deleted role $ROLE"
