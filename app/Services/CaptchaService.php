<?php

namespace App\Services;

use Illuminate\Support\Facades\Session;

class CaptchaService
{
    private const SESSION_KEY = 'jasaku_captcha';
    private const CHARACTERS = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    private const CODE_LENGTH = 5;
    private const TTL_SECONDS = 600;

    /**
     * Generate a new CAPTCHA code and store it in the session.
     */
    public function generate(): string
    {
        $maxIndex = strlen(self::CHARACTERS) - 1;
        $code = '';

        for ($i = 0; $i < self::CODE_LENGTH; $i++) {
            $code .= self::CHARACTERS[random_int(0, $maxIndex)];
        }

        Session::put(self::SESSION_KEY, [
            'code' => $code,
            'expires_at' => now()->addSeconds(self::TTL_SECONDS)->timestamp,
        ]);

        return $code;
    }

    /**
     * Verify user input against the stored session CAPTCHA (case-insensitive, single-use).
     */
    public function verify(?string $input): bool
    {
        $stored = Session::pull(self::SESSION_KEY);

        if (!is_array($stored) || empty($stored['code']) || empty($stored['expires_at'])) {
            return false;
        }

        if (now()->timestamp > (int) $stored['expires_at']) {
            return false;
        }

        $normalized = strtoupper(trim((string) $input));

        return $normalized !== '' && hash_equals((string) $stored['code'], $normalized);
    }

    /**
     * Render a crisp SVG CAPTCHA image with distortion, noise lines, and dots.
     */
    public function renderSvg(string $code, string $theme = 'dark'): string
    {
        $width = 180;
        $height = 54;
        $isLight = $theme === 'light';

        $bgStart = $isLight ? '#f8fafc' : '#0f172a';
        $bgEnd = $isLight ? '#e2e8f0' : '#1e293b';
        $borderColor = $isLight ? '#cbd5e1' : '#334155';
        $textColors = $isLight
            ? ['#1d4ed8', '#0f766e', '#b45309', '#be123c', '#4338ca']
            : ['#93c5fd', '#6ee7b7', '#fcd34d', '#f9a8d4', '#c4b5fd'];
        $noiseColors = $isLight
            ? ['#94a3b8', '#64748b', '#cbd5e1']
            : ['#475569', '#334155', '#64748b'];

        $elements = [];

        // Subtle noise lines
        for ($i = 0; $i < 5; $i++) {
            $x1 = random_int(0, 40);
            $y1 = random_int(4, $height - 4);
            $cx = random_int(50, 130);
            $cy = random_int(4, $height - 4);
            $x2 = random_int(140, $width);
            $y2 = random_int(4, $height - 4);
            $stroke = $noiseColors[array_rand($noiseColors)];
            $opacity = number_format(random_int(35, 65) / 100, 2);

            $elements[] = sprintf(
                '<path d="M %d %d Q %d %d %d %d" fill="none" stroke="%s" stroke-width="1.4" stroke-opacity="%s"/>',
                $x1,
                $y1,
                $cx,
                $cy,
                $x2,
                $y2,
                $stroke,
                $opacity
            );
        }

        // Noise dots
        for ($i = 0; $i < 22; $i++) {
            $cx = random_int(6, $width - 6);
            $cy = random_int(6, $height - 6);
            $r = number_format(random_int(10, 22) / 10, 1);
            $fill = $noiseColors[array_rand($noiseColors)];
            $opacity = number_format(random_int(30, 65) / 100, 2);

            $elements[] = sprintf(
                '<circle cx="%d" cy="%d" r="%s" fill="%s" fill-opacity="%s"/>',
                $cx,
                $cy,
                $r,
                $fill,
                $opacity
            );
        }

        // Characters with slight rotation & vertical offset
        $chars = str_split($code);
        $step = ($width - 28) / max(count($chars), 1);

        foreach ($chars as $index => $char) {
            $x = (int) round(20 + ($index * $step) + random_int(-2, 3));
            $y = random_int(34, 41);
            $angle = random_int(-16, 16);
            $fontSize = random_int(25, 29);
            $color = $textColors[$index % count($textColors)];

            $elements[] = sprintf(
                '<text x="%d" y="%d" fill="%s" font-size="%d" font-weight="800" font-family="monospace, \'Courier New\', sans-serif" transform="rotate(%d %d %d)">%s</text>',
                $x,
                $y,
                $color,
                $fontSize,
                $angle,
                $x,
                $y,
                htmlspecialchars($char, ENT_QUOTES, 'UTF-8')
            );
        }

        // One light strikethrough line over characters
        $strikeColor = $noiseColors[array_rand($noiseColors)];
        $elements[] = sprintf(
            '<line x1="%d" y1="%d" x2="%d" y2="%d" stroke="%s" stroke-width="1.2" stroke-opacity="0.45"/>',
            random_int(10, 30),
            random_int(15, 40),
            random_int(150, 170),
            random_int(15, 40),
            $strikeColor
        );

        $body = implode("\n    ", $elements);
        $rectWidth = $width - 1;
        $rectHeight = $height - 1;

        return <<<SVG
<svg xmlns="http://www.w3.org/2000/svg" width="{$width}" height="{$height}" viewBox="0 0 {$width} {$height}" role="img" aria-label="Kode CAPTCHA">
    <defs>
        <linearGradient id="captchaBg" x1="0%" y1="0%" x2="100%" y2="100%">
            <stop offset="0%" stop-color="{$bgStart}"/>
            <stop offset="100%" stop-color="{$bgEnd}"/>
        </linearGradient>
    </defs>
    <rect x="0.5" y="0.5" width="{$rectWidth}" height="{$rectHeight}" rx="8" fill="url(#captchaBg)" stroke="{$borderColor}"/>
    {$body}
</svg>
SVG;
    }
}
