<?php

declare(strict_types=1);

namespace App;

use Rapira\Http\Request;

final class App
{
    private int $handled = 0;

    public function handle(Request $request): string
    {
        $this->handled++;

        return sprintf(
            "Hello from Rapira dispatcher on PHP %s\n%s %s\nrequests handled by this worker: %d\n",
            PHP_VERSION,
            $request->method,
            $request->target,
            $this->handled,
        );
    }
}
