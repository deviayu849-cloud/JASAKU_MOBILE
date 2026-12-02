<?php

return [
    'enabled' => env('AI_ENABLED', false),
    'provider' => env('AI_PROVIDER', 'deepseek'),
    'daily_requests' => 100,
    'max_turns' => 60,
    'retention_days' => 30,
    'providers' => [
        'deepseek' => [
            'url' => 'https://api.deepseek.com',
            'key' => env('DEEPSEEK_API_KEY'),
            'model' => env('DEEPSEEK_MODEL', 'deepseek-flash'),
            'reasoning_effort' => 'low',
        ],
        'gemini' => [
            'url' => 'https://generativelanguage.googleapis.com/v1beta',
            'key' => env('GEMINI_API_KEY'),
            'model' => env('GEMINI_MODEL', 'gemini-3.1-flash-lite'),
            'reasoning_effort' => 'low',
            'thinking_budget' => env('GEMINI_THINKING_BUDGET'),
        ],
        'openai_compatible' => [
            'url' => env('AI_OPENAI_BASE_URL', 'https://api.openai.com/v1'),
            'key' => env('AI_OPENAI_API_KEY'),
            'model' => env('AI_OPENAI_MODEL', 'gpt-5-nano'),
            'reasoning_effort' => env('AI_OPENAI_REASONING_EFFORT', 'low'),
            'token_parameter' => env('AI_OPENAI_TOKEN_PARAMETER', 'max_completion_tokens'),
        ],
    ],
];
