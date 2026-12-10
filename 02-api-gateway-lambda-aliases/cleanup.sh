#!/usr/bin/env bash
# Removes everything lab 02 created. Run in AWS CloudShell in the lab's region.
set -u

FUNCTION=lab-api
API=aws-lab-1
ROLE=lab-api-role

API_ID=$(aws apigateway get-rest-apis --query "items[?name=='$API'].id" --output text)

if [ -n "$API_ID" ]; then
  aws apigateway delete-rest-api --rest-api-id "$API_ID"
  echo "deleted API $API_ID"
fi

# Deleting the function also deletes its versions, aliases and resource policy.
aws lambda delete-function --function-name "$FUNCTION"
aws logs delete-log-group --log-group-name "/aws/lambda/$FUNCTION"

for POLICY in $(aws iam list-attached-role-policies --role-name "$ROLE" --query 'AttachedPolicies[].PolicyArn' --output text); do
  aws iam detach-role-policy --role-name "$ROLE" --policy-arn "$POLICY"
done

aws iam delete-role --role-name "$ROLE"
echo "deleted role $ROLE"
