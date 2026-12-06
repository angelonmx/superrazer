package com.angelonmx.superrazer;

import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageInfo;
import android.content.pm.PackageManager;
import android.net.Uri;
import android.os.Build;
import android.provider.Settings;

import java.util.Arrays;

/** Android-only bridge used by the in-app updater through Godot's JavaClassWrapper. */
public final class UpdaterBridge {
    private static Context context() throws Exception {
        Class<?> thread = Class.forName("android.app.ActivityThread");
        return (Context) thread.getMethod("currentApplication").invoke(null);
    }

    public static boolean canInstallPackages() {
        try {
            Context c = context();
            return Build.VERSION.SDK_INT < 26 || c.getPackageManager().canRequestPackageInstalls();
        } catch (Throwable t) {
            return false;
        }
    }

    /** Opens Android's per-app unknown-app-sources setting only after the player taps Update. */
    public static boolean openInstallSettings() {
        try {
            Context c = context();
            if (Build.VERSION.SDK_INT < 26 || c.getPackageManager().canRequestPackageInstalls()) return true;
            Intent intent = new Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                    Uri.parse("package:" + c.getPackageName()));
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
            c.startActivity(intent);
            return true;
        } catch (Throwable t) {
            return false;
        }
    }

    /** Returns a short status for GDScript; Android still presents and requires its own confirmation. */
    public static String installDownloadedApk() {
        try {
            Context c = context();
            if (Build.VERSION.SDK_INT >= 26 && !c.getPackageManager().canRequestPackageInstalls()) return "permission_required";
            java.io.File apk = new java.io.File(c.getFilesDir(), "updates/superrazer.apk");
            if (!apk.isFile() || apk.length() <= 0) return "invalid_apk";
            PackageManager pm = c.getPackageManager();
            int flags = Build.VERSION.SDK_INT >= 28
                    ? PackageManager.GET_SIGNING_CERTIFICATES : PackageManager.GET_SIGNATURES;
            PackageInfo archive = pm.getPackageArchiveInfo(apk.getAbsolutePath(), flags);
            if (archive == null || archive.packageName == null) return "invalid_apk";
            if (!c.getPackageName().equals(archive.packageName)) return "package_mismatch";
            PackageInfo installed = pm.getPackageInfo(c.getPackageName(), flags);
            if (!sameSigner(installed, archive)) return "signature_mismatch";

            Uri uri = Uri.parse("content://" + c.getPackageName() + ".updater/updates/superrazer.apk");
            Intent intent = new Intent(Intent.ACTION_INSTALL_PACKAGE);
            intent.setDataAndType(uri, "application/vnd.android.package-archive");
            intent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION | Intent.FLAG_ACTIVITY_NEW_TASK);
            intent.putExtra(Intent.EXTRA_NOT_UNKNOWN_SOURCE, true);
            c.startActivity(intent);
            return "install_started";
        } catch (Throwable t) {
            return "installer_error";
        }
    }

    private static boolean sameSigner(PackageInfo installed, PackageInfo archive) {
        try {
            if (Build.VERSION.SDK_INT >= 28) {
                if (installed.signingInfo == null || archive.signingInfo == null) return false;
                android.content.pm.Signature[] oldSigners = installed.signingInfo.getApkContentsSigners();
                android.content.pm.Signature[] newSigners = archive.signingInfo.getApkContentsSigners();
                if (oldSigners == null || newSigners == null || oldSigners.length != newSigners.length) return false;
                String[] oldValues = new String[oldSigners.length];
                String[] newValues = new String[newSigners.length];
                for (int i = 0; i < oldSigners.length; i++) oldValues[i] = oldSigners[i].toCharsString();
                for (int i = 0; i < newSigners.length; i++) newValues[i] = newSigners[i].toCharsString();
                Arrays.sort(oldValues);
                Arrays.sort(newValues);
                return Arrays.equals(oldValues, newValues);
            }
            if (installed.signatures == null || archive.signatures == null
                    || installed.signatures.length != archive.signatures.length) return false;
            String[] oldValues = new String[installed.signatures.length];
            String[] newValues = new String[archive.signatures.length];
            for (int i = 0; i < installed.signatures.length; i++) oldValues[i] = installed.signatures[i].toCharsString();
            for (int i = 0; i < archive.signatures.length; i++) newValues[i] = archive.signatures[i].toCharsString();
            Arrays.sort(oldValues);
            Arrays.sort(newValues);
            return Arrays.equals(oldValues, newValues);
        } catch (Throwable t) {
            return false;
        }
    }
}
