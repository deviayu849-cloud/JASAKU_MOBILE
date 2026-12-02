<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

class AiConversation extends Model
{
    use HasUuids;

    protected $guarded = [];

    protected $hidden = ['user_id', 'lease', 'busy_until'];

    protected $casts = ['busy_until' => 'datetime'];

    public function turns(): HasMany
    {
        return $this->hasMany(AiChatTurn::class, 'conversation_id');
    }
}
