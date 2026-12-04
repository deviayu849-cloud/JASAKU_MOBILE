@php
    $captchaTheme = ($theme ?? 'dark') === 'light' ? 'light' : 'dark';
    $captchaBaseUrl = route('captcha.image', ['theme' => $captchaTheme]);
    $captchaInitialUrl = $captchaBaseUrl . '&t=' . urlencode(uniqid('', true));
    $captchaLabelClass = $labelClass ?? ($captchaTheme === 'light' ? 'form-label' : 'f-label');
    $captchaInputClass = $inputClass ?? ($captchaTheme === 'light' ? 'form-control' : 'f-control');
    $captchaErrorClass = $errorClass ?? ($captchaTheme === 'light' ? 'invalid-feedback d-block' : 'f-error');
    $captchaGroupClass = $groupClass ?? ($captchaTheme === 'light' ? 'mb-3' : 'form-group');
@endphp

<div class="{{ $captchaGroupClass }} captcha-field captcha-theme-{{ $captchaTheme }}">
    <label for="captcha" class="{{ $captchaLabelClass }}">Kode Keamanan (CAPTCHA)</label>

    <div class="captcha-row">
        <div class="captcha-img-wrap">
            <img
                id="captcha-image"
                src="{{ $captchaInitialUrl }}"
                data-base-url="{{ $captchaBaseUrl }}"
                alt="Kode CAPTCHA"
                width="180"
                height="54"
                draggable="false"
            >
        </div>
        <button
            type="button"
            id="captcha-refresh-btn"
            class="captcha-refresh-btn"
            title="Muat ulang kode CAPTCHA"
            aria-label="Muat ulang kode CAPTCHA"
        >
            <i class="bi bi-arrow-clockwise"></i>
            <span>Ganti</span>
        </button>
    </div>

    <input
        type="text"
        id="captcha"
        name="captcha"
        class="{{ $captchaInputClass }} captcha-input @error('captcha') is-invalid @enderror"
        placeholder="Masukkan 5 kode di atas"
        maxlength="5"
        autocomplete="off"
        spellcheck="false"
        required
    >

    @error('captcha')
        <div class="{{ $captchaErrorClass }}">{{ $message }}</div>
    @enderror
</div>

@once
    <style>
        .captcha-row {
            display: flex;
            align-items: center;
            gap: 10px;
            margin-bottom: 10px;
        }
        .captcha-img-wrap {
            display: inline-flex;
            align-items: center;
            justify-content: center;
            border-radius: 8px;
            overflow: hidden;
            user-select: none;
            -webkit-user-select: none;
            flex-shrink: 0;
        }
        .captcha-img-wrap img {
            display: block;
            height: 54px;
            width: 180px;
            border-radius: 8px;
        }
        .captcha-refresh-btn {
            display: inline-flex;
            align-items: center;
            justify-content: center;
            gap: 6px;
            height: 54px;
            padding: 0 14px;
            border-radius: 8px;
            font-size: 13px;
            font-weight: 600;
            cursor: pointer;
            transition: all 0.2s ease;
            flex-shrink: 0;
        }
        .captcha-theme-dark .captcha-refresh-btn {
            background: var(--bg-elevated, #1a2234);
            border: 1px solid var(--border, rgba(255, 255, 255, 0.08));
            color: var(--text-secondary, #94a3b8);
        }
        .captcha-theme-dark .captcha-refresh-btn:hover {
            border-color: rgba(59, 130, 246, 0.5);
            color: var(--blue-300, #93c5fd);
            background: rgba(37, 99, 235, 0.12);
        }
        .captcha-theme-light .captcha-refresh-btn {
            background: #f8fafc;
            border: 1px solid #cbd5e1;
            color: #334155;
        }
        .captcha-theme-light .captcha-refresh-btn:hover {
            background: #e2e8f0;
            border-color: #94a3b8;
            color: #0f172a;
        }
        .captcha-refresh-btn.spinning i {
            animation: captchaSpin 0.45s linear;
        }
        @keyframes captchaSpin {
            from { transform: rotate(0deg); }
            to { transform: rotate(360deg); }
        }
        .captcha-input {
            text-transform: uppercase;
            letter-spacing: 3px;
            font-weight: 600;
        }
        .captcha-input::placeholder {
            text-transform: none;
            letter-spacing: normal;
            font-weight: 400;
        }
    </style>
    <script>
        document.addEventListener('DOMContentLoaded', function () {
            const refreshBtn = document.getElementById('captcha-refresh-btn');
            const captchaImg = document.getElementById('captcha-image');
            const captchaInput = document.getElementById('captcha');

            if (!refreshBtn || !captchaImg) {
                return;
            }

            refreshBtn.addEventListener('click', function () {
                const baseUrl = captchaImg.getAttribute('data-base-url');
                refreshBtn.classList.add('spinning');
                captchaImg.src = baseUrl + '&t=' + Date.now();

                if (captchaInput) {
                    captchaInput.value = '';
                    captchaInput.focus();
                }

                setTimeout(function () {
                    refreshBtn.classList.remove('spinning');
                }, 460);
            });
        });
    </script>
@endonce
