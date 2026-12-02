<?php

namespace App\Services\Ai;

use Illuminate\Support\Facades\Http;
use RuntimeException;

class ChatProvider
{
    public function configuration(): array
    {
        $name = config('ai.provider');
        $settings = config("ai.providers.{$name}");
        abort_unless(config('ai.enabled') && is_array($settings), 503, 'Asisten AI sedang tidak tersedia.');
        $url = parse_url($settings['url']);
        abort_unless(
            ! empty($settings['key']) && ! empty($settings['model']) &&
            mb_strlen($settings['model']) <= 120 &&
            ($url['scheme'] ?? '') === 'https' && ! empty($url['host']) &&
            ! isset($url['user']) && ! isset($url['pass']) && ! isset($url['query']) && ! isset($url['fragment']),
            503, 'Asisten AI sedang tidak tersedia.'
        );
        abort_unless(in_array($settings['reasoning_effort'] ?? null, [null, '', 'low', 'medium'], true), 503, 'Konfigurasi reasoning AI tidak valid.');
        abort_unless(in_array($settings['token_parameter'] ?? 'max_tokens', ['max_tokens', 'max_completion_tokens'], true), 503, 'Konfigurasi batas token AI tidak valid.');

        return ['name' => $name] + $settings;
    }

    public function complete(array $settings, string $system, array $messages): array
    {
        $http = Http::acceptJson()->asJson()->connectTimeout(5)->timeout(25)
            ->withOptions([
                'allow_redirects' => false,
                'progress' => function ($total, $downloaded) {
                    if ($total > 262144 || $downloaded > 262144) {
                        throw new RuntimeException('provider_response_too_large');
                    }
                },
            ]);
        $base = rtrim($settings['url'], '/');
        if ($settings['name'] === 'gemini') {
            $contents = [];
            foreach ($messages as $message) {
                $role = $message['role'] === 'assistant' ? 'model' : 'user';
                $part = ['text' => $message['content']];
                $last = array_key_last($contents);
                if ($last !== null && $contents[$last]['role'] === $role) {
                    $contents[$last]['parts'][] = $part;
                } else {
                    $contents[] = ['role' => $role, 'parts' => [$part]];
                }
            }
            $body = [
                'systemInstruction' => ['parts' => [['text' => $system]]],
                'contents' => $contents,
                'generationConfig' => [
                    'maxOutputTokens' => 2048,
                    'responseMimeType' => 'application/json',
                    'thinkingConfig' => isset($settings['thinking_budget'])
                        ? ['thinkingBudget' => (int) $settings['thinking_budget']]
                        : ['thinkingLevel' => strtoupper($settings['reasoning_effort'])],
                ],
            ];
            $response = $http->withHeaders(['x-goog-api-key' => $settings['key']])
                ->post($base.'/models/'.rawurlencode($settings['model']).':generateContent', $body);
            $data = $response->json();
            $text = data_get($data, 'candidates.0.content.parts.0.text');
            $finish = data_get($data, 'candidates.0.finishReason');
            $usage = [
                'input_tokens' => data_get($data, 'usageMetadata.promptTokenCount'),
                'output_tokens' => data_get($data, 'usageMetadata.candidatesTokenCount'),
            ];
            $validFinish = $finish === 'STOP';
        } else {
            $body = [
                'model' => $settings['model'],
                'messages' => [['role' => 'system', 'content' => $system], ...$messages],
                ($settings['token_parameter'] ?? 'max_tokens') => 2048,
                'stream' => false,
                'response_format' => ['type' => 'json_object'],
            ];
            if (! empty($settings['reasoning_effort'])) {
                $body['reasoning_effort'] = $settings['reasoning_effort'];
            }
            if ($settings['name'] === 'deepseek') {
                $body['thinking'] = ['type' => 'enabled'];
            }
            $response = $http->withToken($settings['key'])->post($base.'/chat/completions', $body);
            $data = $response->json();
            $text = data_get($data, 'choices.0.message.content');
            $validFinish = data_get($data, 'choices.0.finish_reason') === 'stop';
            $usage = [
                'input_tokens' => data_get($data, 'usage.prompt_tokens'),
                'output_tokens' => data_get($data, 'usage.completion_tokens'),
            ];
        }
        if (! $response->successful() || ! $validFinish || ! is_string($text) || strlen($text) > 20000) {
            throw new RuntimeException('invalid_provider_response');
        }
        $answer = json_decode($text, true, 16, JSON_THROW_ON_ERROR);
        if (! is_array($answer) || ! is_string($answer['reply'] ?? null) ||
            trim($answer['reply']) === '' || mb_strlen($answer['reply']) > 4000 ||
            ! is_array($answer['service_ids'] ?? null) || count($answer['service_ids']) > 3 ||
            array_filter($answer['service_ids'], fn ($id) => ! is_int($id) || $id < 1)) {
            throw new RuntimeException('invalid_provider_response');
        }

        return ['reply' => trim($answer['reply']), 'service_ids' => array_values(array_unique($answer['service_ids']))] +
            array_map(fn ($value) => is_int($value) && $value >= 0 ? min($value, 1000000) : null, $usage);
    }
}
