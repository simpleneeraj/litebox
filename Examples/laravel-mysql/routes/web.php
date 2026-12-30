<?php

use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Route;

Route::get('/', function () {
    DB::table('visits')->insert(['at' => now()]);

    return response('Visits saved in MySQL: '.DB::table('visits')->count()."\n")
        ->header('Content-Type', 'text/plain');
});
