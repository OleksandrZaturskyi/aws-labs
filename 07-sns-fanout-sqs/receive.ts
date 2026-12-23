#!/usr/bin/env node
// Prints the messages of a queue without deleting them (they come back after the visibility timeout).
// Usage: node receive.ts lab-warehouse
import { ReceiveMessageCommand } from '@aws-sdk/client-sqs';
import { getQueue, sqsClient } from './clients.ts';

const queue = await getQueue(process.argv[2]!);
const { Messages = [] } = await sqsClient.send(
  new ReceiveMessageCommand({ QueueUrl: queue.url, MaxNumberOfMessages: 10, WaitTimeSeconds: 5 }),
);

console.log(`${Messages.length} message(s)`);

for (const message of Messages) console.log(message.Body);
