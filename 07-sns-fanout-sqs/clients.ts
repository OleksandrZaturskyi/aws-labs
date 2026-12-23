// Shared by all goals: the clients and the lookups of the real ARNs and URLs by name.
import { CreateTopicCommand, SNSClient } from '@aws-sdk/client-sns';
import { GetQueueAttributesCommand, GetQueueUrlCommand, SQSClient } from '@aws-sdk/client-sqs';

const config = { region: 'eu-north-1', profile: 'lab' };

export const snsClient = new SNSClient(config);
export const sqsClient = new SQSClient(config);

/** CreateTopic returns the ARN of the existing topic when the name is already taken. */
export async function getTopicArn(name: string) {
  const { TopicArn } = await snsClient.send(new CreateTopicCommand({ Name: name }));

  return TopicArn!;
}

export async function getQueue(name: string) {
  const { QueueUrl } = await sqsClient.send(new GetQueueUrlCommand({ QueueName: name }));
  const { Attributes } = await sqsClient.send(
    new GetQueueAttributesCommand({ QueueUrl, AttributeNames: ['QueueArn'] }),
  );

  return { url: QueueUrl!, arn: Attributes!.QueueArn! };
}
