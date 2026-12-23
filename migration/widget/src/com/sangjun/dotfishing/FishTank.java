package com.sangjun.dotfishing;

import android.content.res.Resources;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.graphics.Canvas;
import android.graphics.Color;
import android.graphics.Paint;
import android.graphics.Rect;
import android.graphics.Typeface;

/** 위젯에 들어갈 그림을 만든다: 크기에 맞춰 이어 붙인 게임 수조와, 꼬리 흔드는 물고기 여섯 장면(세로로 이은 한 장). */
final class FishTank {
    static final int FRAMES = 6, SLICES = 12;
    static final int LEFT = 15, TOP = 12, RIGHT = 15, BOTTOM = 10;   // 수조 그림에서 유리 안쪽까지의 두께(도트)

    private final Resources res;
    private final String pkg;

    FishTank(Resources res, String pkg) { this.res = res; this.pkg = pkg; }

    Bitmap art(String name) {
        return BitmapFactory.decodeStream(res.openRawResource(res.getIdentifier(name, "raw", pkg)));
    }

    /** 도트 하나가 화면 몇 픽셀인지. 모서리·바위가 뭉개지거나 잘리지 않게 정수배, 폭 196도트 이상만 쓴다. */
    static int dot(int w, int h, float density) {
        return Math.max(1, Math.min(w / 196, Math.max(Math.round(h / 130f), Math.round(density * 0.7f))));
    }

    /** 모서리·바위는 그대로 두고 가운데 물과 나무만 줄이거나 늘린다. */
    Bitmap tank(int w, int h, int dot) {
        Bitmap a = art("tank");
        int aw = a.getWidth(), ah = a.getHeight(), vw = Math.max(80, w / dot), vh = Math.max(50, h / dot);
        int[] in = new int[aw * ah], out = new int[vw * vh];
        a.getPixels(in, 0, aw, 0, 0, aw, ah);
        int[] cols = columns(aw, vw), rows = rows(ah, vh);
        for (int y = 0; y < vh; y++) for (int x = 0; x < vw; x++) out[y * vw + x] = in[rows[y] * aw + cols[x]];
        return Bitmap.createScaledBitmap(Bitmap.createBitmap(out, vw, vh, Bitmap.Config.ARGB_8888), w, h, false);
    }

    /** 가로: 바위 사이 빈 모래(104~148칸)에서만 잘라내고, 늘릴 땐 그 자리를 오가며 비춰 이음매 없이 잇는다. */
    private static int[] columns(int n, int m) {
        int[] r = new int[m];
        int extra = m - n, edge = 148, turns = Math.max(1, (extra + 99) / 100), deep = Math.max(1, (extra + 2 * turns - 1) / (2 * turns));
        for (int i = 0; i < m; i++) {
            if (extra < 0) r[i] = i < edge + extra ? i : i - extra;
            else if (i < edge) r[i] = i;
            else if (i < edge + extra) { int k = (i - edge) % (2 * deep); r[i] = edge - 1 - (k < deep ? k : 2 * deep - 1 - k); }
            else r[i] = i - extra;
        }
        return r;
    }

    /** 세로: 위 틀 16줄과 바닥 54줄은 그대로, 그 사이 물만 고르게 줄이거나 늘린다. */
    private static int[] rows(int n, int m) {
        int[] r = new int[m];
        int top = Math.min(16, m / 3), low = Math.min(54, m - top);
        for (int i = 0; i < m; i++) r[i] = i < top ? i : i >= m - low ? i - m + n : top + (i - top) * (n - top - low) / (m - top - low);
        return r;
    }

    /** 게임 수족관 간판에 비늘 그림과 금액을 적는다. more는 쉬는 동안 쌓인 금액(없으면 빈 글자). */
    Bitmap sign(String have, String more, Typeface font, int k) {
        Bitmap board = art("sign"), coin = art("scale");
        Paint ink = new Paint();   // 도트 글꼴이라 가장자리를 흐리지 않는다
        ink.setTypeface(font);
        ink.setTextSize(16);
        int side = 8, x = side + coin.getWidth() + 4, gap = more.isEmpty() ? 0 : 8;
        int wide = x + (int) Math.ceil(ink.measureText(have) + gap + ink.measureText(more)) + side, h = board.getHeight();
        Bitmap b = Bitmap.createBitmap(wide, h, Bitmap.Config.ARGB_8888);
        Canvas c = new Canvas(b);
        c.drawBitmap(board, new Rect(30, 0, 31, h), new Rect(side, 0, wide - side, h), null);   // 양 끝은 그대로, 가운데 한 줄만 늘린다
        c.drawBitmap(board, new Rect(0, 0, side, h), new Rect(0, 0, side, h), null);
        c.drawBitmap(board, new Rect(board.getWidth() - side, 0, board.getWidth(), h), new Rect(wide - side, 0, wide, h), null);
        c.drawBitmap(coin, null, new Rect(side, (h - coin.getHeight()) / 2, side + coin.getWidth(), (h + coin.getHeight()) / 2), null);
        ink.setColor(Color.rgb(0xf6, 0xd5, 0x8f));
        c.drawText(have, x, h / 2f + 6, ink);
        ink.setColor(Color.rgb(0xb4, 0xe8, 0x6c));
        c.drawText(more, x + ink.measureText(have) + gap, h / 2f + 6, ink);
        return Bitmap.createScaledBitmap(b, wide * k, h * k, false);
    }

    /** 게임 수족관과 같은 꼬리 흔들림: 머리(오른쪽)는 가만히, 꼬리로 갈수록 크게. */
    Bitmap swim(int sp, double width, double maxW, double maxH, boolean left) {
        Bitmap raw = art(String.format("f%03d", sp));
        double most = Math.min(maxW / raw.getWidth(), maxH / raw.getHeight()), want = Math.min(width / raw.getWidth(), most);
        double scale = want >= 0.75 && most >= 1 ? Math.min(Math.round(want), Math.floor(most)) : want;   // 키울 땐 정수배, 큰 그림은 부드럽게 줄인다
        int w = Math.max(1, (int) Math.round(raw.getWidth() * scale)), h = Math.max(1, (int) Math.round(raw.getHeight() * scale)), swing = Math.max(1, Math.round(w * 0.026f));
        Bitmap fish = Bitmap.createScaledBitmap(raw, w, h, scale < 1);
        int tall = h + swing * 2;
        Bitmap sheet = Bitmap.createBitmap(w, tall * FRAMES, Bitmap.Config.ARGB_8888);   // 조각내면 위젯 전달 한도를 넘는다
        Canvas c = new Canvas(sheet);
        if (left) c.scale(-1, 1, w / 2f, 0);
        Rect from = new Rect(), to = new Rect();
        for (int f = 0; f < FRAMES; f++) {
            for (int s = 0; s < SLICES; s++) {
                int x0 = w * s / SLICES, x1 = w * (s + 1) / SLICES;
                double tail = Math.pow(1 - s / (double) (SLICES - 1), 2);
                int dy = f * tall + swing + (int) Math.round(Math.sin(f * 2 * Math.PI / FRAMES + s * 0.25) * tail * swing);
                from.set(x0, 0, x1, h);
                to.set(x0, dy, x1, dy + h);
                c.drawBitmap(fish, from, to, null);
            }
        }
        return sheet;
    }
}
