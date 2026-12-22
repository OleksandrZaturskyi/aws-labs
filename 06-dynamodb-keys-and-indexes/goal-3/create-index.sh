#!/usr/bin/env bash
# Goal 3: add a global secondary index to lab-postings.
set -eu

export AWS_PROFILE="${AWS_PROFILE:-lab}"
export AWS_REGION="${AWS_REGION:-eu-north-1}"

cd "$(dirname "$0")"

aws dynamodb update-table \
  --table-name lab-postings \
  --attribute-definitions AttributeName=status,AttributeType=S AttributeName=postedAtPostingId,AttributeType=S \
  --global-secondary-index-updates file://index.json
