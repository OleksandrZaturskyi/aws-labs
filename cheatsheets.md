# Cheat sheets for DVA-C03

Links to [Tutorials Dojo AWS cheat sheets](https://tutorialsdojo.com/links-to-all-aws-cheat-sheets/) sorted for AWS Certified Developer - Associate (DVA-C03). Only links: the cheat sheets themselves belong to Tutorials Dojo. Priority comes from the exam guide domains and from my first practice test (07.12.2026).

## Tier 1: read first, know in depth

| Cheat sheet | Why |
|---|---|
| [AWS Lambda](https://tutorialsdojo.com/aws-lambda/) | domain 1.2; most misses in my first practice test |
| [Amazon API Gateway](https://tutorialsdojo.com/amazon-api-gateway/) | 502 vs 504, stages, proxy vs custom integration |
| [Amazon DynamoDB](https://tutorialsdojo.com/amazon-dynamodb/) | keys, Query vs Scan, indexes, Streams, DAX |
| [Amazon S3](https://tutorialsdojo.com/amazon-s3/) | events, presigned URL, SSE-S3/KMS/C |
| [AWS Identity and Access Management (IAM)](https://tutorialsdojo.com/aws-identity-and-access-management-iam/) | policies, roles, assume role |
| [AWS Key Management Service (KMS)](https://tutorialsdojo.com/aws-key-management-service-aws-kms/) | envelope encryption, data keys |
| [Amazon Cognito](https://tutorialsdojo.com/amazon-cognito/) | user pools, identity pools |
| [AWS Secrets Manager](https://tutorialsdojo.com/aws-secrets-manager/) | rotation, vs Parameter Store |
| [Amazon SQS](https://tutorialsdojo.com/amazon-sqs/) | visibility timeout, DLQ, FIFO, long polling |
| [Amazon SNS](https://tutorialsdojo.com/amazon-sns/) | fan-out, filter policies |
| [Amazon EventBridge](https://tutorialsdojo.com/amazon-eventbridge/) | event-driven, rules |
| [AWS Step Functions](https://tutorialsdojo.com/aws-step-functions/) | waitForTaskToken, retries |
| [Amazon Kinesis](https://tutorialsdojo.com/amazon-kinesis/) | Data Streams, Firehose |
| [Amazon CloudWatch](https://tutorialsdojo.com/amazon-cloudwatch/) | metrics, logs, alarms |
| [AWS X-Ray](https://tutorialsdojo.com/aws-x-ray/) | annotations vs metadata, env |
| [AWS Serverless Application Model (SAM)](https://tutorialsdojo.com/aws-serverless-application-model-sam/) | Transform, sam local |
| [AWS CloudFormation](https://tutorialsdojo.com/aws-cloudformation/) | templates, stacks |
| [AWS CodeDeploy](https://tutorialsdojo.com/aws-codedeploy/) | canary, linear, all-at-once |

## Tier 2: in the exam guide, read once

| Cheat sheet | Note |
|---|---|
| [Amazon ElastiCache](https://tutorialsdojo.com/amazon-elasticache/) |  |
| [Amazon CloudFront](https://tutorialsdojo.com/amazon-cloudfront/) | Viewer/Origin Protocol Policy, Lambda@Edge |
| [Amazon Elastic Container Service (ECS)](https://tutorialsdojo.com/amazon-elastic-container-service-amazon-ecs/) | task definition, placement |
| [Amazon Elastic Container Registry (ECR)](https://tutorialsdojo.com/amazon-elastic-container-registry-amazon-ecr/) |  |
| [AWS Fargate](https://tutorialsdojo.com/aws-fargate/) |  |
| [AWS Elastic Beanstalk](https://tutorialsdojo.com/aws-elastic-beanstalk/) | deployment policies |
| [AWS CodeBuild](https://tutorialsdojo.com/aws-codebuild/) | buildspec |
| [AWS CodePipeline](https://tutorialsdojo.com/aws-codepipeline/) |  |
| [AWS Cloud Development Kit (CDK)](https://tutorialsdojo.com/aws-cloud-development-kit-cdk/) |  |
| [AWS Systems Manager](https://tutorialsdojo.com/aws-systems-manager/) | Parameter Store |
| [AWS AppConfig](https://tutorialsdojo.com/aws-appconfig/) |  |
| [AWS CloudTrail](https://tutorialsdojo.com/aws-cloudtrail/) |  |
| [Amazon RDS](https://tutorialsdojo.com/amazon-relational-database-service-amazon-rds/) |  |
| [Amazon Aurora](https://tutorialsdojo.com/amazon-aurora/) |  |
| [Amazon VPC](https://tutorialsdojo.com/amazon-vpc/) | NAT and endpoints for Lambda in a VPC |
| [AWS Elastic Load Balancing](https://tutorialsdojo.com/aws-elastic-load-balancing-elb/) |  |
| [Amazon Route 53](https://tutorialsdojo.com/amazon-route-53/) |  |
| [AWS Certificate Manager](https://tutorialsdojo.com/aws-certificate-manager/) |  |
| [AWS WAF](https://tutorialsdojo.com/aws-waf/) |  |
| [Amazon EFS](https://tutorialsdojo.com/amazon-efs/) |  |
| [Amazon EBS](https://tutorialsdojo.com/amazon-ebs/) |  |
| [Amazon S3 Glacier](https://tutorialsdojo.com/amazon-glacier/) |  |
| [Amazon Athena](https://tutorialsdojo.com/amazon-athena/) |  |
| [Amazon Elasticsearch (Amazon ES)](https://tutorialsdojo.com/amazon-elasticsearch-amazon-es/) | OpenSearch in the guide |
| [AWS Amplify](https://tutorialsdojo.com/aws-amplify/) |  |
| [Amazon Bedrock](https://tutorialsdojo.com/amazon-bedrock/) | new in C03 |
| [Amazon Bedrock AgentCore](https://tutorialsdojo.com/amazon-bedrock-agentcore/) | new in C03 |
| [Amazon Q](https://tutorialsdojo.com/amazon-q/) | AI coding tools |

## Comparisons (typical "which service" questions)

- [Amazon Cognito User Pools vs Identity Pools](https://tutorialsdojo.com/amazon-cognito-user-pools-vs-identity-pools/)
- [AWS Secrets Manager vs Systems Manager Parameter Store](https://tutorialsdojo.com/aws-secrets-manager-vs-systems-manager-parameter-store/)
- [Global Secondary Index vs Local Secondary Index](https://tutorialsdojo.com/global-secondary-index-vs-local-secondary-index/)
- [Amazon RDS vs DynamoDB](https://tutorialsdojo.com/amazon-rds-vs-dynamodb/)
- [Amazon Aurora vs Amazon RDS](https://tutorialsdojo.com/amazon-aurora-vs-amazon-rds/)
- [Amazon Kinesis Data Streams vs Data Firehose vs Data Analytics vs Video Streams](https://tutorialsdojo.com/amazon-kinesis-data-streams-vs-data-firehose-vs-data-analytics-vs-video-streams/)
- [Amazon Simple Workflow (SWF) vs AWS Step Functions vs Amazon SQS](https://tutorialsdojo.com/amazon-simple-workflow-swf-vs-aws-step-functions-vs-amazon-sqs/)
- [S3 Pre-signed URLs vs CloudFront Signed URLs vs Origin Access Identity (OAI) vs Origin Access Control (OAC)](https://tutorialsdojo.com/s3-pre-signed-urls-vs-cloudfront-signed-urls-vs-origin-access-identity-oai-origin-access-control-oac/)
- [Redis (cluster mode enabled vs disabled) vs Memcached](https://tutorialsdojo.com/redis-cluster-mode-enabled-vs-disabled-vs-memcached/)
- [Elastic Container Service (ECS) vs Lambda](https://tutorialsdojo.com/ec2-container-service-ecs-vs-lambda/)
- [Elastic Beanstalk vs CloudFormation vs OpsWorks vs CodeDeploy](https://tutorialsdojo.com/elastic-beanstalk-vs-cloudformation-vs-opsworks-vs-codedeploy/)
- [AWS CloudTrail vs Amazon CloudWatch](https://tutorialsdojo.com/aws-cloudtrail-vs-amazon-cloudwatch/)
- [Interface Endpoint vs Gateway Endpoint vs Gateway Load Balancer Endpoint](https://tutorialsdojo.com/interface-endpoint-vs-gateway-endpoint-vs-gateway-load-balancer-endpoint/)
- [S3 Standard vs S3 Standard-IA vs S3 One Zone-IA vs S3 Intelligent Tiering vs S3 Express One Zone](https://tutorialsdojo.com/s3-standard-vs-s3-standard-ia-vs-s3-one-zone-ia/)
- [Amazon S3 vs EBS vs EFS](https://tutorialsdojo.com/amazon-s3-vs-ebs-vs-efs/)
- [Amazon EKS vs Amazon ECS](https://tutorialsdojo.com/amazon-eks-vs-amazon-ecs/)

## Skip for DVA-C03

Out of scope per the exam guide or not developer-facing: Snow Family, Storage Gateway, migration services, Shield, QuickSight, WorkSpaces, Polly, Rekognition, SageMaker AI, Strands Agents, Organizations/Control Tower, Direct Connect, Transit Gateway, EMR, Glue, Redshift, Neptune, DocumentDB, Lightsail, Batch, Outposts.
