#!/usr/bin/env node
// Goal 2: subscribe lab-big-orders to the topic, only for orders with a total of 1000 or more.
import { SubscribeCommand } from '@aws-sdk/client-sns';
import { getQueue, getTopicArn, snsClient } from '../clients.ts';

const topicArn = await getTopicArn('lab-orders-topic');
const queue = await getQueue('lab-big-orders');

const result = await snsClient.send(
  new SubscribeCommand({
    TopicArn: topicArn,
    Endpoint: queue.arn,
    Protocol: 'sqs',
    Attributes: {
      FilterPolicyScope: 'MessageBody',
      FilterPolicy: JSON.stringify({ total: [{ numeric: ['>=', 1000] }] }),
    },
  }),
);

console.log(result);
