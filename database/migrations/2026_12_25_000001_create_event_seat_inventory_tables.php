<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('venues', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->string('name', 160);
            $table->timestampsTz();
        });

        Schema::create('events', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->uuid('venue_id');
            $table->string('name', 200);
            $table->timestampTz('starts_at');
            $table->string('status', 24)->default('draft');
            $table->timestampsTz();
            $table->foreign('venue_id')->references('id')->on('venues');
            $table->unique(['venue_id', 'id']);
            $table->index(['venue_id', 'starts_at']);
        });

        Schema::create('seats', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->uuid('venue_id');
            $table->string('section', 80);
            $table->string('row_label', 32);
            $table->string('seat_label', 32);
            $table->timestampsTz();
            $table->foreign('venue_id')->references('id')->on('venues');
            $table->unique(['venue_id', 'id']);
            $table->unique(['venue_id', 'section', 'row_label', 'seat_label'], 'seats_venue_position_unique');
        });

        Schema::create('event_seat_inventory', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->uuid('venue_id');
            $table->uuid('event_id');
            $table->uuid('seat_id');
            $table->string('state', 16)->default('available');
            $table->uuid('hold_id')->nullable();
            $table->timestampTz('hold_expires_at')->nullable();
            $table->uuid('booking_id')->nullable();
            $table->unsignedBigInteger('version')->default(0);
            $table->timestampsTz();
            $table->foreign(['venue_id', 'event_id'])->references(['venue_id', 'id'])->on('events');
            $table->foreign(['venue_id', 'seat_id'])->references(['venue_id', 'id'])->on('seats');
            $table->unique(['event_id', 'seat_id'], 'event_seat_inventory_event_seat_unique');
            $table->index(['event_id', 'state'], 'event_seat_inventory_availability_index');
        });

        DB::statement("ALTER TABLE event_seat_inventory ADD CONSTRAINT event_seat_inventory_state_check CHECK ((state = 'available' AND hold_id IS NULL AND hold_expires_at IS NULL AND booking_id IS NULL) OR (state = 'held' AND hold_id IS NOT NULL AND hold_expires_at IS NOT NULL AND booking_id IS NULL) OR (state = 'booked' AND hold_id IS NULL AND hold_expires_at IS NULL AND booking_id IS NOT NULL))");
        DB::statement("ALTER TABLE event_seat_inventory ADD CONSTRAINT event_seat_inventory_state_value_check CHECK (state IN ('available', 'held', 'booked'))");
        DB::statement("ALTER TABLE event_seat_inventory ADD CONSTRAINT event_seat_inventory_version_check CHECK (version >= 0)");
        DB::statement("CREATE INDEX event_seat_inventory_expired_holds_index ON event_seat_inventory (hold_expires_at, id) WHERE state = 'held'");
    }

    public function down(): void
    {
        Schema::dropIfExists('event_seat_inventory');
        Schema::dropIfExists('seats');
        Schema::dropIfExists('events');
        Schema::dropIfExists('venues');
    }
};
