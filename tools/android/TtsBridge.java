package com.angelonmx.superrazer;

import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.content.pm.ResolveInfo;
import android.os.Bundle;
import android.speech.tts.TextToSpeech;
import android.speech.tts.Voice;
import java.util.List;
import java.util.Locale;

/** Lets the game pick any installed text-to-speech engine. Called from GDScript with JavaClassWrapper. */
public class TtsBridge {
    private static TextToSpeech tts;
    private static volatile boolean ready = false;
    private static int counter = 0;

    private static Context context() throws Exception {
        Class<?> thread = Class.forName("android.app.ActivityThread");
        return (Context) thread.getMethod("currentApplication").invoke(null);
    }

    /** Installed engines, one per line: package|label. */
    public static String engines() {
        try {
            Context c = context();
            PackageManager pm = c.getPackageManager();
            List<ResolveInfo> list = pm.queryIntentServices(new Intent("android.intent.action.TTS_SERVICE"), 0);
            StringBuilder out = new StringBuilder();
            for (ResolveInfo info : list) {
                String label = String.valueOf(info.loadLabel(pm));
                out.append(info.serviceInfo.packageName).append("|").append(label).append("\n");
            }
            return out.toString();
        } catch (Throwable t) {
            return "";
        }
    }

    /** Starts the given engine package (empty for the system default). */
    public static void start(String enginePackage) {
        try {
            shutdown();
            ready = false;
            Context c = context();
            TextToSpeech.OnInitListener listener = new TextToSpeech.OnInitListener() {
                @Override
                public void onInit(int status) {
                    ready = status == TextToSpeech.SUCCESS;
                }
            };
            if (enginePackage == null || enginePackage.isEmpty()) {
                tts = new TextToSpeech(c, listener);
            } else {
                tts = new TextToSpeech(c, listener, enginePackage);
            }
        } catch (Throwable t) {
            ready = false;
        }
    }

    public static boolean isReady() {
        return ready && tts != null;
    }

    /** Voices of the running engine, one per line: name|language tag. */
    public static String voices() {
        if (!isReady()) {
            return "";
        }
        try {
            StringBuilder out = new StringBuilder();
            for (Voice v : tts.getVoices()) {
                out.append(v.getName()).append("|").append(v.getLocale().toLanguageTag()).append("\n");
            }
            return out.toString();
        } catch (Throwable t) {
            return "";
        }
    }

    public static void speak(String text, String voiceName, float rate, float pitch, int volume, boolean interrupt) {
        if (!isReady()) {
            return;
        }
        try {
            if (voiceName != null && !voiceName.isEmpty()) {
                for (Voice v : tts.getVoices()) {
                    if (v.getName().equals(voiceName)) {
                        tts.setVoice(v);
                        break;
                    }
                }
            }
            tts.setSpeechRate(rate);
            tts.setPitch(pitch);
            Bundle params = new Bundle();
            params.putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, Math.max(0.1f, Math.min(1.0f, volume / 100.0f)));
            counter++;
            tts.speak(text, interrupt ? TextToSpeech.QUEUE_FLUSH : TextToSpeech.QUEUE_ADD, params, "sr" + counter);
        } catch (Throwable t) {
            // Speech is best effort.
        }
    }

    public static void stop() {
        try {
            if (tts != null) {
                tts.stop();
            }
        } catch (Throwable t) {
            // ignore
        }
    }

    public static void shutdown() {
        try {
            if (tts != null) {
                tts.stop();
                tts.shutdown();
            }
        } catch (Throwable t) {
            // ignore
        }
        tts = null;
        ready = false;
    }
}
