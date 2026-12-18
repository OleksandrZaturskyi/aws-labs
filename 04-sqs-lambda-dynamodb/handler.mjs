import { DynamoDBClient } from '@aws-sdk/client-dynamodb';
import { DynamoDBDocumentClient, PutCommand } from '@aws-sdk/lib-dynamodb';

const client = DynamoDBDocumentClient.from(new DynamoDBClient({}));

export const handler = async (event) => {
  console.log(JSON.stringify(event));

  for (const record of event.Records) {
    const order = JSON.parse(record.body);

    await client.send(new PutCommand({ TableName: 'lab-orders', Item: order }));
  }
};
