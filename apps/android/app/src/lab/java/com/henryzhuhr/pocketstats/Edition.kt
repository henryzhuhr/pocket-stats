package com.henryzhuhr.pocketstats

import android.os.Build

fun diagnostics() = listOf(R.string.api to Build.VERSION.SDK_INT.toString())
