package com.sangjun.dotfishing;

import android.content.res.Resources;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.graphics.Canvas;
import android.graphics.Paint;
import android.graphics.Rect;
import java.util.ArrayList;
import java.util.Collections;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Random;
import org.json.JSONArray;
import org.json.JSONObject;

/** 게임 저장(save.json)의 수족관 물고기를 지금 낚시터 배경 물속에 그린다. 그림은 게임에서 뽑은 res/raw 것만 쓴다. */
final class FishScene {
    static final int SPECIES = 120, REGIONS = 6, SLICES = 12, MAX_FISH = 32;
    static final float WATER = 0.51f;   // 모든 낚시터 배경의 수면 높이 비율(게임 WATER_TARGET)

    private static final class Fish { int sp; double len, start, speed, lane; Bitmap art; }

    private final Resources res;
    private final String pkg;
    private final Paint smooth = new Paint(Paint.FILTER_BITMAP_FLAG);
    private final Paint plain = new Paint();
    private final Rect src = new Rect(), dst = new Rect();
    private final List<Fish> fish = new ArrayList<>();
    private Bitmap background;
    private int region = -1, width, height;

    FishScene(Resources res, String pkg) { this.res = res; this.pkg = pkg; }

    /** save가 null이면(게임을 아직 안 켬) 첫 낚시터 풍경만 보인다. */
    void load(JSONObject save, int w, int h) {
        width = w; height = h;
        int area = save == null ? 0 : Math.max(0, Math.min(REGIONS - 1, (int) save.optDouble("active_region", 0)));
        if (area != region) { background = art("bg" + area); region = area; }
        fish.clear();
        JSONArray aqua = save == null ? null : save.optJSONArray("aqua");
        for (int i = 0; aqua != null && i < aqua.length() && fish.size() < MAX_FISH; i++) {
            JSONObject o = aqua.optJSONObject(i);
            int sp = o == null ? -1 : (int) o.optDouble("sp", -1);
            if (sp < 0 || sp >= SPECIES) continue;
            Fish f = new Fish();
            f.sp = sp; f.len = Math.max(1, o.optDouble("len", 20));
            Random own = new Random(fish.size() * 7919L + 17);   // 자리마다 늘 같은 출발점·속도라 다시 켜도 튀지 않는다
            f.start = own.nextDouble() * 2; f.speed = 0.024 + own.nextDouble() * 0.018;
            f.lane = mod(0.5 + fish.size() * 0.618034, 1);
            fish.add(f);
        }
        float crowd = Math.min(1f, (float) Math.sqrt(14.0 / Math.max(1, fish.size())));
        Map<String, Bitmap> cache = new HashMap<>();
        for (Fish f : fish) {
            Bitmap raw = art(String.format("f%03d", f.sp));
            double units = Math.max(36, Math.min(84, 28 + 3.2 * Math.sqrt(f.len))) * crowd;   // 화면 폭 270칸 기준
            int scale = Math.max(1, (int) Math.round(units * w / 270.0 / raw.getWidth()));      // 도트가 안 깨지게 정수배만
            String key = f.sp + "x" + scale;
            if (!cache.containsKey(key)) cache.put(key, Bitmap.createScaledBitmap(raw, raw.getWidth() * scale, raw.getHeight() * scale, false));
            f.art = cache.get(key);
        }
        Collections.sort(fish, (a, b) -> a.art.getWidth() - b.art.getWidth());   // 작은 물고기가 뒤로
    }

    void draw(Canvas c, double t) {
        float k = Math.max(width / (float) background.getWidth(), height / (float) background.getHeight());
        int bw = Math.round(background.getWidth() * k), bh = Math.round(background.getHeight() * k);
        int left = (width - bw) / 2, top = (height - bh) / 2;
        dst.set(left, top, left + bw, top + bh);
        c.drawBitmap(background, null, dst, smooth);
        float waterTop = Math.max(0, top + bh * WATER) + height * 0.03f, waterBottom = height * 0.97f;
        for (Fish f : fish) {
            int w = f.art.getWidth(), h = f.art.getHeight();
            // 게임 수족관과 같은 왕복. 다만 화면 밖까지 나갔다가 돌아온다
            double phase = mod(t * f.speed + f.start, 2);
            double travel = phase <= 1 ? phase : 2 - phase;
            float x = (float) (-w + travel * (width + w));
            float y = waterTop + (float) f.lane * (waterBottom - waterTop) - h / 2f + (float) Math.sin(t * 0.4 + f.start * 9) * height * 0.006f;
            y = Math.max(waterTop, Math.min(waterBottom - h, y));
            c.save();
            c.translate(Math.round(x), Math.round(y));
            if (phase > 1) c.scale(-1, 1, w / 2f, 0);
            // 게임 수족관의 꼬리 흔들림: 머리(오른쪽)는 가만히, 꼬리로 갈수록 크게
            for (int s = 0; s < SLICES; s++) {
                int x0 = w * s / SLICES, x1 = w * (s + 1) / SLICES;
                double tail = Math.pow(1 - s / (double) (SLICES - 1), 2);
                int dy = (int) Math.round(Math.sin(t * 5 + s * 0.25 + f.sp) * tail * w * 0.026);
                src.set(x0, 0, x1, h);
                dst.set(x0, dy, x1, dy + h);
                c.drawBitmap(f.art, src, dst, plain);
            }
            c.restore();
        }
    }

    private static double mod(double a, double n) { return a - Math.floor(a / n) * n; }

    private Bitmap art(String name) {
        return BitmapFactory.decodeStream(res.openRawResource(res.getIdentifier(name, "raw", pkg)));
    }
}
