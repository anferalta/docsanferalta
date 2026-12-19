<?php

namespace App\Models;

use App\Core\Model;

class DocumentoTramitacaoAnexo extends Model
{
    protected string $table = 'documento_tramitacao_anexos';
    protected string $primaryKey = 'id';

    public ?int $id = null;
    public ?int $tramitacao_id = null;
    public ?string $ficheiro = null;
    public ?string $ficheiro_original = null;
    public ?string $caminho = null;
    public ?int $tamanho = null;
    public ?string $mime_type = null;
    public ?string $criado_em = null;

    public function caminhoAbsoluto()
    {
        return STORAGE_TRAMITACAO . '/' . $this->caminho . $this->ficheiro;
    }

    public static function anexosPorHistorico($id): array
    {
        return self::query()
            ->where('tramitacao_id', '=', (int) $id)
            ->orderBy('criado_em', 'ASC')
            ->get();
    }

    public static function guardarAnexos(int $tramitacao_id): void
    {
        if (empty($_FILES['anexos']['name'][0])) {
            return;
        }

        // ⭐ TIPOS PERMITIDOS NA TRAMITAÇÃO
        $permitidos = [
            'image/jpeg',
            'image/png',
            'image/gif',
            'image/webp',
            'application/pdf',
            'application/msword',
            'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
            'application/vnd.ms-excel',
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
            'application/zip',
            'application/x-rar',
            'text/plain', // ⭐ AGORA ACEITA TXT, LOG, INI, CSV, ETC.
        ];

        foreach ($_FILES['anexos']['name'] as $i => $nomeOriginal) {

            $erro = $_FILES['anexos']['error'][$i] ?? UPLOAD_ERR_NO_FILE;
            if ($erro === UPLOAD_ERR_NO_FILE) {
                continue;
            }
            if ($erro !== UPLOAD_ERR_OK) {
                throw new \RuntimeException('Não foi possível receber o anexo. Verifique o tamanho do ficheiro e tente novamente.');
            }

            $tmp      = $_FILES['anexos']['tmp_name'][$i];
            $tamanho  = $_FILES['anexos']['size'][$i];
            $mime     = mime_content_type($tmp);

            // ⭐ Validação MIME
            if (!in_array($mime, $permitidos)) {
                throw new \Exception("Tipo de ficheiro não permitido: {$mime}");
            }

            $ficheiro = uniqid() . '_' . preg_replace('/[^A-Za-z0-9_\.\-]/', '_', $nomeOriginal);
            $caminho  = $tramitacao_id . '/';

            $destinoDir = STORAGE_TRAMITACAO . '/' . $caminho;

            if (!is_dir($destinoDir)) {
                if (!mkdir($destinoDir, 0770, true) && !is_dir($destinoDir)) {
                    throw new \RuntimeException('Não foi possível criar a pasta dos anexos de tramitação.');
                }
            }

            \App\Services\UploadPolicy::validarUpload($tmp, $nomeOriginal);
            if (!move_uploaded_file($tmp, $destinoDir . $ficheiro)) {
                throw new \RuntimeException('Não foi possível guardar o anexo de tramitação. Verifique as permissões de escrita.');
            }

            self::create([
                'tramitacao_id'     => $tramitacao_id,
                'ficheiro'          => $ficheiro,
                'ficheiro_original' => $nomeOriginal,
                'caminho'           => $caminho,
                'tamanho'           => $tamanho,
                'mime_type'         => $mime,
            ]);
        }
    }
}
