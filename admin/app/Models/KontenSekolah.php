<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class KontenSekolah extends Model
{
    protected $table = 'konten_sekolah';

    protected $fillable = [
        'tipe',
        'judul',
        'ringkasan',
        'gambar',
        'isi',
        'aktif',
        'published_at',
    ];

    protected $casts = [
        'aktif' => 'boolean',
        'published_at' => 'datetime',
    ];

    protected $appends = [
        'gambar_url',
        'status_publikasi',
    ];

    public function scopePublished($query)
    {
        return $query->where('aktif', true)
            ->where(function ($subQuery) {
                $subQuery->whereNull('published_at')
                    ->orWhere('published_at', '<=', now());
            });
    }

    public function scopeOrderByPublished($query)
    {
        return $query->orderByRaw('COALESCE(published_at, created_at) DESC')
            ->orderByDesc('id');
    }

    public function getStatusPublikasiAttribute(): string
    {
        if (! $this->aktif) {
            return 'draft';
        }

        if ($this->published_at && $this->published_at->isFuture()) {
            return 'terjadwal';
        }

        return 'publik';
    }

    public function getGambarUrlAttribute(): ?string
    {
        if (! $this->gambar) {
            return null;
        }

        if (str_starts_with($this->gambar, 'http://') || str_starts_with($this->gambar, 'https://')) {
            return $this->gambar;
        }

        return url('storage/'.$this->gambar);
    }
}
