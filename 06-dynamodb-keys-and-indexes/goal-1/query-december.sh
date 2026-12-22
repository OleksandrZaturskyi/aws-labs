#!/usr/bin/env bash
# Goal 1: acme postings for December 2026, newest first.
set -eu

export AWS_PROFILE="${AWS_PROFILE:-lab}"
export AWS_REGION="${AWS_REGION:-eu-north-1}"

cd "$(dirname "$0")"

aws dynamodb query \
  --table-name lab-postings \
  --projection-expression "postedAt, postingId" \
  --key-condition-expression "company = :company and postedAtPostingId between :start and :end" \
  --expression-attribute-values file://query-values.json \
  --return-consumed-capacity TOTAL \
  --no-scan-index-forward
