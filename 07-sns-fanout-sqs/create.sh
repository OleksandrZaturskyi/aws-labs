#!/usr/bin/env bash
# Creates the topic and the two queues of lab 07, without subscriptions and without permissions.
# Usage: AWS_PROFILE=lab ./create.sh
set -euo pipefail

export AWS_REGION="${AWS_REGION:-eu-north-1}"

aws sns create-topic --name lab-orders-topic --query TopicArn --output text
aws sqs create-queue --queue-name lab-warehouse --query QueueUrl --output text
aws sqs create-queue --queue-name lab-big-orders --query QueueUrl --output text
