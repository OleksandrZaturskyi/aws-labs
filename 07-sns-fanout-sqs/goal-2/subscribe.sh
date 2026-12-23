#!/usr/bin/env bash
# The same as subscribe.ts on the CLI. The filter policy is an escaped JSON string inside the attributes.
set -euo pipefail

export AWS_REGION="${AWS_REGION:-eu-north-1}"
cd "$(dirname "$0")"

topic_arn=$(aws sns create-topic --name lab-orders-topic --query TopicArn --output text)
queue_url=$(aws sqs get-queue-url --queue-name lab-big-orders --query QueueUrl --output text)
queue_arn=$(aws sqs get-queue-attributes --queue-url "$queue_url" --attribute-names QueueArn \
  --query Attributes.QueueArn --output text)

mkdir -p ../out
jq '{FilterPolicyScope: "MessageBody", FilterPolicy: tojson}' filter-policy.json \
  > ../out/subscription-attributes.json

aws sns subscribe --topic-arn "$topic_arn" --protocol sqs --notification-endpoint "$queue_arn" \
  --attributes file://../out/subscription-attributes.json
