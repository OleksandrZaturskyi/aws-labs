const sleep = (seconds) => new Promise((resolve) => setTimeout(resolve, seconds * 1000));

export const handler = async (event) => {
  const query = event.queryStringParameters ?? {};
  console.log('event', JSON.stringify(event));

  if (query.sleep) {
    await sleep(Number(query.sleep));
  }

  if (query.fail) {
    throw new Error('asked to fail');
  }

  if (query.raw) {
    return 'plain string, not a proxy response';
  }

  return {
    statusCode: 200,
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({
      version: process.env.AWS_LAMBDA_FUNCTION_VERSION,
      method: event.httpMethod,
      path: event.path,
      stage: event.requestContext?.stage,
      stageVariables: event.stageVariables,
      query,
    }),
  };
};
