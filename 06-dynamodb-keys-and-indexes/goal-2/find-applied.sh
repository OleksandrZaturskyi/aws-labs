#!/usr/bin/env bash
# Goal 2 on the CLI, the same call as find-applied.ts.
# The projection only shortens the output, the cost stays the same.
set -eu

export AWS_PROFILE="${AWS_PROFILE:-lab}"
export AWS_REGION="${AWS_REGION:-eu-north-1}"

cd "$(dirname "$0")"

aws dynamodb scan \
  --table-name lab-postings \
  --filter-expression "#status = :status" \
  --projection-expression "postedAt, company, postingId" \
  --expression-attribute-names '{"#status": "status"}' \
  --expression-attribute-values '{":status": {"S": "applied"}}' \
  --return-consumed-capacity TOTAL
