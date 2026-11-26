<?php

return [
    'credentials' => base_path(
        env('FIREBASE_CREDENTIALS', 'storage/app/firebase/service-account.json')
    ),
];
