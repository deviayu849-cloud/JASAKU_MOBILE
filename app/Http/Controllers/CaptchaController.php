<?php

namespace App\Http\Controllers;

use App\Services\CaptchaService;
use Illuminate\Http\Request;
use Illuminate\Http\Response;

class CaptchaController extends Controller
{
    public function image(Request $request, CaptchaService $captchaService): Response
    {
        $theme = $request->query('theme') === 'light' ? 'light' : 'dark';
        $code = $captchaService->generate();
        $svg = $captchaService->renderSvg($code, $theme);

        return response($svg, 200, [
            'Content-Type' => 'image/svg+xml; charset=UTF-8',
            'Cache-Control' => 'no-store, no-cache, must-revalidate, max-age=0',
            'Pragma' => 'no-cache',
            'Expires' => '0',
        ]);
    }
}
