<?php

namespace App\Models;

use Illuminate\Notifications\DatabaseNotification;

class WebDatabaseNotification extends DatabaseNotification
{
    protected $table = 'web_notifications';
}
