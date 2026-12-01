<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('konten_sekolah', function (Blueprint $table) {
            $table->timestamp('published_at')->nullable()->after('aktif');
        });

        DB::table('konten_sekolah')
            ->whereNull('published_at')
            ->where('aktif', true)
            ->update(['published_at' => DB::raw('created_at')]);
    }

    public function down(): void
    {
        Schema::table('konten_sekolah', function (Blueprint $table) {
            $table->dropColumn('published_at');
        });
    }
};
