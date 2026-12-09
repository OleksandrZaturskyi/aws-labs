#!/usr/bin/env bash
# Removes everything lab 01 created. Run in AWS CloudShell in the lab's region.
set -u

FUNCTION=lab-thumbnail
BUCKET=lab-thumbnail
QUEUE=lab-failed-events

# Read the execution role from the function itself: its name depends on how it was created.
ROLE=$(aws lambda get-function-configuration --function-name "$FUNCTION" --query Role --output text | sed 's#.*/##')

aws lambda delete-function --function-name "$FUNCTION"
aws s3 rb "s3://$BUCKET" --force

QUEUE_URL=$(aws sqs get-queue-url --queue-name "$QUEUE" --query QueueUrl --output text)
aws sqs delete-queue --queue-url "$QUEUE_URL"

aws logs delete-log-group --log-group-name "/aws/lambda/$FUNCTION"

# A role can't be deleted while policies are attached: detach them first.
# Check that no other function uses the role before running this part.
if [ -n "$ROLE" ]; then
  for POLICY in $(aws iam list-attached-role-policies --role-name "$ROLE" --query 'AttachedPolicies[].PolicyArn' --output text); do
    aws iam detach-role-policy --role-name "$ROLE" --policy-arn "$POLICY"

    case "$POLICY" in
      arn:aws:iam::aws:*) ;;
      *) aws iam delete-policy --policy-arn "$POLICY" ;;
    esac
  done

  for POLICY in $(aws iam list-role-policies --role-name "$ROLE" --query 'PolicyNames' --output text); do
    aws iam delete-role-policy --role-name "$ROLE" --policy-name "$POLICY"
  done

  aws iam delete-role --role-name "$ROLE"
  echo "deleted role $ROLE"
fi
