package com.henryzhuhr.pocketstats

import android.app.ActivityManager
import android.content.Context
import android.os.*
import android.text.format.Formatter
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.grid.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.repeatOnLifecycle
import kotlinx.coroutines.delay

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContent {
            MaterialTheme(colorScheme = if (isSystemInDarkTheme()) darkColorScheme() else lightColorScheme()) {
                var readings by remember { mutableStateOf(emptyList<Pair<Int, String>>()) }
                LaunchedEffect(Unit) {
                    lifecycle.repeatOnLifecycle(Lifecycle.State.RESUMED) {
                        while (true) {
                            readings = sample()
                            delay(2000)
                        }
                    }
                }
                Surface(Modifier.fillMaxSize()) {
                    Column(Modifier.safeDrawingPadding().padding(20.dp)) {
                        Text(stringResource(R.string.app_name), style = MaterialTheme.typography.headlineMedium)
                        Text(stringResource(R.string.local), Modifier.padding(vertical = 14.dp))
                        LazyVerticalGrid(GridCells.Adaptive(260.dp),
                            horizontalArrangement = Arrangement.spacedBy(12.dp),
                            verticalArrangement = Arrangement.spacedBy(12.dp)) {
                            items(readings) { (label, value) ->
                                Card {
                                    Column(Modifier.padding(18.dp)) {
                                        Text(stringResource(label))
                                        Text(value, style = MaterialTheme.typography.headlineSmall,
                                            color = MaterialTheme.colorScheme.primary)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private fun sample(): List<Pair<Int, String>> {
        val memory = ActivityManager.MemoryInfo()
        getSystemService(ActivityManager::class.java).getMemoryInfo(memory)
        val battery = getSystemService(BatteryManager::class.java).getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY)
        fun bytes(value: Long) = Formatter.formatShortFileSize(this, value)
        return buildList {
            add(R.string.memory to bytes(memory.availMem))
            add(R.string.total to bytes(memory.totalMem))
            add(R.string.cores to Runtime.getRuntime().availableProcessors().toString())
            if (battery in 0..100) add(R.string.battery to "$battery%")
            add(R.string.storage to bytes(filesDir.usableSpace))
            addAll(diagnostics())
        }
    }
}
