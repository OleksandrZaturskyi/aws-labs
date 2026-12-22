// Builds 100 job postings and writes them to out/batch-<n>.json, ready for `aws dynamodb batch-write-item`.
import { mkdirSync, writeFileSync } from 'node:fs';

const TABLE = 'lab-postings';
const COMPANIES = ['acme', 'globex', 'initech', 'umbrella', 'wayne'];
const TITLES = [
  'Senior Backend Engineer',
  'Node.js Developer',
  'Platform Engineer',
  'Full Stack Engineer',
];
const BATCH_SIZE = 25;
const DAY_MS = 24 * 60 * 60 * 1000;

// Attributes computed for the keys go here; the table's key schema decides which ones are needed.
const getKeyAttributes = (posting) => ({
  postedAtPostingId: `${posting.postedAt}#${posting.postingId}`,
});

const getStatus = (number) => {
  if (number % 9 === 3) return 'applied';
  if (number % 9 === 6) return 'skipped';

  return undefined;
};

const buildPosting = (number) => {
  const day = (number * 7) % 50;
  const status = getStatus(number);

  return {
    postingId: `p-${String(number).padStart(3, '0')}`,
    company: COMPANIES[number % COMPANIES.length],
    title: TITLES[number % TITLES.length],
    postedAt: new Date(Date.UTC(2026, 10, 1) + day * DAY_MS).toISOString().slice(0, 10),
    description: 'Lorem ipsum dolor sit amet. '.repeat(30),
    ...(status && { status }),
  };
};

const toDynamoItem = (posting) =>
  Object.fromEntries(Object.entries(posting).map(([name, value]) => [name, { S: value }]));

const postings = Array.from({ length: 100 }, (_, index) => buildPosting(index + 1));

const requests = postings.map((posting) => ({
  PutRequest: { Item: toDynamoItem({ ...posting, ...getKeyAttributes(posting) }) },
}));

mkdirSync(new URL('out/', import.meta.url), { recursive: true });

for (let start = 0; start < requests.length; start += BATCH_SIZE) {
  const file = `out/batch-${start / BATCH_SIZE + 1}.json`;

  writeFileSync(
    new URL(file, import.meta.url),
    JSON.stringify({ [TABLE]: requests.slice(start, start + BATCH_SIZE) }, null, 2),
  );
  console.log(`wrote ${file}`);
}
