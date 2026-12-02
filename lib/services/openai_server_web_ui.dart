/// Self-contained, zero-CDN Liquid Glass browser chat UI served at `/ui` by
/// [OpenAiServerService].
///
/// Security notes:
/// - Contains zero secrets, zero model data, and zero external requests.
/// - Enforces strict CSP (`default-src 'none'; connect-src 'self'`).
/// - User enters the server's Bearer API key in the browser (`sessionStorage`
///   only) before calling `/v1/models` and `/v1/chat/completions`.
const String openAiServerWebUiHtml = r'''<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8" />
<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover" />
<title>Blorple · Local Web Chat</title>
<style>
  :root {
    --bg: #0c0d11;
    --bg-grad-a: rgba(255,255,255,0.06);
    --bg-grad-b: rgba(255,255,255,0.02);
    --glass: rgba(24, 26, 32, 0.72);
    --glass-border: rgba(255, 255, 255, 0.12);
    --glass-inner: rgba(255, 255, 255, 0.05);
    --text: #f3f4f7;
    --muted: rgba(243, 244, 247, 0.62);
    --pill-bg: #f3f4f7;
    --pill-fg: #0c0d11;
    --user-bubble: rgba(255, 255, 255, 0.12);
    --error: #ff8a80;
    --radius: 24px;
  }
  @media (prefers-color-scheme: light) {
    :root {
      --bg: #f3f4f8;
      --bg-grad-a: rgba(255,255,255,0.92);
      --bg-grad-b: rgba(226,230,240,0.65);
      --glass: rgba(255, 255, 255, 0.76);
      --glass-border: rgba(18, 22, 33, 0.10);
      --glass-inner: rgba(18, 22, 33, 0.04);
      --text: #14171f;
      --muted: rgba(20, 23, 31, 0.60);
      --pill-bg: #14171f;
      --pill-fg: #f8f9fc;
      --user-bubble: rgba(20, 23, 31, 0.08);
      --error: #c62828;
    }
  }
  * { box-sizing: border-box; }
  html, body {
    margin: 0; padding: 0; height: 100%;
    font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Inter, sans-serif;
    color: var(--text);
    background: radial-gradient(circle at 20% 0%, var(--bg-grad-a), transparent 55%),
                radial-gradient(circle at 80% 100%, var(--bg-grad-b), transparent 55%),
                var(--bg);
  }
  .shell {
    max-width: 820px;
    height: 100%;
    margin: 0 auto;
    padding: 16px;
    display: flex;
    flex-direction: column;
    gap: 12px;
  }
  .glass {
    background: var(--glass);
    backdrop-filter: blur(22px) saturate(140%);
    -webkit-backdrop-filter: blur(22px) saturate(140%);
    border: 1px solid var(--glass-border);
    border-radius: var(--radius);
  }
  header {
    padding: 12px 16px;
    display: flex;
    align-items: center;
    gap: 10px;
    flex-wrap: wrap;
  }
  .brand { font-weight: 700; font-size: 15px; letter-spacing: -0.01em; margin-right: auto; }
  .badge {
    font-size: 11px; color: var(--muted);
    padding: 4px 10px; border-radius: 999px;
    background: var(--glass-inner); border: 1px solid var(--glass-border);
  }
  select, input, textarea, button {
    font: inherit; color: var(--text);
  }
  select, input[type="password"] {
    background: var(--glass-inner);
    border: 1px solid var(--glass-border);
    border-radius: 999px;
    padding: 7px 12px;
    font-size: 13px;
    outline: none;
  }
  button {
    border: 1px solid var(--glass-border);
    background: var(--glass-inner);
    border-radius: 999px;
    padding: 7px 14px;
    font-size: 13px;
    font-weight: 600;
    cursor: pointer;
    transition: opacity .15s ease, transform .1s ease;
  }
  button:hover:not(:disabled) { opacity: 0.88; }
  button:active:not(:disabled) { transform: scale(0.98); }
  button:disabled { opacity: 0.45; cursor: not-allowed; }
  .primary {
    background: var(--pill-bg);
    color: var(--pill-fg);
    border-color: transparent;
  }
  .auth-bar {
    padding: 12px 16px;
    display: flex;
    align-items: center;
    gap: 10px;
    flex-wrap: wrap;
  }
  .auth-bar input { flex: 1 1 220px; }
  .messages {
    flex: 1 1 auto;
    overflow-y: auto;
    padding: 16px;
    display: flex;
    flex-direction: column;
    gap: 12px;
  }
  .empty {
    margin: auto;
    text-align: center;
    max-width: 360px;
    color: var(--muted);
    font-size: 14px;
    line-height: 1.5;
  }
  .msg {
    max-width: 86%;
    padding: 12px 15px;
    border-radius: 20px;
    white-space: pre-wrap;
    word-break: break-word;
    line-height: 1.5;
    font-size: 14.5px;
  }
  .msg.user {
    align-self: flex-end;
    background: var(--user-bubble);
    border: 1px solid var(--glass-border);
  }
  .msg.assistant {
    align-self: flex-start;
    background: var(--glass-inner);
    border: 1px solid var(--glass-border);
  }
  .msg.error { color: var(--error); }
  .composer {
    padding: 10px 12px;
    display: flex;
    align-items: flex-end;
    gap: 10px;
  }
  .composer textarea {
    flex: 1;
    resize: none;
    background: transparent;
    border: none;
    outline: none;
    min-height: 36px;
    max-height: 140px;
    padding: 6px 8px;
    font-size: 14.5px;
    line-height: 1.4;
  }
  .status { font-size: 12px; color: var(--muted); padding: 0 6px; min-height: 16px; }
</style>
</head>
<body>
<div class="shell">
  <header class="glass">
    <span class="brand">Blorple</span>
    <span class="badge" id="statusBadge">Locked</span>
    <select id="modelSelect" disabled aria-label="Model"></select>
    <button id="clearBtn" type="button">New Chat</button>
  </header>

  <form class="glass auth-bar" id="authForm">
    <input id="apiKeyInput" type="password" autocomplete="off" placeholder="Enter local API key (Bearer)…" />
    <button class="primary" type="submit">Connect</button>
  </form>

  <main class="glass messages" id="messages">
    <div class="empty" id="emptyState">
      Connect with your Blorple API key to chat with your on-device models directly over your local network.
    </div>
  </main>

  <div class="status" id="statusLine"></div>

  <form class="glass composer" id="chatForm">
    <textarea id="promptInput" rows="1" placeholder="Ask your local model…" disabled></textarea>
    <button id="stopBtn" type="button" hidden>Stop</button>
    <button class="primary" id="sendBtn" type="submit" disabled>Send</button>
  </form>
</div>

<script>
(() => {
  const KEY_STORAGE = 'pocketllm_lan_ui_key';
  const authForm = document.getElementById('authForm');
  const apiKeyInput = document.getElementById('apiKeyInput');
  const modelSelect = document.getElementById('modelSelect');
  const statusBadge = document.getElementById('statusBadge');
  const statusLine = document.getElementById('statusLine');
  const messagesEl = document.getElementById('messages');
  const emptyState = document.getElementById('emptyState');
  const chatForm = document.getElementById('chatForm');
  const promptInput = document.getElementById('promptInput');
  const sendBtn = document.getElementById('sendBtn');
  const stopBtn = document.getElementById('stopBtn');
  const clearBtn = document.getElementById('clearBtn');

  let apiKey = sessionStorage.getItem(KEY_STORAGE) || '';
  let history = [];
  let controller = null;

  if (apiKey) {
    apiKeyInput.value = apiKey;
    connect(apiKey);
  }

  function setStatus(text) { statusLine.textContent = text || ''; }

  function appendBubble(role, text, isError) {
    if (emptyState) emptyState.hidden = true;
    const el = document.createElement('div');
    el.className = 'msg ' + role + (isError ? ' error' : '');
    el.textContent = text;
    messagesEl.appendChild(el);
    messagesEl.scrollTop = messagesEl.scrollHeight;
    return el;
  }

  async function connect(key) {
    const trimmed = (key || '').trim();
    if (!trimmed) { setStatus('Enter the Bearer API key shown in Blorple.'); return; }
    setStatus('Connecting…');
    try {
      const res = await fetch('/v1/models', {
        headers: { 'Authorization': 'Bearer ' + trimmed }
      });
      if (!res.ok) throw new Error('HTTP ' + res.status);
      const data = await res.json();
      const models = Array.isArray(data.data) ? data.data : [];
      modelSelect.innerHTML = '';
      if (models.length === 0) {
        const opt = document.createElement('option');
        opt.value = '';
        opt.textContent = 'No models installed';
        modelSelect.appendChild(opt);
      } else {
        for (const m of models) {
          const opt = document.createElement('option');
          opt.value = m.id;
          opt.textContent = m.id;
          modelSelect.appendChild(opt);
        }
      }
      apiKey = trimmed;
      sessionStorage.setItem(KEY_STORAGE, apiKey);
      modelSelect.disabled = models.length === 0;
      promptInput.disabled = models.length === 0;
      sendBtn.disabled = models.length === 0;
      authForm.hidden = true;
      statusBadge.textContent = models.length + ' model' + (models.length === 1 ? '' : 's');
      setStatus('Connected to local server.');
      promptInput.focus();
    } catch (err) {
      statusBadge.textContent = 'Locked';
      setStatus('Connection failed (' + err.message + '). Check your API key.');
    }
  }

  authForm.addEventListener('submit', (e) => {
    e.preventDefault();
    connect(apiKeyInput.value);
  });

  clearBtn.addEventListener('click', () => {
    if (controller) controller.abort();
    history = [];
    messagesEl.innerHTML = '';
    if (emptyState) {
      emptyState.hidden = false;
      messagesEl.appendChild(emptyState);
    }
    setStatus('');
  });

  stopBtn.addEventListener('click', () => {
    if (controller) controller.abort();
  });

  promptInput.addEventListener('keydown', (e) => {
    if (e.key === 'Enter' && !e.shiftKey) {
      e.preventDefault();
      chatForm.requestSubmit();
    }
  });

  chatForm.addEventListener('submit', async (e) => {
    e.preventDefault();
    const content = promptInput.value.trim();
    const model = modelSelect.value;
    if (!content || !model || !apiKey || controller) return;

    promptInput.value = '';
    history.push({ role: 'user', content });
    appendBubble('user', content, false);
    const assistantBubble = appendBubble('assistant', '', false);

    controller = new AbortController();
    sendBtn.disabled = true;
    stopBtn.hidden = false;
    setStatus('Generating…');

    let reply = '';
    try {
      const res = await fetch('/v1/chat/completions', {
        method: 'POST',
        signal: controller.signal,
        headers: {
          'Authorization': 'Bearer ' + apiKey,
          'Content-Type': 'application/json'
        },
        body: JSON.stringify({
          model,
          stream: true,
          messages: history
        })
      });
      if (!res.ok) {
        const errText = await res.text();
        throw new Error('HTTP ' + res.status + ': ' + errText);
      }
      const reader = res.body.getReader();
      const decoder = new TextDecoder();
      let buffer = '';
      while (true) {
        const { done, value } = await reader.read();
        if (done) break;
        buffer += decoder.decode(value, { stream: true });
        const lines = buffer.split('\n');
        buffer = lines.pop() || '';
        for (const rawLine of lines) {
          const line = rawLine.trim();
          if (!line.startsWith('data:')) continue;
          const payload = line.slice(5).trim();
          if (payload === '[DONE]') continue;
          try {
            const chunk = JSON.parse(payload);
            const delta = chunk.choices && chunk.choices[0] && chunk.choices[0].delta;
            if (delta && typeof delta.content === 'string') {
              reply += delta.content;
              assistantBubble.textContent = reply;
              messagesEl.scrollTop = messagesEl.scrollHeight;
            }
          } catch (_) {}
        }
      }
      if (reply) history.push({ role: 'assistant', content: reply });
      setStatus('');
    } catch (err) {
      if (err.name === 'AbortError') {
        if (reply) history.push({ role: 'assistant', content: reply });
        setStatus('Stopped.');
      } else {
        assistantBubble.classList.add('error');
        assistantBubble.textContent = 'Error: ' + err.message;
        setStatus('Request failed.');
      }
    } finally {
      controller = null;
      sendBtn.disabled = false;
      stopBtn.hidden = true;
      promptInput.focus();
    }
  });
})();
</script>
</body>
</html>
''';
