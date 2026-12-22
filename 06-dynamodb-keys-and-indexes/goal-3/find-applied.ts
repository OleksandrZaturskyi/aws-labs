#!/usr/bin/env node
// Goal 3: every posting with status = applied, newest first, one Query through the index.
import { DynamoDBClient } from '@aws-sdk/client-dynamodb';
import { DynamoDBDocumentClient, QueryCommand } from '@aws-sdk/lib-dynamodb';

const documentClient = DynamoDBDocumentClient.from(
  new DynamoDBClient({ region: 'eu-north-1', profile: 'lab' }),
);

(async () => {
  const command = new QueryCommand({
    TableName: 'lab-postings',
    KeyConditionExpression: '#S = :status',
    IndexName: 'status-postedAtPostingId',
    ExpressionAttributeValues: { ':status': 'applied' },
    ExpressionAttributeNames: { '#S': 'status' },
    ReturnConsumedCapacity: 'TOTAL',
    ScanIndexForward: false,
  });

  console.log(await documentClient.send(command));
})();
