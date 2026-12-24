# 낚시터 고르기 카드(208x240): cards.gd가 떠 온 게임 화면에서 잘라 낸다. 쓰는 법: python3 cards.py <화면 폴더> <spots 폴더>
import sys
from PIL import Image
for i,(x,y) in enumerate(((18,96),(58,98),(34,90),(46,88),(44,72),(4,72))):   # 왼쪽 위 자리(도트)
    Image.open(f'{sys.argv[1]}/full_{i}.png').convert('RGB').resize((270,660),0).crop((x,y,x+208,y+240)).save(f'{sys.argv[2]}/card_{i}.png')
