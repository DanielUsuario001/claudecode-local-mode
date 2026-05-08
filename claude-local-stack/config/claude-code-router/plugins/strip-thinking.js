/**
 * strip-thinking.js
 *
 * Plugin de claude-code-router que elimina campos relacionados con "thinking"
 * del body que va al provider, para modelos Ollama que NO soportan thinking
 * (qwen2.5, deepseek-coder-v2, etc.).
 *
 * Sin esto, el endpoint /v1/chat/completions de Ollama 0.x rechaza con:
 *   400 "<modelo>" does not support thinking
 *
 * Limpia tanto en la fase IN (request entrante en formato unified Anthropic)
 * como en OUT (request saliente al provider en formato OpenAI), por defensa.
 *
 * Uso en config.json:
 *
 *   "transformers": [
 *     { "path": "C:/Users/<user>/.claude-code-router/plugins/strip-thinking.js" }
 *   ],
 *
 *   "Providers": [{
 *     "name": "ollama",
 *     "transformer": {
 *       "use": ["openai"],
 *       "qwen-coder-fast": { "use": ["openai", "stripthinking"] }
 *     }
 *   }]
 */

class StripThinkingTransformer {
  name = "stripthinking";

  constructor(options = {}) {
    this.options = options;
    this.fields = [
      "thinking",
      "enable_thinking",
      "reasoning",
      "reasoning_effort",
      "reasoning_content",
    ];
  }

  _strip(body) {
    if (!body || typeof body !== "object") return body;
    for (const f of this.fields) {
      if (f in body) delete body[f];
    }
    return body;
  }

  async transformRequestIn(request /*, provider, context */) {
    return this._strip(request);
  }

  async transformRequestOut(request /*, context */) {
    return this._strip(request);
  }
}

module.exports = StripThinkingTransformer;
