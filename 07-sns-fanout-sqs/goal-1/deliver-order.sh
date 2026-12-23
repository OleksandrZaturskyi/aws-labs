#!/usr/bin/env bash
# The same as allow-sns.ts, subscribe.ts and publish.ts on the CLI.
set -euo pipefail

export AWS_REGION="${AWS_REGION:-eu-north-1}"
cd "$(dirname "$0")"

topic_arn=$(aws sns create-topic --name lab-orders-topic --query TopicArn --output text)
queue_url=$(aws sqs get-queue-url --queue-name lab-warehouse --query QueueUrl --output text)
queue_arn=$(aws sqs get-queue-attributes --queue-url "$queue_url" --attribute-names QueueArn \
  --query Attributes.QueueArn --output text)

# The policy goes to SQS as an escaped JSON string, so it is rendered from the readable file.
mkdir -p ../out
jq --arg queue "$queue_arn" --arg topic "$topic_arn" \
  '.Statement[0].Resource = $queue
   | .Statement[0].Condition.ArnLike["aws:SourceArn"] = $topic
   | {Policy: tojson}' queue-policy.json > ../out/queue-attributes.json
aws sqs set-queue-attributes --queue-url "$queue_url" --attributes file://../out/queue-attributes.json

aws sns subscribe --topic-arn "$topic_arn" --protocol sqs --notification-endpoint "$queue_arn"
aws sns publish --topic-arn "$topic_arn" --message file://order.json
