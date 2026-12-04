@if(auth()->check() && auth()->user()->role === 'customer')
<div id="jasakuChatbot" class="jk-chat-root" aria-live="polite">
    <!-- Floating Launcher Button -->
    <button
        type="button"
        id="jkChatToggle"
        class="jk-chat-fab"
        aria-label="Buka Asisten JASAKU"
        aria-expanded="false"
        title="Tanya Asisten JASAKU"
    >
        <span class="jk-js-badge jk-fab-open-icon" aria-hidden="true">JS</span>
        <i class="bi bi-x-lg jk-fab-close-icon"></i>
        <span class="jk-fab-label">Asisten</span>
        <span class="jk-fab-online" aria-hidden="true"></span>
    </button>

    <!-- Chat Window -->
    <section id="jkChatWindow" class="jk-chat-window" aria-label="Asisten JASAKU" hidden>
        <header class="jk-chat-header">
            <div class="jk-chat-brand">
                <div class="jk-chat-avatar" aria-hidden="true">JS</div>
                <div>
                    <div class="jk-chat-title">Asisten JASAKU</div>
                    <div class="jk-chat-status">
                        <span class="jk-status-dot"></span> Online &bull; Siap membantu
                    </div>
                </div>
            </div>
            <div class="jk-chat-header-actions">
                <button type="button" id="jkChatReset" class="jk-icon-btn" title="Mulai ulang chat" aria-label="Mulai ulang chat">
                    <i class="bi bi-arrow-counterclockwise"></i>
                </button>
                <button type="button" id="jkChatClose" class="jk-icon-btn" title="Tutup chat" aria-label="Tutup chat">
                    <i class="bi bi-x-lg"></i>
                </button>
            </div>
        </header>

        <div id="jkChatMessages" class="jk-chat-messages"></div>

        <div id="jkChatSuggestions" class="jk-chat-suggestions"></div>

        <form id="jkChatForm" class="jk-chat-form" autocomplete="off">
            <input
                type="text"
                id="jkChatInput"
                class="jk-chat-input"
                placeholder="Ceritakan keluhan AC/gadget atau tanya..."
                maxlength="500"
                required
            >
            <button type="submit" id="jkChatSend" class="jk-chat-send" aria-label="Kirim pesan">
                <i class="bi bi-send-fill"></i>
            </button>
        </form>
    </section>
</div>

<style>
    .jk-chat-root {
        position: fixed;
        right: 24px;
        bottom: 24px;
        z-index: 1080;
        font-family: 'Inter', -apple-system, BlinkMacSystemFont, sans-serif;
    }

    .jk-chat-fab {
        position: relative;
        display: inline-flex;
        align-items: center;
        gap: 9px;
        height: 52px;
        padding: 0 18px 0 10px;
        border: none;
        border-radius: 999px;
        background: linear-gradient(135deg, var(--blue-600, #2563eb), var(--blue-500, #3b82f6));
        color: #ffffff;
        font-size: 14px;
        font-weight: 600;
        cursor: pointer;
        box-shadow: 0 10px 28px rgba(37, 99, 235, 0.45);
        transition: transform 0.2s ease, box-shadow 0.2s ease;
    }

    .jk-js-badge {
        display: inline-flex;
        align-items: center;
        justify-content: center;
        width: 34px;
        height: 34px;
        border-radius: 50%;
        background: rgba(255, 255, 255, 0.2);
        border: 1.5px solid rgba(255, 255, 255, 0.45);
        color: #ffffff;
        font-size: 13px;
        font-weight: 800;
        letter-spacing: 0.5px;
        flex-shrink: 0;
    }

    .jk-chat-fab:hover {
        transform: translateY(-2px);
        box-shadow: 0 14px 32px rgba(37, 99, 235, 0.55);
    }

    .jk-chat-fab .jk-fab-close-icon {
        display: none;
    }

    .jk-chat-root.is-open .jk-chat-fab {
        width: 52px;
        padding: 0;
        justify-content: center;
    }

    .jk-chat-root.is-open .jk-fab-open-icon,
    .jk-chat-root.is-open .jk-fab-label,
    .jk-chat-root.is-open .jk-fab-online {
        display: none;
    }

    .jk-chat-root.is-open .jk-fab-close-icon {
        display: inline-block;
        font-size: 18px;
    }

    .jk-fab-online {
        position: absolute;
        top: 4px;
        right: 6px;
        width: 10px;
        height: 10px;
        border-radius: 50%;
        background: #10b981;
        border: 2px solid #ffffff;
    }

    .jk-chat-window {
        position: absolute;
        right: 0;
        bottom: 66px;
        width: 370px;
        max-width: calc(100vw - 24px);
        height: 520px;
        max-height: calc(100vh - 110px);
        display: flex;
        flex-direction: column;
        background: var(--bg-surface, #111827);
        border: 1px solid var(--border, rgba(255, 255, 255, 0.1));
        border-radius: 16px;
        box-shadow: 0 20px 50px rgba(0, 0, 0, 0.45);
        overflow: hidden;
        animation: jkChatPop 0.2s ease-out;
    }

    .jk-chat-window[hidden] {
        display: none;
    }

    @keyframes jkChatPop {
        from { opacity: 0; transform: translateY(10px) scale(0.98); }
        to { opacity: 1; transform: translateY(0) scale(1); }
    }

    .jk-chat-header {
        display: flex;
        align-items: center;
        justify-content: space-between;
        padding: 14px 16px;
        background: linear-gradient(135deg, var(--blue-700, #1d4ed8), var(--blue-500, #3b82f6));
        color: #ffffff;
        flex-shrink: 0;
    }

    .jk-chat-brand {
        display: flex;
        align-items: center;
        gap: 10px;
    }

    .jk-chat-avatar {
        width: 36px;
        height: 36px;
        border-radius: 10px;
        background: rgba(255, 255, 255, 0.2);
        border: 1px solid rgba(255, 255, 255, 0.35);
        display: flex;
        align-items: center;
        justify-content: center;
        font-size: 14px;
        font-weight: 800;
        letter-spacing: 0.5px;
        color: #ffffff;
    }

    .jk-chat-title {
        font-size: 14px;
        font-weight: 700;
        line-height: 1.2;
    }

    .jk-chat-status {
        display: flex;
        align-items: center;
        gap: 5px;
        font-size: 11px;
        color: rgba(255, 255, 255, 0.85);
        margin-top: 2px;
    }

    .jk-status-dot {
        width: 7px;
        height: 7px;
        border-radius: 50%;
        background: #34d399;
        display: inline-block;
    }

    .jk-chat-header-actions {
        display: flex;
        align-items: center;
        gap: 4px;
    }

    .jk-icon-btn {
        width: 30px;
        height: 30px;
        border: none;
        border-radius: 8px;
        background: rgba(255, 255, 255, 0.14);
        color: #ffffff;
        display: inline-flex;
        align-items: center;
        justify-content: center;
        cursor: pointer;
        transition: background 0.15s ease;
    }

    .jk-icon-btn:hover {
        background: rgba(255, 255, 255, 0.28);
    }

    .jk-chat-messages {
        flex: 1;
        overflow-y: auto;
        padding: 14px;
        display: flex;
        flex-direction: column;
        gap: 10px;
        background: var(--bg-base, #0b1120);
    }

    .jk-msg-row {
        display: flex;
        flex-direction: column;
        max-width: 88%;
    }

    .jk-msg-row.bot {
        align-self: flex-start;
    }

    .jk-msg-row.user {
        align-self: flex-end;
    }

    .jk-msg-bubble {
        padding: 10px 13px;
        border-radius: 14px;
        font-size: 13px;
        line-height: 1.5;
        word-break: break-word;
    }

    .jk-msg-row.bot .jk-msg-bubble {
        background: var(--bg-elevated, #1a2234);
        color: var(--text-primary, #f1f5f9);
        border: 1px solid var(--border, rgba(255, 255, 255, 0.08));
        border-bottom-left-radius: 4px;
    }

    .jk-msg-row.user .jk-msg-bubble {
        background: linear-gradient(135deg, var(--blue-600, #2563eb), var(--blue-500, #3b82f6));
        color: #ffffff;
        border-bottom-right-radius: 4px;
    }

    .jk-msg-actions {
        display: flex;
        flex-wrap: wrap;
        gap: 6px;
        margin-top: 8px;
    }

    .jk-action-link {
        display: inline-flex;
        align-items: center;
        gap: 4px;
        padding: 5px 10px;
        border-radius: 8px;
        background: rgba(59, 130, 246, 0.15);
        border: 1px solid rgba(59, 130, 246, 0.35);
        color: var(--blue-400, #60a5fa);
        font-size: 12px;
        font-weight: 600;
        text-decoration: none;
        transition: all 0.15s ease;
    }

    .jk-action-link:hover {
        background: var(--blue-600, #2563eb);
        border-color: var(--blue-600, #2563eb);
        color: #ffffff;
    }

    .jk-ai-badge {
        display: inline-flex;
        align-items: center;
        gap: 4px;
        padding: 2px 8px;
        margin-bottom: 6px;
        border-radius: 999px;
        background: rgba(99, 102, 241, 0.16);
        border: 1px solid rgba(99, 102, 241, 0.38);
        color: #a5b4fc;
        font-size: 10.5px;
        font-weight: 700;
        line-height: 1.3;
    }

    html.theme-light .jk-ai-badge,
    body.theme-light .jk-ai-badge {
        background: rgba(99, 102, 241, 0.10);
        border-color: rgba(99, 102, 241, 0.30);
        color: #4f46e5;
    }

    .jk-rec-list {
        display: flex;
        flex-direction: column;
        gap: 7px;
        margin-top: 8px;
    }

    .jk-rec-card {
        padding: 10px 11px;
        border-radius: 12px;
        background: var(--bg-elevated, #1a2234);
        border: 1px solid rgba(59, 130, 246, 0.32);
    }

    .jk-rec-head {
        display: flex;
        align-items: flex-start;
        justify-content: space-between;
        gap: 8px;
    }

    .jk-rec-name {
        font-size: 12.5px;
        font-weight: 700;
        color: var(--text-primary, #f1f5f9);
        line-height: 1.35;
    }

    .jk-rec-cat {
        flex-shrink: 0;
        padding: 2px 7px;
        border-radius: 6px;
        background: rgba(59, 130, 246, 0.14);
        color: var(--blue-400, #60a5fa);
        font-size: 10px;
        font-weight: 600;
    }

    .jk-rec-meta {
        margin-top: 3px;
        font-size: 12px;
        font-weight: 700;
        color: var(--blue-400, #60a5fa);
    }

    .jk-rec-desc {
        margin-top: 3px;
        font-size: 11.5px;
        line-height: 1.4;
        color: var(--text-secondary, #94a3b8);
    }

    .jk-rec-btn {
        display: flex;
        align-items: center;
        justify-content: center;
        margin-top: 8px;
        padding: 6px 10px;
        border-radius: 8px;
        background: linear-gradient(135deg, var(--blue-600, #2563eb), var(--blue-500, #3b82f6));
        color: #ffffff !important;
        font-size: 12px;
        font-weight: 600;
        text-decoration: none;
        transition: opacity 0.15s ease, transform 0.15s ease;
    }

    .jk-rec-btn:hover {
        opacity: 0.92;
        transform: translateY(-1px);
        color: #ffffff !important;
    }

    .jk-chat-suggestions {
        display: flex;
        flex-wrap: wrap;
        gap: 6px;
        padding: 8px 12px;
        background: var(--bg-surface, #111827);
        border-top: 1px solid var(--border, rgba(255, 255, 255, 0.08));
        flex-shrink: 0;
    }

    .jk-chat-suggestions:empty {
        display: none;
    }

    .jk-chip {
        padding: 5px 10px;
        border-radius: 999px;
        border: 1px solid var(--border, rgba(255, 255, 255, 0.14));
        background: var(--bg-elevated, #1a2234);
        color: var(--text-primary, #f1f5f9);
        font-size: 11.5px;
        font-weight: 500;
        cursor: pointer;
        transition: all 0.15s ease;
    }

    .jk-chip:hover {
        border-color: var(--blue-400, #60a5fa);
        color: var(--blue-400, #60a5fa);
        transform: translateY(-1px);
    }

    .jk-chat-form {
        display: flex;
        align-items: center;
        gap: 8px;
        padding: 10px 12px;
        background: var(--bg-surface, #111827);
        border-top: 1px solid var(--border, rgba(255, 255, 255, 0.08));
        flex-shrink: 0;
    }

    .jk-chat-input {
        flex: 1;
        padding: 9px 12px;
        border-radius: 10px;
        border: 1px solid var(--border, rgba(255, 255, 255, 0.12));
        background: var(--bg-elevated, #1a2234);
        color: var(--text-primary, #f1f5f9);
        font-size: 13px;
        outline: none;
    }

    .jk-chat-input:focus {
        border-color: var(--blue-500, #3b82f6);
    }

    .jk-chat-input::placeholder {
        color: var(--text-muted, #64748b);
    }

    .jk-chat-send {
        width: 38px;
        height: 38px;
        border: none;
        border-radius: 10px;
        background: linear-gradient(135deg, var(--blue-600, #2563eb), var(--blue-500, #3b82f6));
        color: #ffffff;
        display: inline-flex;
        align-items: center;
        justify-content: center;
        cursor: pointer;
        flex-shrink: 0;
        transition: opacity 0.15s ease;
    }

    .jk-chat-send:disabled {
        opacity: 0.55;
        cursor: not-allowed;
    }

    .jk-typing {
        display: inline-flex;
        align-items: center;
        gap: 4px;
        padding: 4px 2px;
    }

    .jk-typing span {
        width: 6px;
        height: 6px;
        border-radius: 50%;
        background: var(--text-secondary, #94a3b8);
        animation: jkBounce 1.1s infinite ease-in-out;
    }

    .jk-typing span:nth-child(2) { animation-delay: 0.15s; }
    .jk-typing span:nth-child(3) { animation-delay: 0.3s; }

    @keyframes jkBounce {
        0%, 80%, 100% { transform: scale(0.6); opacity: 0.5; }
        40% { transform: scale(1); opacity: 1; }
    }

    @media (max-width: 576px) {
        .jk-chat-root {
            right: 12px;
            bottom: 16px;
        }
        .jk-chat-fab .jk-fab-label {
            display: none;
        }
        .jk-chat-fab {
            width: 52px;
            padding: 0;
            justify-content: center;
        }
    }
</style>

<script>
(function () {
    const root = document.getElementById('jasakuChatbot');
    const toggleBtn = document.getElementById('jkChatToggle');
    const closeBtn = document.getElementById('jkChatClose');
    const resetBtn = document.getElementById('jkChatReset');
    const win = document.getElementById('jkChatWindow');
    const messagesEl = document.getElementById('jkChatMessages');
    const suggestionsEl = document.getElementById('jkChatSuggestions');
    const form = document.getElementById('jkChatForm');
    const input = document.getElementById('jkChatInput');
    const sendBtn = document.getElementById('jkChatSend');

    if (!root || !toggleBtn || !win || !messagesEl || !form) {
        return;
    }

    const endpoint = @json(route('customer.chatbot.message'));
    const csrfToken = @json(csrf_token());
    const userName = @json(auth()->user()->name);
    const storageKey = 'jasaku_chatbot_history_' + @json(auth()->id());
    const defaultSuggestions = [
        'AC Tidak Dingin',
        'Layanan Jasa AC',
        'Layanan Jasa Gadget',
        'Daftar Teknisi',
        'Cek Pesanan Saya',
        'Cek Tagihan'
    ];

    let history = [];
    let isBusy = false;

    function formatRupiah(amount) {
        const num = Math.round(Number(amount) || 0);
        return 'Rp ' + num.toString().replace(/\B(?=(\d{3})+(?!\d))/g, '.');
    }

    function loadHistory() {
        try {
            const raw = sessionStorage.getItem(storageKey);
            const parsed = raw ? JSON.parse(raw) : null;
            if (Array.isArray(parsed) && parsed.length > 0) {
                history = parsed;
                return;
            }
        } catch (e) {
            // Ignore storage errors
        }

        history = [{
            sender: 'bot',
            text: `Halo, ${userName}! Saya JASAKU Assistant.\nCeritakan kendala AC atau gadget Anda (misal: "AC saya tiba-tiba gk dingin") agar saya jelaskan kemungkinan penyebab dan layanan yang tepat, atau pilih topik cepat di bawah.`,
            recommended_services: [],
            actions: [],
            suggestions: defaultSuggestions,
            source: 'local'
        }];
    }

    function saveHistory() {
        try {
            sessionStorage.setItem(storageKey, JSON.stringify(history.slice(-30)));
        } catch (e) {
            // Ignore storage errors
        }
    }

    function appendFormattedText(container, text) {
        const lines = String(text || '').split('\n');
        lines.forEach((line, idx) => {
            container.appendChild(document.createTextNode(line));
            if (idx < lines.length - 1) {
                container.appendChild(document.createElement('br'));
            }
        });
    }

    function renderMessages() {
        messagesEl.innerHTML = '';

        history.forEach(item => {
            const row = document.createElement('div');
            row.className = 'jk-msg-row ' + (item.sender === 'user' ? 'user' : 'bot');

            const bubble = document.createElement('div');
            bubble.className = 'jk-msg-bubble';

            if (item.sender === 'bot' && item.source === 'ai') {
                const badge = document.createElement('div');
                badge.className = 'jk-ai-badge';
                const starIcon = document.createElement('i');
                starIcon.className = 'bi bi-stars';
                badge.appendChild(starIcon);
                badge.appendChild(document.createTextNode(' Gemini AI'));
                bubble.appendChild(badge);
            }

            const textWrap = document.createElement('div');
            appendFormattedText(textWrap, item.text);
            bubble.appendChild(textWrap);
            row.appendChild(bubble);

            const recServices = Array.isArray(item.recommended_services) ? item.recommended_services : [];
            if (item.sender === 'bot' && recServices.length > 0) {
                const recList = document.createElement('div');
                recList.className = 'jk-rec-list';

                recServices.forEach(svc => {
                    if (!svc || !svc.name) return;
                    const card = document.createElement('div');
                    card.className = 'jk-rec-card';

                    const head = document.createElement('div');
                    head.className = 'jk-rec-head';

                    const nameEl = document.createElement('div');
                    nameEl.className = 'jk-rec-name';
                    nameEl.textContent = svc.name;
                    head.appendChild(nameEl);

                    const catEl = document.createElement('span');
                    catEl.className = 'jk-rec-cat';
                    catEl.textContent = 'Jasa ' + (svc.category || 'AC');
                    head.appendChild(catEl);

                    card.appendChild(head);

                    const meta = document.createElement('div');
                    meta.className = 'jk-rec-meta';
                    meta.textContent = `${formatRupiah(svc.price)} • ±${svc.duration_minutes || 60} menit`;
                    card.appendChild(meta);

                    if (svc.description) {
                        const desc = document.createElement('div');
                        desc.className = 'jk-rec-desc';
                        desc.textContent = svc.description;
                        card.appendChild(desc);
                    }

                    if (svc.booking_url) {
                        const btn = document.createElement('a');
                        btn.className = 'jk-rec-btn';
                        btn.href = svc.booking_url;
                        btn.textContent = 'Pesan Layanan Ini →';
                        card.appendChild(btn);
                    }

                    recList.appendChild(card);
                });

                row.appendChild(recList);
            } else if (item.sender === 'bot' && Array.isArray(item.actions) && item.actions.length > 0) {
                const actionsWrap = document.createElement('div');
                actionsWrap.className = 'jk-msg-actions';

                item.actions.forEach(act => {
                    if (!act || !act.url || !act.label) return;
                    const a = document.createElement('a');
                    a.className = 'jk-action-link';
                    a.href = act.url;
                    a.textContent = act.label + ' →';
                    actionsWrap.appendChild(a);
                });

                row.appendChild(actionsWrap);
            }

            messagesEl.appendChild(row);
        });

        messagesEl.scrollTop = messagesEl.scrollHeight;

        const lastBot = [...history].reverse().find(m => m.sender === 'bot');
        renderSuggestions((lastBot && lastBot.suggestions) ? lastBot.suggestions : defaultSuggestions);
    }

    function renderSuggestions(items) {
        suggestionsEl.innerHTML = '';
        if (!Array.isArray(items) || items.length === 0) return;

        items.slice(0, 6).forEach(label => {
            const btn = document.createElement('button');
            btn.type = 'button';
            btn.className = 'jk-chip';
            btn.textContent = label;
            btn.addEventListener('click', () => sendMessage(label));
            suggestionsEl.appendChild(btn);
        });
    }

    function showTyping() {
        const row = document.createElement('div');
        row.className = 'jk-msg-row bot';
        row.id = 'jkTypingRow';

        const bubble = document.createElement('div');
        bubble.className = 'jk-msg-bubble';
        bubble.innerHTML = '<span class="jk-typing"><span></span><span></span><span></span></span>';

        row.appendChild(bubble);
        messagesEl.appendChild(row);
        messagesEl.scrollTop = messagesEl.scrollHeight;
    }

    function removeTyping() {
        const el = document.getElementById('jkTypingRow');
        if (el) el.remove();
    }

    async function sendMessage(text) {
        const clean = String(text || '').trim();
        if (!clean || isBusy) return;

        isBusy = true;
        sendBtn.disabled = true;
        input.value = '';

        // Kirim maks 6 pesan terakhir agar Gemini paham konteks percakapan
        const recentHistory = history.slice(-6).map(m => ({
            sender: m.sender === 'user' ? 'user' : 'bot',
            text: String(m.text || '').slice(0, 500)
        }));

        history.push({ sender: 'user', text: clean });
        saveHistory();
        renderMessages();
        showTyping();

        try {
            const res = await fetch(endpoint, {
                method: 'POST',
                headers: {
                    'Content-Type': 'application/json',
                    'Accept': 'application/json',
                    'X-CSRF-TOKEN': csrfToken
                },
                body: JSON.stringify({
                    message: clean,
                    history: recentHistory
                })
            });

            removeTyping();

            if (!res.ok) {
                throw new Error('HTTP ' + res.status);
            }

            const data = await res.json();
            history.push({
                sender: 'bot',
                text: data.reply || 'Maaf, saya belum bisa memproses pesan itu.',
                recommended_services: Array.isArray(data.recommended_services) ? data.recommended_services : [],
                actions: Array.isArray(data.actions) ? data.actions : [],
                suggestions: Array.isArray(data.suggestions) ? data.suggestions : defaultSuggestions,
                source: data.source || 'local'
            });
        } catch (err) {
            removeTyping();
            history.push({
                sender: 'bot',
                text: 'Maaf, terjadi gangguan saat menghubungi asisten. Silakan coba lagi sebentar ya.',
                actions: [],
                suggestions: defaultSuggestions
            });
        } finally {
            isBusy = false;
            sendBtn.disabled = false;
            saveHistory();
            renderMessages();
            input.focus();
        }
    }

    function setOpen(open) {
        win.hidden = !open;
        root.classList.toggle('is-open', open);
        toggleBtn.setAttribute('aria-expanded', open ? 'true' : 'false');
        if (open) {
            messagesEl.scrollTop = messagesEl.scrollHeight;
            setTimeout(() => input.focus(), 50);
        }
    }

    toggleBtn.addEventListener('click', () => setOpen(win.hidden));
    closeBtn.addEventListener('click', () => setOpen(false));
    resetBtn.addEventListener('click', () => {
        try { sessionStorage.removeItem(storageKey); } catch (e) {}
        loadHistory();
        saveHistory();
        renderMessages();
    });

    form.addEventListener('submit', function (e) {
        e.preventDefault();
        sendMessage(input.value);
    });

    loadHistory();
    renderMessages();
})();
</script>
@endif
