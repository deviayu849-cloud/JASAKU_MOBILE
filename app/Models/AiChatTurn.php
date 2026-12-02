<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class AiChatTurn extends Model
{
    protected $guarded = [];

    protected $hidden = ['user_message', 'assistant_reply'];

    protected $casts = [
        'user_message' => 'encrypted',
        'assistant_reply' => 'encrypted',
        'service_ids' => 'array',
    ];
}
