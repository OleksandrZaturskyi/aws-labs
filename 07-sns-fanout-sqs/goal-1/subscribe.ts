#!/usr/bin/env node
// Goal 1: subscribe the lab-warehouse queue to the topic.
import { SubscribeCommand } from '@aws-sdk/client-sns';
import { getQueue, getTopicArn, snsClient } from '../clients.ts';

const topicArn = await getTopicArn('lab-orders-topic');
const queue = await getQueue('lab-warehouse');

const result = await snsClient.send(
  new SubscribeCommand({
    TopicArn: topicArn,
    Protocol: 'sqs',
    Endpoint: queue.arn,
  }),
);

console.log(result);
