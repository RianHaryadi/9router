<?php
require __DIR__ . '/vendor/autoload.php';
$app = require_once __DIR__ . '/bootstrap/app.php';
$app->make(Illuminate\Contracts\Console\Kernel::class)->bootstrap();

$OLD = 'teamdevfotre/9router:0.5.119-fork.18';
$NEW = 'teamdevfotre/9router:0.5.119-fork.19';

$service = App\Models\Service::find(27);
if (!$service) { fwrite(STDERR, "SERVICE_NOT_FOUND\n"); exit(2); }

foreach (['docker_compose_raw', 'docker_compose'] as $field) {
    $val = $service->{$field};
    if (!is_string($val)) { fwrite(STDERR, "FIELD_NOT_STRING:$field\n"); exit(3); }
    $n = substr_count($val, $OLD);
    if ($n !== 1) { fwrite(STDERR, "UNEXPECTED_COUNT:$field=$n\n"); exit(4); }
    $new = str_replace($OLD, $NEW, $val);
    $delta = strlen($NEW) - strlen($val);
    $tagDelta = strlen($NEW) - strlen($OLD);
    if ($delta !== $tagDelta) { fwrite(STDERR, "LENGTH_MISMATCH:$field delta=$delta expected=$tagDelta\n"); exit(5); }
    $service->{$field} = $new;
}
$service->save();

instant_remote_write_file($service->server, $service->workdir() . '/docker-compose.yml', $service->docker_compose);

$check = App\Models\Service::find(27);
echo "raw_new=" . substr_count($check->docker_compose_raw, $NEW) . "\n";
echo "raw_old=" . substr_count($check->docker_compose_raw, $OLD) . "\n";
echo "parsed_new=" . substr_count($check->docker_compose, $NEW) . "\n";
echo "parsed_old=" . substr_count($check->docker_compose, $OLD) . "\n";
echo "workdir=" . $check->workdir() . "\n";
echo "DONE\n";
