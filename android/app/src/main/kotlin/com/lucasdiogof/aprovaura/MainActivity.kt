package com.lucasdiogof.aprovaura

import android.os.Bundle
import androidx.activity.enableEdgeToEdge
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    // Android 15 (API 35): tela cheia pela API moderna, sem setStatusBarColor/setNavigationBarColor depreciados.
    override fun onCreate(savedInstanceState: Bundle?) {
        enableEdgeToEdge()
        super.onCreate(savedInstanceState)
    }
}
