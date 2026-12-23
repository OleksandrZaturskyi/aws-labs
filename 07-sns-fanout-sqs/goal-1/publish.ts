#!/usr/bin/env node
// Goal 1: publish one "order created" event to the topic.
import { PublishCommand } from '@aws-sdk/client-sns';
import { getTopicArn, snsClient } from '../clients.ts';

const topicArn = await getTopicArn('lab-orders-topic');
const order = { orderId: 'o-2', total: 120 };

// TODO: publish the order as JSON with PublishCommand and print the result
const result = await snsClient.send(
  new PublishCommand({ TopicArn: topicArn, Message: JSON.stringify(order) }),
);

console.log(result);
