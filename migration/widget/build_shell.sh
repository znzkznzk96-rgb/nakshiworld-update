#!/bin/bash
# 홈 화면 수족관 위젯이 든 새 APK 껍데기를 만든다. 결과를 make_apk.py --shell 에 넣는다.
# 사용: APKTOOL=apktool_2.9.3.jar PLATFORM=android.jar BT=build-tools경로 bash migration/widget/build_shell.sh 출력.apk
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd); OUT=$(realpath -m "$1"); T=$(mktemp -d)
mkdir "$T/cls" "$T/dex"
javac -parameters -encoding UTF-8 -source 8 -target 8 -nowarn -bootclasspath "$PLATFORM:$BT/core-lambda-stubs.jar" -d "$T/cls" "$HERE"/src/com/sangjun/dotfishing/*.java
"$BT/d8" --release --min-api 21 --lib "$PLATFORM" --output "$T/dex" $(find "$T/cls" -name '*.class')
java -jar "$APKTOOL" d -q -s -f -o "$T/shell" "$HERE/../shell/nakshiworld_v0.11.apk"
cp "$T/dex/classes.dex" "$T/shell/classes5.dex"
cp -r "$HERE"/res/. "$T/shell/res/"
# 원본에 파일 없이 이름만 있는 themed_icon: 번호는 지키고 값만 비운다
sed -i 's#\(name="themed_icon">\)[^<]*<#\1@null<#' "$T/shell/res/values-anydpi-v26/mipmaps.xml"
python3 - "$T/shell/AndroidManifest.xml" <<'P'
import re,sys
p=sys.argv[1];s=open(p,encoding='utf-8').read()
# 원본 권한 두 줄의 이름공간이 특이해서 그대로 다시 묶으면 인터넷 권한이 빠진다
s,n=re.subn(r'<uses-permission xmlns:n\d="android" n\d:name=','<uses-permission android:name=',s);assert n==2
add='''        <receiver android:name="com.sangjun.dotfishing.FishWidget" android:label="낚시월드 수족관" android:exported="true">
            <intent-filter><action android:name="android.appwidget.action.APPWIDGET_UPDATE"/></intent-filter>
            <meta-data android:name="android.appwidget.provider" android:resource="@xml/fish_widget_info"/>
        </receiver>
        <provider android:name="com.sangjun.dotfishing.FishWidgetSync" android:authorities="com.sangjun.dotfishing.fishwidget" android:exported="false"/>
'''
assert s.count('    </application>')==1
open(p,'w',encoding='utf-8').write(s.replace('    </application>',add+'    </application>'))
P
java -jar "$APKTOOL" b -q -o "$OUT" "$T/shell"
