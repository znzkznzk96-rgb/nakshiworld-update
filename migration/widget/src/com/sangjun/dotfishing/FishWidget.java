package com.sangjun.dotfishing;

import android.app.AlarmManager;
import android.app.PendingIntent;
import android.appwidget.AppWidgetManager;
import android.appwidget.AppWidgetProvider;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.content.res.Resources;
import android.graphics.Bitmap;
import android.graphics.Typeface;
import android.os.Build;
import android.os.Bundle;
import android.os.SystemClock;
import android.widget.RemoteViews;
import java.io.BufferedReader;
import java.io.File;
import java.io.FileInputStream;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.util.ArrayList;
import java.util.List;
import org.json.JSONArray;
import org.json.JSONObject;

/** 홈 화면 수족관 위젯. 게임 저장(save.json)의 수족관 물고기가 게임과 같은 버릇으로 헤엄치고, 팻말에 비늘이 나온다. 누르면 게임이 열린다. */
public final class FishWidget extends AppWidgetProvider {
    static final int SLOTS = 24, VARIANTS = 8;
    private static final String SIGN = "com.sangjun.dotfishing.SIGN";

    /** 위젯이 보여줄 저장 내용. */
    static final class Save {
        final List<double[]> fish = new ArrayList<>();   // [종, 길이cm]
        double gold, rate, seconds, time;

        /** 저장한 뒤 지금까지 쌓인 수입. 게임을 열면 이만큼 들어온다(게임 idle_income과 같은 식). */
        long pile(double now) { return (long) (rate * Math.max(0, Math.min(now - time, seconds)) / 60); }

        String[] texts() { long p = pile(System.currentTimeMillis() / 1000.0); return new String[] {money((long) gold), p > 0 ? "+" + money(p) : ""}; }
    }

    @Override public void onReceive(Context c, Intent i) {
        if (SIGN.equals(i.getAction())) refresh(c, false); else super.onReceive(c, i);
    }

    @Override public void onUpdate(Context c, AppWidgetManager m, int[] ids) {
        for (int id : ids) show(c, m, id, load(c.getFilesDir()), false);
        // 쌓인 금액: 화면이 켜져 있을 때만 15분마다. 꺼져 있던 동안 밀린 것은 화면을 켤 때 바로 온다.
        // 홈 화면이 위젯을 옮기면 안드로이드가 헤엄 동작을 지워 물고기가 멈추는데, 그것도 이때 다시 살아난다
        ((AlarmManager) c.getSystemService(Context.ALARM_SERVICE)).setInexactRepeating(AlarmManager.ELAPSED_REALTIME, SystemClock.elapsedRealtime() + 60000, AlarmManager.INTERVAL_FIFTEEN_MINUTES, alarm(c));
    }

    @Override public void onDisabled(Context c) { ((AlarmManager) c.getSystemService(Context.ALARM_SERVICE)).cancel(alarm(c)); }

    @Override public void onAppWidgetOptionsChanged(Context c, AppWidgetManager m, int id, Bundle o) { show(c, m, id, load(c.getFilesDir()), false); }

    private static PendingIntent alarm(Context c) {
        return PendingIntent.getBroadcast(c, 0, new Intent(c, FishWidget.class).setAction(SIGN), PendingIntent.FLAG_IMMUTABLE | PendingIntent.FLAG_UPDATE_CURRENT);
    }

    /** signOnly면 팻말만 갈아 끼운다. 게임하는 동안 저장할 때마다 물고기까지 다시 만들지 않으려는 것이다. */
    static void refresh(Context c, boolean signOnly) {
        AppWidgetManager m = AppWidgetManager.getInstance(c);
        int[] ids = m.getAppWidgetIds(new ComponentName(c, FishWidget.class));
        if (ids.length == 0) return;
        Save save = load(c.getFilesDir());
        for (int id : ids) show(c, m, id, save, signOnly);
    }

    private static void show(Context c, AppWidgetManager m, int id, Save save, boolean signOnly) {
        Bundle o = m.getAppWidgetOptions(id);
        float d = c.getResources().getDisplayMetrics().density;
        // 세로 화면에서의 크기 = 가장 좁은 폭 × 가장 큰 높이
        int w = Math.max(80, Math.round(o.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 320) * d)), h = Math.max(50, Math.round(o.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 130) * d));
        String[] texts = save.texts();
        if (signOnly) {
            RemoteViews v = new RemoteViews(c.getPackageName(), c.getResources().getIdentifier("fish_widget", "layout", pack(c)));
            sign(c, v, w, h, texts);
            m.partiallyUpdateAppWidget(id, v);
            return;
        }
        // 그림 용량 한도는 폰이 정한다(플립은 접은 채 켜면 작게 잡힌다). 넘으면 조금씩 가볍게 다시 만든다
        for (long most = 11000000; most > 200000; most = most * 3 / 4) {
            try { m.updateAppWidget(id, views(c, w, h, save, texts, most)); return; }
            catch (IllegalArgumentException e) { android.util.Log.w("FishWidget", e.getMessage()); }
        }
    }

    /** 자원 묶음 이름(com.godot.game)은 앱 이름과 다르다. */
    private static String pack(Context c) { return c.getResources().getResourcePackageName(c.getApplicationInfo().icon); }

    private static void sign(Context c, RemoteViews root, int w, int h, String[] texts) {
        Resources r = c.getResources();
        String pkg = pack(c);
        float d = r.getDisplayMetrics().density;
        FishTank art = new FishTank(r, pkg);
        Typeface font = Build.VERSION.SDK_INT >= 26 ? r.getFont(r.getIdentifier("fish_num", "font", pkg)) : Typeface.DEFAULT_BOLD;
        Bitmap b = null;
        for (int k = Math.max(1, Math.round(d * 0.75f)); k > 0 && (b == null || b.getWidth() > w * 0.9); k--) b = art.sign(texts[0], texts[1], font, k);
        int view = r.getIdentifier("fish_sign", "id", pkg);
        root.setImageViewBitmap(view, sharp(b, r.getDisplayMetrics().densityDpi));
        root.setViewPadding(view, 0, 0, 0, FishTank.dot(w, h, d) * 2);
    }

    static RemoteViews views(Context c, int w, int h, Save save, String[] texts, long most) {
        Resources r = c.getResources();
        String pkg = pack(c);
        FishTank art = new FishTank(r, pkg);
        float d = r.getDisplayMetrics().density;
        int dpi = r.getDisplayMetrics().densityDpi, dot = FishTank.dot(w, h, d);
        int fine = w * 8L * h > most ? Math.max(1, dot / 2) : dot;   // 한도가 빠듯하면 수조만 거칠게 그려 늘린다
        Bitmap tank = art.tank(w * fine / dot, h * fine / dot, fine);
        RemoteViews root = new RemoteViews(c.getPackageName(), r.getIdentifier("fish_widget", "layout", pkg));
        root.setImageViewBitmap(r.getIdentifier("fish_tank", "id", pkg), sharp(tank, dpi));
        sign(c, root, w, h, texts);
        long bytes = tank.getWidth() * 4L * tank.getHeight();
        int l = FishTank.LEFT * dot, t = FishTank.TOP * dot, iw = w - l - FishTank.RIGHT * dot, ih = h - t - FishTank.BOTTOM * dot;
        root.setViewPadding(r.getIdentifier("fish_glass", "id", pkg), l, t, FishTank.RIGHT * dot, FishTank.BOTTOM * dot);
        int water = r.getIdentifier("fish_water", "id", pkg), place = r.getIdentifier("fish_place", "id", pkg);
        root.removeAllViews(water);
        String[] swim = swim(r, pkg);   // 0 종별 성격, 1 성격별 깊이, 2부터 성격×길마다 "출발 위치, 왼쪽 보기, 출발 높이, 가장 위, 가장 아래"
        List<double[]> fish = save.fish;
        // 물이 좁으면 몇 마리만, 넓히면 더 많이. 다 못 들어가면 30분마다 차례를 돌린다
        int room = Math.max(3, Math.min(SLOTS, Math.round(iw / d * ih / d / 2800))), n = Math.min(room, fish.size());
        int first = fish.size() > room ? (int) (System.currentTimeMillis() / 1800000 * room % fish.size()) : 0;
        double unit = Math.min(iw * 0.2, Math.max(ih * 0.42, Math.min(ih * 0.75, 28 * d))) * Math.min(1, Math.sqrt(9.0 / Math.max(1, n)) * 0.4 + 0.6);
        int[] same = new int[10];   // 같은 성격이 몇 마리째인지
        for (int i = 0; i < n; i++) {
            double[] f = fish.get((first + i) % fish.size());
            int style = swim[0].charAt((int) f[0]) - '0', variant = same[style]++ % VARIANTS;
            String[] start = swim[2 + style * VARIANTS + variant].split(" "), lanes = swim[1].split(" ");
            double width = unit * Math.max(0.65, Math.min(1.5, 0.45 + 0.07 * Math.sqrt(f[1])));   // 길이(cm)가 길수록 크게
            boolean left = start[1].equals("1");
            Bitmap body = art.fish((int) f[0], width, iw * 0.36, ih * 0.6, left);
            int fw = body.getWidth(), fh = body.getHeight(), swing = Math.max(1, Math.round(fw * 0.026f)), pad = Math.max(swing, (swing * 40 - fh) / 2);
            if ((bytes += fw * 4L * fh) > most) break;
            sharp(body, dpi);
            // 위아래로 노는 폭도 게임과 같은 비율(가로로 가는 만큼)로 하되, 물 높이의 7할까지만
            double low = Double.parseDouble(lanes[style * 2]), high = Double.parseDouble(lanes[style * 2 + 1]), free = Math.max(1, ih * 0.96 - fh);
            double from = Double.parseDouble(start[3]), to = Double.parseDouble(start[4]), deep = Math.min(iw * 1.715, free * 0.7 / (to - from));
            double lane = Math.max(-from * deep, Math.min(free - to * deep, (low + (high - low) * ((0.5 + i * 0.5698403) % 1)) * free));
            RemoteViews one = new RemoteViews(c.getPackageName(), r.getIdentifier("fish_slot_" + style + "_" + variant, "layout", pkg));
            one.setViewPadding(r.getIdentifier("fish_deep", "id", pkg), 0, 0, 0, ih - (int) Math.round(deep));
            one.setViewPadding(place, (int) Math.round(Double.parseDouble(start[0]) * iw - fw / 2.0), (int) Math.round(ih * 0.02 + lane + Double.parseDouble(start[2]) * deep) - pad, 0, 0);
            for (int k = 0; k <= FishTank.MOVE; k++) {   // 조각마다 같은 그림을 쓰고, 음수 여백으로 제 몫만 남긴다. 0이 꼬리
                int view = r.getIdentifier("fish_c" + k, "id", pkg), a = fw * k / FishTank.CUTS, b = k == FishTank.MOVE ? fw : fw * (k + 1) / FishTank.CUTS;
                one.setImageViewBitmap(view, body);
                one.setViewPadding(view, left ? b - fw : -a, pad, left ? -a : b - fw, pad);
            }
            root.addView(water, one);
        }
        root.setOnClickPendingIntent(r.getIdentifier("fish_root", "id", pkg), PendingIntent.getActivity(c, 0,
            new Intent().setClassName(c, "com.godot.game.GodotApp").addFlags(Intent.FLAG_ACTIVITY_NEW_TASK), PendingIntent.FLAG_IMMUTABLE | PendingIntent.FLAG_UPDATE_CURRENT));
        return root;
    }

    private static Bitmap sharp(Bitmap b, int dpi) { b.setDensity(dpi); return b; }

    private static String[] swim(Resources r, String pkg) {
        List<String> lines = new ArrayList<>();
        try (BufferedReader in = new BufferedReader(new InputStreamReader(r.openRawResource(r.getIdentifier("swim", "raw", pkg))))) {
            for (String s; (s = in.readLine()) != null; ) lines.add(s);
        } catch (java.io.IOException e) { throw new IllegalStateException(e); }
        return lines.toArray(new String[0]);
    }

    /** 5.31억, 120만, 3.4만, 950. 부풀려 보이지 않게 아래는 버린다. */
    static String money(long v) {
        if (v >= 100000000) return trim(v / 1000000 / 100.0) + "억";
        if (v >= 1000000) return v / 10000 + "만";
        if (v >= 10000) return trim(v / 1000 / 10.0) + "만";
        return String.valueOf(v);
    }
    private static String trim(double v) { return v == (long) v ? String.valueOf((long) v) : String.valueOf(v); }

    /** 저장이 없거나 깨졌으면 .bak, 그것도 없으면 빈 수조. */
    static Save load(File dir) {
        JSONObject j = read(new File(dir, "save.json"));
        if (j == null) j = read(new File(dir, "save.json.bak"));
        Save s = new Save();
        if (j == null) return s;
        s.gold = j.optDouble("gold", 0);
        s.time = j.optDouble("time", 0);
        JSONObject idle = j.optJSONObject("aqua_idle");
        if (idle != null) { s.rate = idle.optDouble("rate", 0); s.seconds = idle.optDouble("seconds", 0); }
        JSONArray a = j.optJSONArray("aqua");
        for (int i = 0; a != null && i < a.length(); i++) {
            JSONObject f = a.optJSONObject(i);
            double sp = f == null ? -1 : f.optDouble("sp", -1);
            if (sp >= 0 && sp < 120) s.fish.add(new double[] {sp, Math.max(1, f.optDouble("len", 20))});
        }
        return s;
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
