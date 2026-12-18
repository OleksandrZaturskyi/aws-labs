import { ConditionalCheckFailedException, DynamoDBClient } from '@aws-sdk/client-dynamodb';
import { DynamoDBDocumentClient, PutCommand } from '@aws-sdk/lib-dynamodb';
import { setTimeout } from 'node:timers/promises';

const client = DynamoDBDocumentClient.from(new DynamoDBClient({}));

/** @type {import('aws-lambda').SQSHandler} */
export const handler = async (event) => {
  console.log(JSON.stringify(event));

  await setTimeout(45_000);

  const batchItemFailures = [];

  for (const record of event.Records) {
    try {
      const order = JSON.parse(record.body);

      await client.send(
        new PutCommand({
          TableName: 'lab-orders',
          Item: order,
          ConditionExpression: 'attribute_not_exists(orderId)',
        }),
      );
    } catch (error) {
      if (error instanceof ConditionalCheckFailedException) {
        console.log('duplicate', record.messageId);

        continue;
      }

      console.error('failed', record.messageId, error);

      batchItemFailures.push({ itemIdentifier: record.messageId });
    }
  }

  return { batchItemFailures };
};
