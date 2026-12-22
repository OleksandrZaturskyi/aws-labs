#!/usr/bin/env node
// Goal 2: every posting with status = applied, all companies, the table unchanged.
import { DynamoDBClient } from '@aws-sdk/client-dynamodb';
import { DynamoDBDocumentClient, ScanCommand } from '@aws-sdk/lib-dynamodb';

const documentClient = DynamoDBDocumentClient.from(
  new DynamoDBClient({ region: 'eu-north-1', profile: 'lab' }),
);

(async () => {
  const command = new ScanCommand({
    TableName: 'lab-postings',
    FilterExpression: '#S = :status',
    ExpressionAttributeValues: { ':status': 'applied' },
    ExpressionAttributeNames: { '#S': 'status' },
    ReturnConsumedCapacity: 'TOTAL',
    ProjectionExpression: 'postingId',
  });

  console.log(await documentClient.send(command));
})();
