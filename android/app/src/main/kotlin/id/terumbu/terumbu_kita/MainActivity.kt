package id.terumbu.terumbu_kita

import android.media.AudioAttributes
import android.media.SoundPool
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Kanal SFX `terumbu_kita/sfx`: memuat WAV dari flutter_assets ke SoundPool
 * saat create, lalu `play{name}` memutarnya tanpa latensi berarti.
 */
class MainActivity : FlutterActivity() {

    private var soundPool: SoundPool? = null
    private val soundIds = HashMap<String, Int>()

    private val sfxNames = listOf(
        "action", "levelup", "streak", "quest",
        "chest_open", "chest_reward", "notify", "error",
    )

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val attributes = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_MEDIA)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
        val pool = SoundPool.Builder()
            .setMaxStreams(4)
            .setAudioAttributes(attributes)
            .build()
        soundPool = pool
        for (name in sfxNames) {
            try {
                assets.openFd("flutter_assets/assets/sounds/$name.wav")
                    .use { fd -> soundIds[name] = pool.load(fd, 1) }
            } catch (_: Exception) {
                // Aset hilang: nama itu cukup di-skip, game tetap jalan.
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "terumbu_kita/sfx",
        ).setMethodCallHandler { call, result ->
            if (call.method == "play") {
                val name = call.argument<String>("name")
                val id = name?.let { soundIds[it] }
                val played = id?.let {
                    soundPool?.play(it, 1f, 1f, 1, 0, 1f) != null
                } ?: false
                result.success(played)
            } else {
                result.notImplemented()
            }
        }
    }

    override fun onDestroy() {
        soundPool?.release()
        soundPool = null
        super.onDestroy()
    }
}
