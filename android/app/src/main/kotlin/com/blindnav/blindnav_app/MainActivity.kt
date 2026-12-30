package com.blindnav.blindnav_app

import android.Manifest
import android.content.pm.PackageManager
import android.media.AudioFormat
import android.media.AudioRecord
import android.media.MediaRecorder
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.concurrent.atomic.AtomicBoolean

class MainActivity : FlutterActivity() {
	private val chName = "com.blindnav.pbl6/ptt"
	private val reqMic = 4107
	private val sr = 16000
	private val maxBytes = sr * 2 * 30
	private var permResult: MethodChannel.Result? = null
	private val isRec = AtomicBoolean(false)
	private var recObj: AudioRecord? = null
	private var recThr: Thread? = null
	private var pcmBuf = ByteArrayOutputStream()

	override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
		super.configureFlutterEngine(flutterEngine)
		MethodChannel(flutterEngine.dartExecutor.binaryMessenger, chName).setMethodCallHandler { call, result ->
			when (call.method) {
				"hasPermission" -> result.success(hasMic())
				"requestPermission" -> {
					if (hasMic()) {
						result.success(true)
					} else {
						permResult = result
						ActivityCompat.requestPermissions(this, arrayOf(Manifest.permission.RECORD_AUDIO), reqMic)
					}
				}
				"start" -> startRec(result)
				"stop" -> stopRec(result, true)
				"cancel" -> stopRec(result, false)
				else -> result.notImplemented()
			}
		}
	}

	private fun hasMic(): Boolean =
		ContextCompat.checkSelfPermission(this, Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED

	override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
		super.onRequestPermissionsResult(requestCode, permissions, grantResults)
		if (requestCode == reqMic) {
			val ok = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
			permResult?.success(ok)
			permResult = null
		}
	}

	private fun startRec(result: MethodChannel.Result) {
		if (!hasMic()) {
			result.error("NO_PERM", "Chưa cấp quyền micro.", null)
			return
		}
		if (isRec.get()) {
			result.success(true)
			return
		}
		val minBuf = AudioRecord.getMinBufferSize(sr, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT)
		val bufSz = maxOf(minBuf * 2, 4096)
		val ar = try {
			AudioRecord(MediaRecorder.AudioSource.MIC, sr, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT, bufSz)
		} catch (e: SecurityException) {
			result.error("NO_PERM", "Chưa cấp quyền micro.", null)
			return
		}
		if (ar.state != AudioRecord.STATE_INITIALIZED) {
			ar.release()
			result.error("INIT_FAIL", "Không mở được micro thiết bị.", null)
			return
		}
		pcmBuf = ByteArrayOutputStream()
		recObj = ar
		isRec.set(true)
		try {
			ar.startRecording()
		} catch (e: Exception) {
			isRec.set(false)
			ar.release()
			recObj = null
			result.error("START_FAIL", e.message ?: "Lỗi bắt đầu thu âm.", null)
			return
		}
		recThr = Thread {
			val tmp = ByteArray(2048)
			try {
				while (isRec.get() && pcmBuf.size() < maxBytes) {
					val n = ar.read(tmp, 0, tmp.size)
					if (n > 0) {
						synchronized(pcmBuf) {
							val rem = maxBytes - pcmBuf.size()
							if (rem > 0) pcmBuf.write(tmp, 0, minOf(n, rem))
						}
					}
				}
			} finally {
				try { ar.stop() } catch (_: Exception) {}
				ar.release()
			}
		}.apply { start() }
		result.success(true)
	}

	private fun stopRec(result: MethodChannel.Result, wantWav: Boolean) {
		isRec.set(false)
		val thr = recThr
		recThr = null
		recObj = null
		Thread {
			try { thr?.join(1200) } catch (_: Exception) {}
			if (!wantWav) {
				runOnUiThread { result.success(null) }
				return@Thread
			}
			val pcm = synchronized(pcmBuf) { pcmBuf.toByteArray() }
			val wav = buildWav(pcm)
			runOnUiThread { result.success(wav) }
		}.start()
	}

	private fun buildWav(pcm: ByteArray): ByteArray {
		val hdr = ByteBuffer.allocate(44).order(ByteOrder.LITTLE_ENDIAN)
		hdr.put("RIFF".toByteArray())
		hdr.putInt(36 + pcm.size)
		hdr.put("WAVE".toByteArray())
		hdr.put("fmt ".toByteArray())
		hdr.putInt(16)
		hdr.putShort(1)
		hdr.putShort(1)
		hdr.putInt(sr)
		hdr.putInt(sr * 2)
		hdr.putShort(2)
		hdr.putShort(16)
		hdr.put("data".toByteArray())
		hdr.putInt(pcm.size)
		return hdr.array() + pcm
	}

	override fun onDestroy() {
		isRec.set(false)
		try { recObj?.release() } catch (_: Exception) {}
		super.onDestroy()
	}
}
