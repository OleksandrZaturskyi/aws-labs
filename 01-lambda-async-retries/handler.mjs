export const handler = async (event) => {
  const key = event.Records?.[0]?.s3?.object?.key ?? 'manual';
  console.log('got', key);

  if (key.includes('bad')) {
    throw new Error(`corrupted file: ${key}`);
  }

  return { ok: true, key };
};
