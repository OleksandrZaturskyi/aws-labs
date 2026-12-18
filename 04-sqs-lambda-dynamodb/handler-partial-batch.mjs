import { DynamoDBClient } from '@aws-sdk/client-dynamodb';
import { DynamoDBDocumentClient, PutCommand } from '@aws-sdk/lib-dynamodb';

const client = DynamoDBDocumentClient.from(new DynamoDBClient({}));

export const handler = async (event) => {
  console.log(JSON.stringify(event));

  const batchItemFailures = [];

  for (const record of event.Records) {
    try {
      const order = JSON.parse(record.body);

      await client.send(new PutCommand({ TableName: 'lab-orders', Item: order }));
    } catch (error) {
      console.error('failed', record.messageId, error);

      batchItemFailures.push({ itemIdentifier: record.messageId });
    }
  }

  return { batchItemFailures };
};
