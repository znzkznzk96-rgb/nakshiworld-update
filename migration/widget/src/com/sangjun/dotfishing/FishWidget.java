package com.sangjun.dotfishing;

import android.app.PendingIntent;
import android.appwidget.AppWidgetManager;
import android.appwidget.AppWidgetProvider;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.content.res.Resources;
import android.graphics.Bitmap;
import android.os.Bundle;
import android.widget.RemoteViews;
import java.io.File;
import java.io.FileInputStream;
import java.io.InputStream;
import java.util.ArrayList;
import java.util.List;
import org.json.JSONArray;
import org.json.JSONObject;

/** 홈 화면 수족관 위젯. 게임 저장(save.json)의 수족관 물고기가 헤엄치고, 누르면 게임이 열린다. */
public final class FishWidget extends AppWidgetProvider {
    static final int SPECIES = 120, SLOTS = 24;
    // gen_res.py가 정한 자리별 출발 위치와 방향(동작 자원과 짝이 맞아야 한다)
    static float home(int slot) { return (float) (0.2 + 0.6 * ((slot * 0.754878 + 0.35) % 1)); }
    static boolean left(int slot) { return slot % 2 == 1; }

    @Override public void onUpdate(Context c, AppWidgetManager m, int[] ids) { for (int id : ids) show(c, m, id); }

    @Override public void onAppWidgetOptionsChanged(Context c, AppWidgetManager m, int id, Bundle o) { show(c, m, id); }

    static void refresh(Context c) {
        AppWidgetManager m = AppWidgetManager.getInstance(c);
        for (int id : m.getAppWidgetIds(new ComponentName(c, FishWidget.class))) show(c, m, id);
    }

    private static void show(Context c, AppWidgetManager m, int id) {
        Bundle o = m.getAppWidgetOptions(id);
        float d = c.getResources().getDisplayMetrics().density;
        // 세로 화면에서의 크기 = 가장 좁은 폭 × 가장 큰 높이
        int w = Math.round(o.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 320) * d), h = Math.round(o.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 130) * d);
        List<double[]> fish = aquarium(c.getFilesDir());
        // 그림 용량 한도는 폰이 정한다(플립은 접은 채 켜면 작게 잡힌다). 넘으면 조금씩 가볍게 다시 만든다
        for (long most = 11000000; most > 200000; most = most * 3 / 4) {
            try { m.updateAppWidget(id, views(c, Math.max(w, 80), Math.max(h, 50), fish, most)); return; }
            catch (IllegalArgumentException e) { android.util.Log.w("FishWidget", e.getMessage()); }
        }
    }

    static RemoteViews views(Context c, int w, int h, List<double[]> fish, long most) {
        Resources r = c.getResources();
        String pkg = r.getResourcePackageName(c.getApplicationInfo().icon);   // 자원 묶음 이름(com.godot.game)은 앱 이름과 다르다
        FishTank art = new FishTank(r, pkg);
        float d = r.getDisplayMetrics().density;
        int dpi = r.getDisplayMetrics().densityDpi, dot = FishTank.dot(w, h, d);
        int fine = w * 8L * h > most ? Math.max(1, dot / 2) : dot;   // 한도가 빠듯하면 수조만 거칠게 그려 늘린다
        Bitmap tank = art.tank(w * fine / dot, h * fine / dot, fine);
        RemoteViews root = new RemoteViews(c.getPackageName(), r.getIdentifier("fish_widget", "layout", pkg));
        root.setImageViewBitmap(r.getIdentifier("fish_tank", "id", pkg), sharp(tank, dpi));
        long bytes = tank.getWidth() * 4L * tank.getHeight();
        int l = FishTank.LEFT * dot, t = FishTank.TOP * dot, iw = w - l - FishTank.RIGHT * dot, ih = h - t - FishTank.BOTTOM * dot;
        root.setViewPadding(r.getIdentifier("fish_glass", "id", pkg), l, t, FishTank.RIGHT * dot, FishTank.BOTTOM * dot);
        int water = r.getIdentifier("fish_water", "id", pkg), place = r.getIdentifier("fish_place", "id", pkg);
        root.removeAllViews(water);
        // 물이 좁으면 몇 마리만, 넓히면 더 많이. 다 못 들어가면 30분마다 차례를 돌린다
        int room = Math.max(3, Math.min(SLOTS, Math.round(iw / d * ih / d / 2800))), n = Math.min(room, fish.size());
        int first = fish.size() > room ? (int) (System.currentTimeMillis() / 1800000 * room % fish.size()) : 0;
        double unit = Math.min(iw * 0.2, Math.max(ih * 0.42, Math.min(ih * 0.75, 28 * d))) * Math.min(1, Math.sqrt(9.0 / Math.max(1, n)) * 0.4 + 0.6);
        for (int i = 0; i < n; i++) {
            double[] f = fish.get((first + i) % fish.size());
            double width = unit * Math.max(0.65, Math.min(1.5, 0.45 + 0.07 * Math.sqrt(f[1])));   // 길이(cm)가 길수록 크게
            Bitmap sheet = art.swim((int) f[0], width, iw * 0.36, ih * 0.6, left(i));
            int fw = sheet.getWidth(), fh = sheet.getHeight() / FishTank.FRAMES;
            if ((bytes += fw * 4L * sheet.getHeight()) > most) break;
            sharp(sheet, dpi);
            double lane = (0.5 + i * 0.5698403) % 1;
            RemoteViews one = new RemoteViews(c.getPackageName(), r.getIdentifier(String.format("fish_slot_%02d", i), "layout", pkg));
            one.setViewPadding(place, Math.round(home(i) * iw - fw / 2f), (int) (ih * 0.04 + lane * Math.max(0, ih * 0.92 - fh)), 0, 0);
            for (int k = 0; k < FishTank.FRAMES; k++) {   // 여섯 칸이 같은 그림을 쓰고, 음수 여백으로 제 장면만 남긴다
                int view = r.getIdentifier("fish_f" + k, "id", pkg);
                one.setImageViewBitmap(view, sheet);
                one.setViewPadding(view, 0, -k * fh, 0, -(FishTank.FRAMES - 1 - k) * fh);
            }
            root.addView(water, one);
        }
        root.setOnClickPendingIntent(r.getIdentifier("fish_root", "id", pkg), PendingIntent.getActivity(c, 0,
            new Intent().setClassName(c, "com.godot.game.GodotApp").addFlags(Intent.FLAG_ACTIVITY_NEW_TASK), PendingIntent.FLAG_IMMUTABLE | PendingIntent.FLAG_UPDATE_CURRENT));
        return root;
    }

    private static Bitmap sharp(Bitmap b, int dpi) { b.setDensity(dpi); return b; }

    /** 수족관의 물고기 [종, 길이cm]. 저장이 없거나 깨졌으면 .bak, 그것도 없으면 빈 수조. */
    static List<double[]> aquarium(File dir) {
        JSONObject save = read(new File(dir, "save.json"));
        if (save == null) save = read(new File(dir, "save.json.bak"));
        List<double[]> r = new ArrayList<>();
        JSONArray a = save == null ? null : save.optJSONArray("aqua");
        for (int i = 0; a != null && i < a.length(); i++) {
            JSONObject f = a.optJSONObject(i);
            double sp = f == null ? -1 : f.optDouble("sp", -1);
            if (sp >= 0 && sp < SPECIES) r.add(new double[] {sp, Math.max(1, f.optDouble("len", 20))});
        }
        return r;
    }

    private static JSONObject read(File f) {
        try (InputStream in = new FileInputStream(f)) {
            byte[] b = new byte[(int) f.length()];
            int n = 0, r;
            while (n < b.length && (r = in.read(b, n, b.length - n)) > 0) n += r;
            return new JSONObject(new String(b, 0, n, "UTF-8"));
        } catch (Exception e) { return null; }
    }
}
