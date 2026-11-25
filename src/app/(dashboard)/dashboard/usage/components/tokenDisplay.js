export function getCachedTokens(tokens) {
  return tokens?.cached_tokens || tokens?.cache_read_input_tokens || 0;
}

export function getCacheCreationTokens(tokens) {
  return tokens?.cache_creation_input_tokens || 0;
}

/**
 * Share of the input tokens that were served FROM the provider's prompt cache.
 * The canonical storage keeps prompt_tokens cache-inclusive, so the ratio is
 * cached / prompt.
 */
export function getCacheHitRatio(tokens) {
  const prompt = tokens?.prompt_tokens || tokens?.input_tokens || 0;
  if (!prompt) return null;
  const cached = getCachedTokens(tokens);
  return Math.min(100, Math.round((cached / prompt) * 100));
}

export function getInputTokens(tokens) {
  const prompt = tokens?.prompt_tokens || tokens?.input_tokens || 0;
  // Canonical storage keeps prompt cache-inclusive. Legacy Claude rows may have
  // stored prompt cache-exclusive; fall back to cache when it's larger so old
  // rows don't under-report input.
  const cache = getCachedTokens(tokens);
  return prompt < cache ? cache : prompt;
}

export function getOutputTokens(tokens) {
  // Translators store usage in either OpenAI field names
  // (completion_tokens) or Claude field names (output_tokens) — issue #3890.
  return tokens?.completion_tokens || tokens?.output_tokens || 0;
}
