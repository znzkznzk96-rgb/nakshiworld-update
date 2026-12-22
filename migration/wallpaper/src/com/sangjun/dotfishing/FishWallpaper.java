package com.sangjun.dotfishing;

import android.graphics.Canvas;
import android.os.Build;
import android.os.Handler;
import android.os.Looper;
import android.os.SystemClock;
import android.service.wallpaper.WallpaperService;
import android.view.SurfaceHolder;
import java.io.File;
import java.io.FileInputStream;
import java.io.InputStream;
import org.json.JSONObject;

/** 움직이는 배경화면. 화면에 보일 때만 그리고, 다시 보일 때 게임 저장이 바뀌었으면 새로 읽는다. */
public final class FishWallpaper extends WallpaperService {
    private static final int FRAME_MS = 33;

    @Override public Engine onCreateEngine() { return new Tank(); }

    private final class Tank extends Engine {
        private final Handler handler = new Handler(Looper.getMainLooper());
        private final Runnable frame = this::frame;
        // 자원 묶음 이름(com.godot.game)이 앱 이름과 달라 아이콘 자원에서 읽는다
        private final FishScene scene = new FishScene(getResources(), getResources().getResourcePackageName(getApplicationInfo().icon));
        private long stamp = -1;
        private int w, h;
        private boolean visible;

        @Override public void onSurfaceChanged(SurfaceHolder holder, int format, int width, int height) {
            w = width; h = height; stamp = -1;
            refresh();
        }

        @Override public void onVisibilityChanged(boolean v) {
            visible = v;
            refresh();
        }

        @Override public void onSurfaceDestroyed(SurfaceHolder holder) { visible = false; handler.removeCallbacks(frame); }

        private void refresh() {
            handler.removeCallbacks(frame);
            if (!visible || w == 0) return;
            File save = new File(getFilesDir(), "save.json");
            if (stamp != save.lastModified()) {
                stamp = save.lastModified();
                JSONObject data = read(save);
                scene.load(data != null ? data : read(new File(getFilesDir(), "save.json.bak")), w, h);
            }
            frame();
        }

        private void frame() {
            SurfaceHolder holder = getSurfaceHolder();
            Canvas c = Build.VERSION.SDK_INT >= 26 ? holder.lockHardwareCanvas() : holder.lockCanvas();
            if (c != null) {
                try { scene.draw(c, SystemClock.elapsedRealtime() / 1000.0); }
                finally { holder.unlockCanvasAndPost(c); }
            }
            handler.postDelayed(frame, FRAME_MS);
        }
    }

    static JSONObject read(File f) {
        try (InputStream in = new FileInputStream(f)) {
            byte[] b = new byte[(int) f.length()];
            int n = 0, r;
            while (n < b.length && (r = in.read(b, n, b.length - n)) > 0) n += r;
            return new JSONObject(new String(b, 0, n, "UTF-8"));
        } catch (Exception e) { return null; }   // 저장이 없거나 깨졌으면 .bak → 풍경만
    }
}
