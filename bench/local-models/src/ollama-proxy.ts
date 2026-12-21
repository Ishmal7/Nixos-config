import { MODELS, OLLAMA_URL } from "../models";

interface ProxyHandle {
  url: string;
  close: () => void;
}

const DEFAULT_NUM_CTX = 16384;

function contextForModel(model: string): number {
  const spec = MODELS.find((m) => m.model === model || m.alias === model);
  if (!spec) return DEFAULT_NUM_CTX;
  return Math.min(spec.context, 32768);
}

function contentToString(content: unknown): string {
  if (typeof content === "string") return content;
  if (Array.isArray(content)) {
    return content
      .map((part: any) => {
        if (typeof part === "string") return part;
        if (part && typeof part.text === "string") return part.text;
        if (part && part.type === "text" && typeof part.text === "string") return part.text;
        return "";
      })
      .join("");
  }
  if (content === null || content === undefined) return "";
  return String(content);
}

function convertMessages(messages: any[]): any[] {
  return messages.map((msg) => {
    const out: any = { role: msg.role, content: contentToString(msg.content) };
    if (msg.name) out.tool_name = msg.name;
    if (Array.isArray(msg.tool_calls)) {
      out.tool_calls = msg.tool_calls.map((tc: any) => {
        const fn = tc.function ?? tc;
        let args = fn.arguments ?? {};
        if (typeof args === "string") {
          try {
            args = JSON.parse(args);
          } catch {
            args = { _raw: args };
          }
        }
        return { function: { name: fn.name, arguments: args } };
      });
    }
    if (msg.role === "tool") {
      // Ollama's native API expects a plain tool message; tool_call_id is not required.
      delete out.tool_call_id;
    }
    return out;
  });
}

function convertToolCalls(toolCalls: any[], startIndex: number): any[] {
  return toolCalls.map((tc: any, i: number) => {
    const fn = tc.function ?? tc;
    let args = fn.arguments ?? {};
    if (typeof args !== "string") {
      try {
        args = JSON.stringify(args);
      } catch {
        args = "{}";
      }
    }
    return {
      index: startIndex + i,
      id: tc.id ?? `call_${startIndex + i}_${Date.now()}`,
      type: "function",
      function: { name: fn.name, arguments: args },
    };
  });
}

function mapFinishReason(doneReason: string | null | undefined, hasToolCalls: boolean): string {
  if (hasToolCalls) return "tool_calls";
  if (doneReason === "length") return "length";
  if (doneReason === "stop" || !doneReason) return "stop";
  return doneReason;
}

async function handleChatCompletions(req: Request): Promise<Response> {
  const body = (await req.json()) as any;
  const stream = body.stream !== false;
  const model = String(body.model ?? "");
  const options: Record<string, unknown> = {
    num_ctx: contextForModel(model),
  };
  if (typeof body.temperature === "number") options.temperature = body.temperature;
  if (typeof body.top_p === "number") options.top_p = body.top_p;
  const maxTokens = body.max_tokens ?? body.max_completion_tokens;
  if (typeof maxTokens === "number") options.num_predict = maxTokens;

  const nativeBody: Record<string, unknown> = {
    model,
    messages: convertMessages(Array.isArray(body.messages) ? body.messages : []),
    stream,
    keep_alive: "2h",
    options,
  };
  if (Array.isArray(body.tools) && body.tools.length > 0) nativeBody.tools = body.tools;
  if (body.tool_choice !== undefined) nativeBody.tool_choice = body.tool_choice;

  const upstream = await fetch(`${OLLAMA_URL}/api/chat`, {
    method: "POST",
    headers: { "content-type": "application/json" },
    body: JSON.stringify(nativeBody),
  });

  if (!upstream.ok) {
    const text = await upstream.text();
    let message = text;
    try {
      const parsed = JSON.parse(text);
      message = parsed.error ?? text;
    } catch {}
    return Response.json(
      { error: { message, type: "invalid_request_error", param: null, code: String(upstream.status) } },
      { status: upstream.status },
    );
  }

  const id = `chatcmpl-${crypto.randomUUID()}`;
  const created = Math.floor(Date.now() / 1000);

  if (!stream) {
    const native = (await upstream.json()) as any;
    const msg = native.message ?? {};
    const toolCalls = Array.isArray(msg.tool_calls) && msg.tool_calls.length > 0
      ? convertToolCalls(msg.tool_calls, 0).map((tc) => ({
          id: tc.id,
          type: "function",
          function: tc.function,
        }))
      : undefined;
    const message: Record<string, unknown> = { role: "assistant", content: msg.content ?? "" };
    if (toolCalls) message.tool_calls = toolCalls;
    if (msg.thinking) message.reasoning_content = msg.thinking;
    return Response.json({
      id,
      object: "chat.completion",
      created,
      model,
      choices: [
        {
          index: 0,
          message,
          finish_reason: mapFinishReason(native.done_reason, Boolean(toolCalls)),
        },
      ],
      usage: {
        prompt_tokens: native.prompt_eval_count ?? 0,
        completion_tokens: native.eval_count ?? 0,
        total_tokens: (native.prompt_eval_count ?? 0) + (native.eval_count ?? 0),
      },
    });
  }

  const includeUsage = body.stream_options?.include_usage === true;
  const encoder = new TextEncoder();
  const decoder = new TextDecoder();
  const reader = upstream.body!.getReader();
  let toolCallCount = 0;
  let keepalive: ReturnType<typeof setInterval> | undefined;

  const sse = new ReadableStream({
    async start(controller) {
      let buffer = "";
      let finished = false;
      let closed = false;
      keepalive = setInterval(() => {
        if (closed) return;
        try {
          controller.enqueue(encoder.encode(": keepalive\n\n"));
        } catch {}
      }, 5000);
      const send = (payload: unknown) => {
        controller.enqueue(encoder.encode(`data: ${JSON.stringify(payload)}\n\n`));
      };
      const chunk = (delta: Record<string, unknown>, finishReason: string | null = null) => ({
        id,
        object: "chat.completion.chunk",
        created,
        model,
        choices: [{ index: 0, delta, finish_reason: finishReason }],
      });

      const processLine = (line: string) => {
        const trimmed = line.trim();
        if (!trimmed) return;
        let native: any;
        try {
          native = JSON.parse(trimmed);
        } catch {
          return;
        }
        if (native.error) {
          send({ error: { message: String(native.error), type: "server_error" } });
          return;
        }
        const msg = native.message ?? {};
        const delta: Record<string, unknown> = {};
        if (typeof msg.content === "string" && msg.content.length > 0) delta.content = msg.content;
        if (typeof msg.thinking === "string" && msg.thinking.length > 0) delta.reasoning_content = msg.thinking;
        if (Array.isArray(msg.tool_calls) && msg.tool_calls.length > 0) {
          delta.tool_calls = convertToolCalls(msg.tool_calls, toolCallCount);
          toolCallCount += msg.tool_calls.length;
        }
        if (native.done) {
          finished = true;
          if (Object.keys(delta).length > 0) send(chunk(delta));
          send(chunk({}, mapFinishReason(native.done_reason, toolCallCount > 0)));
          if (includeUsage) {
            send({
              id,
              object: "chat.completion.chunk",
              created,
              model,
              choices: [],
              usage: {
                prompt_tokens: native.prompt_eval_count ?? 0,
                completion_tokens: native.eval_count ?? 0,
                total_tokens: (native.prompt_eval_count ?? 0) + (native.eval_count ?? 0),
              },
            });
          }
        } else if (Object.keys(delta).length > 0) {
          if (delta.content !== undefined || delta.reasoning_content !== undefined) {
            send(chunk({ role: "assistant", ...delta }));
          } else {
            send(chunk(delta));
          }
        }
      };

      try {
        while (true) {
          const { done, value } = await reader.read();
          if (done) break;
          buffer += decoder.decode(value, { stream: true });
          let idx: number;
          while ((idx = buffer.indexOf("\n")) >= 0) {
            const line = buffer.slice(0, idx);
            buffer = buffer.slice(idx + 1);
            processLine(line);
          }
        }
        if (buffer.trim()) processLine(buffer);
        if (!finished) {
          send(chunk({}, "stop"));
        }
        controller.enqueue(encoder.encode("data: [DONE]\n\n"));
      } catch (err) {
        send({ error: { message: String(err), type: "server_error" } });
        controller.enqueue(encoder.encode("data: [DONE]\n\n"));
      } finally {
        closed = true;
        if (keepalive) clearInterval(keepalive);
        controller.close();
      }
    },
    cancel() {
      if (keepalive) clearInterval(keepalive);
      reader.cancel().catch(() => {});
    },
  });

  return new Response(sse, {
    headers: {
      "content-type": "text/event-stream; charset=utf-8",
      "cache-control": "no-cache",
      connection: "keep-alive",
    },
  });
}

export function startOllamaProxy(): ProxyHandle {
  const server = Bun.serve({
    hostname: "127.0.0.1",
    port: 0,
    idleTimeout: 255,
    async fetch(req) {
      const url = new URL(req.url);
      if (url.pathname === "/v1/chat/completions" && req.method === "POST") {
        try {
          return await handleChatCompletions(req);
        } catch (err) {
          return Response.json(
            { error: { message: String(err), type: "server_error", param: null, code: "500" } },
            { status: 500 },
          );
        }
      }
      // Forward discovery and any other Ollama endpoints transparently.
      const target = `${OLLAMA_URL}${url.pathname}${url.search}`;
      const headers = new Headers();
      const ct = req.headers.get("content-type");
      if (ct) headers.set("content-type", ct);
      const init: RequestInit = {
        method: req.method,
        headers,
      };
      if (req.method !== "GET" && req.method !== "HEAD") {
        init.body = await req.arrayBuffer();
      }
      try {
        const upstream = await fetch(target, init);
        const respHeaders = new Headers();
        const upstreamCt = upstream.headers.get("content-type");
        if (upstreamCt) respHeaders.set("content-type", upstreamCt);
        return new Response(upstream.body, { status: upstream.status, headers: respHeaders });
      } catch (err) {
        return Response.json({ error: String(err) }, { status: 502 });
      }
    },
  });
  return {
    url: `http://127.0.0.1:${server.port}`,
    close: () => server.stop(true),
  };
}
