export interface ChatTurn {
  role: 'user' | 'assistant';
  content: string;
}

export interface AiInput {
  system: string;
  history: ChatTurn[];
  message: string;
}

/** Text generation behind an interface; the API key never leaves the server. */
export interface AiProvider {
  generate(input: AiInput): Promise<string>;
}

/** Google Gemini over REST (no extra dependency). */
export class GeminiProvider implements AiProvider {
  constructor(
    private readonly apiKey: string,
    private readonly model: string,
    private readonly fetchImpl: typeof fetch = fetch,
  ) {}

  async generate({ system, history, message }: AiInput): Promise<string> {
    const contents = [...history, { role: 'user' as const, content: message }].map((t) => ({
      role: t.role === 'user' ? 'user' : 'model',
      parts: [{ text: t.content }],
    }));
    const res = await this.fetchImpl(
      `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(this.model)}:generateContent`,
      {
        method: 'POST',
        headers: { 'Content-Type': 'application/json', 'x-goog-api-key': this.apiKey },
        body: JSON.stringify({
          systemInstruction: { parts: [{ text: system }] },
          contents,
          generationConfig: { temperature: 0.4, maxOutputTokens: 400 },
        }),
        signal: AbortSignal.timeout(20_000),
      },
    );
    if (!res.ok) throw new Error(`Gemini HTTP ${res.status}`);
    const json = (await res.json()) as { candidates?: { content?: { parts?: { text?: string }[] } }[] };
    const text = json.candidates?.[0]?.content?.parts?.map((p) => p.text ?? '').join('').trim();
    if (!text) throw new Error('Gemini returned no text');
    return text;
  }
}
