package com.sangjun.dotfishing;

import android.content.ContentProvider;
import android.content.ContentValues;
import android.content.Context;
import android.database.Cursor;
import android.net.Uri;
import android.os.FileObserver;
import java.util.Arrays;

/** 게임이 켜질 때 함께 떠서, 저장 파일이 새로 써지고 수족관이나 비늘이 달라졌을 때만 위젯을 바꾼다. 자료는 제공하지 않는다. */
public final class FishWidgetSync extends ContentProvider {
    private static FileObserver watch;   // 놓치면 감시가 멈추므로 붙들고 있는다
    private static String lastFish = "", lastSign = "";

    @Override public boolean onCreate() {
        try {
            final Context c = getContext();
            watch = new FileObserver(c.getFilesDir().getPath(), FileObserver.MOVED_TO) {
                @Override public void onEvent(int event, String path) {
                    if (!"save.json".equals(path)) return;
                    try {
                        FishWidget.Save save = FishWidget.load(c.getFilesDir());
                        StringBuilder now = new StringBuilder();
                        for (double[] f : save.fish) now.append(Arrays.toString(f));
                        String fish = now.toString(), sign = Arrays.toString(save.texts());
                        if (fish.equals(lastFish) && sign.equals(lastSign)) return;
                        FishWidget.refresh(c, fish.equals(lastFish));
                        lastFish = fish; lastSign = sign;
                    } catch (Exception e) { android.util.Log.w("FishWidget", e); }
                }
            };
            watch.startWatching();
        } catch (Exception e) { android.util.Log.w("FishWidget", e); }   // 위젯 때문에 게임이 안 켜지는 일은 없어야 한다
        return true;
    }

    @Override public Cursor query(Uri u, String[] p, String s, String[] a, String o) { return null; }
    @Override public String getType(Uri u) { return null; }
    @Override public Uri insert(Uri u, ContentValues v) { return null; }
    @Override public int delete(Uri u, String s, String[] a) { return 0; }
    @Override public int update(Uri u, ContentValues v, String s, String[] a) { return 0; }
}
