#!/usr/bin/env bash
# Turns a readable policy file into the attributes file that `aws sqs set-queue-attributes`
# expects (the policy as an escaped JSON string), with the real DLQ ARN taken from AWS.
# Usage: ./make-attributes.sh  ->  out/redrive-attributes.json
set -euo pipefail

cd "$(dirname "$0")"

dlq_url=$(aws sqs get-queue-url --queue-name lab-orders-dlq --query QueueUrl --output text)
dlq_arn=$(aws sqs get-queue-attributes --queue-url "$dlq_url" --attribute-names QueueArn \
  --query Attributes.QueueArn --output text)

mkdir -p out
jq --arg arn "$dlq_arn" '{RedrivePolicy: (.deadLetterTargetArn = $arn | tojson)}' \
  redrive-policy.json > out/redrive-attributes.json

echo "out/redrive-attributes.json:"
cat out/redrive-attributes.json
