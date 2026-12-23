#!/usr/bin/env node
// Goal 2: let the topic, and only this topic, write to the lab-big-orders queue.
import { SetQueueAttributesCommand } from '@aws-sdk/client-sqs';
import { getQueue, getTopicArn, sqsClient } from '../clients.ts';

const topicArn = await getTopicArn('lab-orders-topic');
const queue = await getQueue('lab-big-orders');

const policy = {
  Version: '2012-10-17',
  Statement: [
    {
      Effect: 'Allow',
      Principal: { Service: 'sns.amazonaws.com' },
      Action: 'sqs:SendMessage',
      Resource: queue.arn,
      Condition: { ArnLike: { 'aws:SourceArn': topicArn } },
    },
  ],
};

const result = await sqsClient.send(
  new SetQueueAttributesCommand({
    QueueUrl: queue.url,
    Attributes: { Policy: JSON.stringify(policy) },
  }),
);

console.log(result);
