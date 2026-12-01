<?php

namespace Tests\Feature;

use App\Models\KontenSekolah;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class KontenSekolahTest extends TestCase
{
    use RefreshDatabase;

    public function test_it_creates_news_with_valid_content(): void
    {
        $response = $this->postJson('/api/konten-sekolah', [
            'tipe' => 'berita',
            'judul' => 'Informasi Kegiatan Sekolah',
            'ringkasan' => 'Informasi singkat kegiatan sekolah untuk semua siswa.',
            'isi' => 'Sekolah akan mengadakan kegiatan bersama pada hari Jumat. Seluruh siswa diharapkan hadir tepat waktu.',
        ]);

        $response->assertCreated()
            ->assertJsonPath('data.judul', 'Informasi Kegiatan Sekolah');

        $this->assertDatabaseHas('konten_sekolah', [
            'judul' => 'Informasi Kegiatan Sekolah',
        ]);
    }

    public function test_it_accepts_long_content_with_repeated_common_words(): void
    {
        $this->postJson('/api/konten-sekolah', [
            'tipe' => 'berita',
            'judul' => 'Informasi Kegiatan di Sekolah',
            'isi' => 'Sekolah mengadakan kegiatan di sekolah untuk seluruh warga sekolah. Kegiatan sekolah ini membantu siswa mengenal lingkungan sekolah dan menjaga kebersihan sekolah bersama-sama.',
        ])->assertCreated();
    }

    public function test_it_rejects_invalid_news_fields_and_script_content(): void
    {
        $validData = [
            'tipe' => 'berita',
            'judul' => 'Informasi Kegiatan Sekolah',
            'ringkasan' => 'Informasi singkat kegiatan sekolah untuk semua siswa.',
            'isi' => 'Sekolah akan mengadakan kegiatan bersama pada hari Jumat. Seluruh siswa diharapkan hadir tepat waktu.',
        ];

        $invalidCases = [
            ['judul' => 'Berita', 'field' => 'judul'],
            ['judul' => '1234567890', 'field' => 'judul'],
            ['judul' => 'asdfghjkl zxcvbnm', 'field' => 'judul'],
            ['judul' => 'Berita @ Sekolah', 'field' => 'judul'],
            ['gambar_url' => 'https://example.com/banner.gif', 'field' => 'gambar_url'],
            ['ringkasan' => 'Terlalu singkat', 'field' => 'ringkasan'],
            ['isi' => 'Konten yang terlalu singkat.', 'field' => 'isi'],
            ['isi' => 'asdfghjkl zxcvbnm asdfghjkl zxcvbnm asdfghjkl zxcvbnm', 'field' => 'isi'],
            ['isi' => 'Berita ini berisi teks <script>alert("x")</script> yang dilarang.', 'field' => 'isi'],
        ];

        foreach ($invalidCases as $invalidCase) {
            $payload = $validData;
            $field = $invalidCase['field'];
            $payload[$field] = $invalidCase[$field];

            $this->postJson('/api/konten-sekolah', $payload)
                ->assertUnprocessable()
                ->assertJsonStructure(['errors' => [$field]]);
        }
    }

    public function test_it_rejects_likely_random_guide_content(): void
    {
        $validData = [
            'tipe' => 'panduan',
            'judul' => 'Panduan Kegiatan Sekolah',
            'isi' => 'Panduan ini menjelaskan langkah kegiatan sekolah secara jelas dan mudah diikuti.',
        ];

        $this->postJson('/api/konten-sekolah', [
            ...$validData,
            'judul' => 'asdfghjkl zxcvbnm',
        ])->assertUnprocessable()
            ->assertJsonStructure(['errors' => ['judul']]);

        $this->postJson('/api/konten-sekolah', [
            ...$validData,
            'isi' => 'asdfghjkl zxcvbnm asdfghjkl zxcvbnm asdfghjkl zxcvbnm',
        ])->assertUnprocessable()
            ->assertJsonStructure(['errors' => ['isi']]);
    }

    public function test_it_rejects_a_title_used_by_another_content(): void
    {
        KontenSekolah::create([
            'tipe' => 'panduan',
            'judul' => 'Informasi Kegiatan Sekolah',
            'isi' => 'Isi panduan sekolah.',
        ]);

        $this->postJson('/api/konten-sekolah', [
            'tipe' => 'berita',
            'judul' => 'Informasi Kegiatan Sekolah',
            'isi' => 'Sekolah akan mengadakan kegiatan bersama pada hari Jumat. Seluruh siswa diharapkan hadir tepat waktu.',
        ])->assertUnprocessable()
            ->assertJsonPath('errors.judul.0', 'Judul konten sudah digunakan.');
    }

    public function test_updating_content_to_inactive_hides_it_from_users(): void
    {
        $content = KontenSekolah::create([
            'tipe' => 'panduan',
            'judul' => 'Panduan Penggunaan Fasilitas',
            'isi' => 'Panduan penggunaan fasilitas sekolah.',
            'aktif' => true,
        ]);

        $this->postJson("/api/konten-sekolah/{$content->id}", [
            'tipe' => 'panduan',
            'judul' => 'Panduan Penggunaan Fasilitas',
            'isi' => 'Panduan penggunaan fasilitas sekolah.',
            'aktif' => '0',
        ])->assertOk()
            ->assertJsonPath('data.aktif', false);

        $this->getJson('/api/konten-sekolah')
            ->assertOk()
            ->assertJsonCount(0, 'data');

        $this->getJson('/api/konten-sekolah?admin=1')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.aktif', false);
    }

    public function test_scheduled_news_is_hidden_until_publish_time_arrives(): void
    {
        $this->freezeTime();
        $scheduleAt = now()->addHours(3);

        $response = $this->postJson('/api/konten-sekolah', [
            'tipe' => 'berita',
            'judul' => 'Jadwal Pengumuman Lomba Sekolah',
            'isi' => 'Pengumuman resmi mengenai lomba kebersihan dan ketertiban antar kelas akan dimulai minggu depan.',
            'publish_mode' => 'terjadwal',
            'published_at' => $scheduleAt->toIso8601String(),
        ]);

        $response->assertCreated()
            ->assertJsonPath('data.aktif', true)
            ->assertJsonPath('data.status_publikasi', 'terjadwal');

        $this->getJson('/api/konten-sekolah')
            ->assertOk()
            ->assertJsonCount(0, 'data');

        $this->getJson('/api/konten-sekolah?admin=1')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.status_publikasi', 'terjadwal');

        $this->travelTo($scheduleAt);

        $this->getJson('/api/konten-sekolah')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.judul', 'Jadwal Pengumuman Lomba Sekolah')
            ->assertJsonPath('data.0.status_publikasi', 'publik');
    }

    public function test_scheduled_publication_requires_future_datetime(): void
    {
        $this->freezeTime();

        $this->postJson('/api/konten-sekolah', [
            'tipe' => 'berita',
            'judul' => 'Berita Tanpa Tanggal Jadwal',
            'isi' => 'Sekolah akan mengadakan kegiatan bersama pada hari Jumat. Seluruh siswa diharapkan hadir tepat waktu.',
            'publish_mode' => 'terjadwal',
        ])->assertUnprocessable()
            ->assertJsonStructure(['errors' => ['published_at']]);

        $this->postJson('/api/konten-sekolah', [
            'tipe' => 'berita',
            'judul' => 'Berita Dengan Jadwal Lampau',
            'isi' => 'Sekolah akan mengadakan kegiatan bersama pada hari Jumat. Seluruh siswa diharapkan hadir tepat waktu.',
            'publish_mode' => 'terjadwal',
            'published_at' => now()->subMinute()->toIso8601String(),
        ])->assertUnprocessable()
            ->assertJsonStructure(['errors' => ['published_at']]);
    }

    public function test_publications_are_ordered_from_most_recently_published(): void
    {
        $this->freezeTime();

        // Created first, but scheduled to publish later (newest publication)
        $scheduledNews = KontenSekolah::create([
            'tipe' => 'berita',
            'judul' => 'Berita Terjadwal Lebih Baru Terbit',
            'isi' => 'Isi berita terjadwal yang dibuat lebih dulu tetapi waktu publikasinya paling baru.',
            'aktif' => true,
            'published_at' => now()->addDays(3),
        ]);

        // Created second, published immediately (older publication than scheduledNews once live)
        $this->travel(1)->days();
        $immediateNews = KontenSekolah::create([
            'tipe' => 'berita',
            'judul' => 'Berita Publikasi Langsung Kedua',
            'isi' => 'Isi berita yang dipublikasikan langsung sehari setelah berita terjadwal dibuat.',
            'aktif' => true,
            'published_at' => now(),
        ]);

        // Created third, backdated earlier publication (oldest publication)
        $olderPublished = KontenSekolah::create([
            'tipe' => 'berita',
            'judul' => 'Berita Publikasi Paling Lama',
            'isi' => 'Isi berita dengan tanggal publikasi paling awal meskipun dibuat belakangan.',
            'aktif' => true,
            'published_at' => now()->subDays(2),
        ]);

        // Move past scheduledNews publish time
        $this->travel(3)->days();

        $response = $this->getJson('/api/konten-sekolah')->assertOk();
        $ids = array_column($response->json('data'), 'id');

        $this->assertSame([
            $scheduledNews->id,
            $immediateNews->id,
            $olderPublished->id,
        ], $ids);
    }

    public function test_editing_published_content_preserves_published_at_and_draft_hides_it(): void
    {
        $this->freezeTime();
        $initialPublishedAt = now()->subDays(2);

        $content = KontenSekolah::create([
            'tipe' => 'berita',
            'judul' => 'Berita Awal Kegiatan Sekolah',
            'isi' => 'Sekolah akan mengadakan kegiatan bersama pada hari Jumat. Seluruh siswa diharapkan hadir tepat waktu.',
            'aktif' => true,
            'published_at' => $initialPublishedAt,
        ]);

        $this->postJson("/api/konten-sekolah/{$content->id}", [
            'tipe' => 'berita',
            'judul' => 'Berita Awal Kegiatan Sekolah Revisi',
            'isi' => 'Sekolah akan mengadakan kegiatan bersama pada hari Jumat. Seluruh siswa diharapkan hadir tepat waktu.',
            'publish_mode' => 'sekarang',
        ])->assertOk()
            ->assertJsonPath('data.status_publikasi', 'publik');

        $content->refresh();
        $this->assertSame($initialPublishedAt->toIso8601String(), $content->published_at->toIso8601String());

        $this->postJson("/api/konten-sekolah/{$content->id}", [
            'tipe' => 'berita',
            'judul' => 'Berita Awal Kegiatan Sekolah Revisi',
            'isi' => 'Sekolah akan mengadakan kegiatan bersama pada hari Jumat. Seluruh siswa diharapkan hadir tepat waktu.',
            'publish_mode' => 'draft',
        ])->assertOk()
            ->assertJsonPath('data.aktif', false)
            ->assertJsonPath('data.status_publikasi', 'draft');

        $this->getJson('/api/konten-sekolah')
            ->assertOk()
            ->assertJsonCount(0, 'data');
    }
}
