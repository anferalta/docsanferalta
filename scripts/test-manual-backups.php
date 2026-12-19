<?php
// Isolated filesystem + fake PDO: never opens the application's database or sends mail.
require dirname(__DIR__) . '/vendor/autoload.php';
$fixture = dirname(__DIR__) . '/dist/manual-backups-test-' . bin2hex(random_bytes(5));
mkdir($fixture, 0770, true);
define('STORAGE_PATH', $fixture);
define('STORAGE_LOGS', $fixture . '/private-logs');
set_error_handler(static function ($level, $message) { throw new RuntimeException($message); });
$make = static function (string $class, array $properties) {
    $reflection = new ReflectionClass($class);
    $service = $reflection->newInstanceWithoutConstructor();
    foreach ($properties as $key => $value) $reflection->getProperty($key)->setValue($service, $value);
    return $service;
};
$pdo = new class extends PDO {
    public function __construct() {}
    public function query(string $query, ?int $fetchMode = null, mixed ...$args): PDOStatement|false {
        return new class($query) extends PDOStatement {
            public function __construct(private string $query) {}
            public function fetchAll(int $mode = PDO::FETCH_DEFAULT, mixed ...$args): array {
                return $this->query === 'SHOW TABLES' ? ['example'] : [['id'=>1,'text'=>"ação d'água"]];
            }
            public function fetch(int $mode = PDO::FETCH_DEFAULT, int $orientation = PDO::FETCH_ORI_NEXT, int $offset = 0): mixed {
                return ['Create Table'=>'CREATE TABLE `example` (`id` INT, `text` TEXT)'];
            }
        };
    }
    public function quote(string $string, int $type = PDO::PARAM_STR): string|false { return "'" . str_replace("'", "''", $string) . "'"; }
};
mkdir($fixture . '/db');
$db = $make(App\Services\DatabaseBackupService::class, ['baseDir'=>$fixture.'/db/', 'logFile'=>$fixture.'/db.log', 'pdo'=>$pdo]);
$archive = $db->criar();
$zip = new ZipArchive();
if ($zip->open($archive, ZipArchive::CHECKCONS) !== true) throw new RuntimeException('Invalid SQL ZIP');
$sql = $zip->getFromName('backup.sql'); $zip->close();
if (!str_contains($sql, 'CREATE TABLE `example`') || !str_contains($sql, "ação d''água") || strlen($sql) >= 1024) throw new RuntimeException('Small SQL dump did not round-trip');
mkdir($fixture.'/documents'); mkdir($fixture.'/files');
file_put_contents($fixture.'/documents/example.txt', 'Document fixture');
$files = $make(App\Services\FileBackupService::class, ['baseDir'=>$fixture.'/files/', 'sourceDir'=>$fixture.'/documents/']);
$archive = $files->criar();
if ($zip->open($archive, ZipArchive::CHECKCONS) !== true || $zip->getFromName('example.txt') !== 'Document fixture') throw new RuntimeException('File ZIP did not round-trip');
$zip->close();
class ManualBackupLogFixture { public static int $count = 0; public static function registar(...$args) { self::$count++; } }
class ManualBackupMailFixture { public static function enviar(...$args) { throw new RuntimeException('Simulated SMTP failure'); } }
class_alias(ManualBackupLogFixture::class, App\Models\LogSistema::class);
class_alias(ManualBackupMailFixture::class, App\Services\EmailService::class);
$_ENV['ADMIN_EMAILS'] = 'fixture@example.invalid';
App\Services\BackupLogger::registar('BD', '', false, 'Simulated backup failure');
if (ManualBackupLogFixture::$count !== 1) throw new RuntimeException('Backup error was not logged');
echo "PASS: small SQL + Unicode/quotes preserved; document ZIP readable; SMTP failure does not hide backup result. No database or email used.\n";
