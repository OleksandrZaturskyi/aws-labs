#!/usr/bin/env bash
# Builds the items and writes them to the lab table in batches.
# Prints what DynamoDB did not accept: an empty UnprocessedItems means the whole batch was taken.
set -eu

export AWS_REGION="${AWS_REGION:-eu-north-1}"

cd "$(dirname "$0")"
node make-items.mjs

for FILE in out/batch-*.json; do
  echo "loading $FILE"
  aws dynamodb batch-write-item --request-items "file://$FILE" --output json
done
