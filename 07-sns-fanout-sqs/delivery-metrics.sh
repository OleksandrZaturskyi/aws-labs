#!/usr/bin/env bash
# What SNS did with the messages of the topic in the last 3 hours, from CloudWatch.
# Usage: ./delivery-metrics.sh
set -euo pipefail

export AWS_PROFILE="${AWS_PROFILE:-lab}"
export AWS_REGION="${AWS_REGION:-eu-north-1}"

end=$(date -u +%s)
start=$((end - 3 * 3600))

for metric in NumberOfMessagesPublished NumberOfNotificationsDelivered \
  NumberOfNotificationsFailed NumberOfNotificationsFilteredOut-MessageBody; do
  echo "$metric"
  aws cloudwatch get-metric-statistics --namespace AWS/SNS --metric-name "$metric" \
    --dimensions Name=TopicName,Value=lab-orders-topic \
    --start-time "$start" --end-time "$end" --period 300 --statistics Sum \
    --query 'sort_by(Datapoints, &Timestamp)[].[Timestamp, Sum]' --output text
done
