#!/usr/bin/env node
// Goal 2: publish an order with the given ID and total.
// Usage: ./publish.ts o-3 120
import { PublishCommand } from '@aws-sdk/client-sns';
import { getTopicArn, snsClient } from '../clients.ts';

const [orderId, total] = process.argv.slice(2);
const topicArn = await getTopicArn('lab-orders-topic');
const order = { orderId, total: Number(total) };

const result = await snsClient.send(
  new PublishCommand({ TopicArn: topicArn, Message: JSON.stringify(order) }),
);

console.log(order, result.MessageId);
