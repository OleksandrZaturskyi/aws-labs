# 06. DynamoDB: keys, Query vs Scan, global secondary index

## Goal
Choose a table's primary key from the questions it has to answer, see what it costs to ask a question the key doesn't cover, and cover that question with a global secondary index.

## Reading
- [Amazon DynamoDB](https://tutorialsdojo.com/amazon-dynamodb/) (Tutorials Dojo): primary key, Query vs Scan, LSI vs GSI
- [Core components](https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/HowItWorks.CoreComponents.html): partition key and sort key
- [Best practices for sort keys](https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/bp-sort-keys.html)
- [Key condition expressions](https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/Query.KeyConditionExpressions.html), [filter expressions](https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/Query.FilterExpression.html), [Scan](https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/Scan.html)
- [Global secondary indexes](https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/GSI.html)
- [Read and write units](https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/read-write-operations.html)

## Names
`cleanup.sh` and `load-items.sh` rely on the table name `lab-postings`. On-demand mode, region `eu-north-1`.

## Data
[`make-items.mjs`](make-items.mjs) builds 100 job postings of about 1 KB: `postingId`, `company`, `title`, `postedAt` (`YYYY-MM-DD`), `description` and, on some of them, `status` (`applied` or `skipped`). [`load-items.sh`](load-items.sh) builds them and writes them to the table in batches of 25.

## Files
- `goal-1/`, `goal-2/`, `goal-3/`: one folder per goal with its scripts and values
- `output.log` in each folder: the raw output of the commands, IDs redacted
- in the lab folder: what all goals share (`make-items.mjs`, `load-items.sh`, `cleanup.sh`)

## Goals
1. One `Query` without a filter returns a company's postings for December 2026, newest first
   - the table exists with the chosen key, and all 100 postings are in it
   - the query for `acme` returns every December posting in the right order
2. Find every posting with `status = applied` without changing the table, and find out what it costs
3. Get the same postings, newest first, with one `Query`, and compare the cost with goal 2

## Predictions
<!-- my answers before trying, one line each -->
1. Which key, and why?
   - First: partition key `postingId` because it is unique, sort key `postedAt` for the range query
   - Then: `postingId` combined with `company` as the partition key
   - Revised before creating the table: partition key `company`, sort key `postedAt#postingId`. `company` + `postedAt` alone is not unique, and a second item with the same key overwrites the first
2. How many items does the search for `status = applied` read and return without an index?
   - Reads all of them and most likely returns all of them too: it can return up to 1 MB
3. How many items get into an index on `status`?
   - Only the ones with the needed status

## What I saw
Labels: see the [sources legend](../README.md#sources-legend).

### Goal 1: the key and one Query

- `make-items.mjs` adds `postedAtPostingId` (`2026-12-16#p-035`): the date first, so ranges and order work, and the posting ID makes the key unique
- 🔬 After loading, `scan --select COUNT` returned `Count: 100`: nothing was overwritten
- 🔬 [`query-december.sh`](goal-1/query-december.sh) returned all 8 December postings of `acme`, newest first (`--no-scan-index-forward`), `Count: 8`, `ScannedCount: 8`, `CapacityUnits: 1.0`
- 📘 Why 1.0: for a Query, "DynamoDB computes the total size of all items. DynamoDB then rounds up the size to the next 4 KB boundary", and an eventually consistent read costs half a unit per 4 KB ([read and write units](https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/read-write-operations.html)). 8 items are about 7.6 KB → 8 KB → 2 × 0.5
- 🔬 `--projection-expression` made the output short, not cheap: the two returned attributes are far below 4 KB (that would be 0.5), so the full items were counted
- Mistakes on the way: values written inside the expression instead of `:placeholders`, `gte` instead of `>=`, values without a type (`{"S": ...}`), placeholder names without the colon in the JSON file, a value after a boolean CLI flag

### Goal 2: a search the key doesn't cover

- [`find-applied.ts`](goal-2/find-applied.ts), the same call on the CLI: [`find-applied.sh`](goal-2/find-applied.sh)
- 🔬 `Scan` with `FilterExpression` on `status`: `Count: 10`, `ScannedCount: 100`, `CapacityUnits: 13`. With a wrong filter value that matched nothing: `Count: 0`, the same 100 and 13
- 📘 "A filter expression is applied after a Query finishes, but before the results are returned" ([filter expressions](https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/Query.FilterExpression.html)); for a Scan, "DynamoDB considers the size of the items that are evaluated, not the size of the items returned" ([read and write units](https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/read-write-operations.html)). The filter saves traffic, not capacity
- 🔬 The document client takes plain values: `{ S: 'applied' }` was compared as a map, matched nothing and raised no error
- `#name` stands for an attribute name (`ExpressionAttributeNames`), `:value` for a value (`ExpressionAttributeValues`)
- Prediction 2 check: reads all 100 ✓, returns all 100 ✗ (only the 10 that match)
- The first data set put every `applied` posting into one company; the generator was changed after this goal, so the counts above are for the old data

### Goal 3: a global secondary index

- [`index.json`](goal-3/index.json), created by [`create-index.sh`](goal-3/create-index.sh): partition key `status`, sort key `postedAtPostingId`, projection `ALL`
- [`find-applied.ts`](goal-3/find-applied.ts), the same call on the CLI: [`find-applied.sh`](goal-3/find-applied.sh)
- 🔬 One `Query` through the index: all 11 `applied` postings of all five companies, newest first, `Count: 11`, `ScannedCount: 11`, `CapacityUnits: 1.5` against 13 for the `Scan` in goal 2
- Cost prediction 1.5 ✓: 11 items of about 950 bytes are about 10.4 KB → 12 KB → 3 × 0.5
- 🔬 A query before the index was ready failed with `ValidationException: Cannot read from backfilling global secondary index`. So in a real project the index goes first, and the code that uses it is released only after `IndexStatus` is `ACTIVE`
- 🔬 The whole index holds 22 items out of 100: 11 `applied` and 11 `skipped`. The 78 postings without `status` are not in it
- 📘 "A global secondary index only tracks data items where its key attributes actually exist" ([GSI](https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/GSI.html))
- Prediction 3 check: not all 100 ✓, "only the ones with the needed status" ✗: the index doesn't know which status will be queried, it takes every item that has the attribute

## Takeaways
- 📘 A partition key doesn't have to be unique, only the pair with the sort key does: "it's possible for multiple items to have the same partition key value" ([core components](https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/HowItWorks.CoreComponents.html)). Pick the key from the query: what is always known exactly goes to the partition key, the range and the order go to the sort key
- 🔬 Dates inside a string key need a fixed width: with `2026-12-1` as the start of the range, 4 of 8 postings disappeared without an error, because strings are compared byte by byte
- 🔬 A filter and a projection make the response smaller, not cheaper: a `Scan` cost 13 units whether it returned 0 or 10 items
- 🔬 The same question through a GSI cost 1.5 units instead of 13, and the gap grows with the table
- 📘 A GSI is sparse: items without its key attributes are not in it. DynamoDB has no partial index like PostgreSQL's `WHERE`; writing an attribute only on the items that matter gives the same effect, but the code has to maintain it
- 📘 "Queries on global secondary indexes support eventual consistency only" ([secondary indexes](https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/SecondaryIndexes.html))
- 🔬 Release order: create the index, wait for `ACTIVE`, then deploy the code that reads it

## Cleanup
Run [`cleanup.sh`](cleanup.sh) with the lab credentials (`AWS_PROFILE=lab ./cleanup.sh`) or in AWS CloudShell. It deletes the table together with its indexes.

🔬 Ran 22.12.2026: table deleted.
