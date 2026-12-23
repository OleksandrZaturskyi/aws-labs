#!/usr/bin/env bash
# Removes everything lab 07 created. Run with the lab credentials (e.g. AWS_PROFILE=lab)
# from any shell, or in AWS CloudShell; the region defaults to the lab's region.
set -u

export AWS_REGION="${AWS_REGION:-eu-north-1}"

TOPIC=lab-orders-topic
QUEUES=(lab-warehouse lab-big-orders)

topic_arn=$(aws sns list-topics --query "Topics[?ends_with(TopicArn, ':${TOPIC}')].TopicArn" --output text)

if [ -n "$topic_arn" ]; then
  # Deleted one by one: subscriptions are separate resources with their own ARNs.
  for subscription_arn in $(aws sns list-subscriptions-by-topic --topic-arn "$topic_arn" \
    --query 'Subscriptions[].SubscriptionArn' --output text); do
    aws sns unsubscribe --subscription-arn "$subscription_arn" && echo "deleted a subscription"
  done

  aws sns delete-topic --topic-arn "$topic_arn" && echo "deleted topic $TOPIC"
fi

for queue in "${QUEUES[@]}"; do
  queue_url=$(aws sqs get-queue-url --queue-name "$queue" --query QueueUrl --output text) || continue
  aws sqs delete-queue --queue-url "$queue_url" && echo "deleted queue $queue"
done
