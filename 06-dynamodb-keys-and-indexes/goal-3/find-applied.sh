#!/usr/bin/env bash
# Goal 3 on the CLI, the same call as find-applied.ts.
# The projection only shortens the output, the cost stays the same.
set -eu

export AWS_PROFILE="${AWS_PROFILE:-lab}"
export AWS_REGION="${AWS_REGION:-eu-north-1}"

aws dynamodb query \
  --table-name lab-postings \
  --index-name status-postedAtPostingId \
  --key-condition-expression "#status = :status" \
  --projection-expression "postedAt, company, postingId" \
  --expression-attribute-names '{"#status": "status"}' \
  --expression-attribute-values '{":status": {"S": "applied"}}' \
  --no-scan-index-forward \
  --return-consumed-capacity TOTAL
