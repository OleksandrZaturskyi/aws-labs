#!/usr/bin/env bash
# Removes everything lab 06 created. Run with the lab credentials (e.g. AWS_PROFILE=lab)
# from any shell, or in AWS CloudShell; the region defaults to the lab's region.
set -u

export AWS_REGION="${AWS_REGION:-eu-north-1}"

TABLE=lab-postings

# The global secondary indexes are deleted together with the table.
aws dynamodb delete-table --table-name "$TABLE" > /dev/null && echo "deleted table $TABLE"
