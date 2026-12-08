<?php
require __DIR__ . '/vendor/autoload.php';
$app = require_once __DIR__ . '/bootstrap/app.php';
$app->make(Illuminate\Contracts\Console\Kernel::class)->bootstrap();

$service = App\Models\Service::find(27);
if (!$service) { fwrite(STDERR, "service 27 not found\n"); exit(2); }

$old = '0.5.119-fork.17';
$new = '0.5.119-fork.18';

// Every stored field that carries the image pin must be normalized to the
// target tag, otherwise the next Coolify redeploy resurrects the stale pin.
$fields = ['docker_compose_raw', 'docker_compose'];
foreach ($fields as $f) {
    $val = (string) $service->{$f};
    $n = substr_count($val, $old);
    echo "$f: occurrences of $old = $n (len " . strlen($val) . ")\n";
    if ($n !== 1) {
        fwrite(STDERR, "ABORT: expected exactly one occurrence of $old in $f\n");
        exit(3);
    }
}

foreach ($fields as $f) {
    $before = strlen((string) $service->{$f});
    $service->{$f} = str_replace($old, $new, (string) $service->{$f});
    $after = strlen((string) $service->{$f});
    $delta = strlen($new) - strlen($old);
    if (($after - $before) !== $delta) {
        fwrite(STDERR, "ABORT: length delta mismatch on $f (" . ($after - $before) . " vs $delta)\n");
        exit(4);
    }
}

$service->save();

// Sync the generated workdir compose with Coolify's own writer (no .env regen).
instant_remote_write_file($service->server, $service->workdir().'/docker-compose.yml', $service->docker_compose);

$check = App\Models\Service::find(27);
foreach ($fields as $f) {
    $val = (string) $check->{$f};
    echo "$f: new=" . substr_count($val, $new) . " old=" . substr_count($val, $old) . " len=" . strlen($val) . "\n";
}
echo "DONE\n";
