# 낚시터 고르기 카드(208x240 도트): cards.gd가 떠 온 화면에서 좋은 자리를 골라 또렷하게 줄인다. 쓰는 법: python3 cards.py <화면 폴더> <spots 폴더>
import sys,cv2
import gb
from common import *
gb.SHARP=.60
for i,(x,y) in enumerate(((38,100),(58,96),(62,92),(24,92),(56,74),(12,78))):   # 왼쪽 위 자리(게임 도트)
    im=np.asarray(Image.open(f'{sys.argv[1]}/full_{i}.png').convert('RGB'),np.float32)/255;c=cv2.resize(im,(270,660),interpolation=cv2.INTER_AREA)[y:y+240,x:x+208];png(quant(crisp(c),120),f'{sys.argv[2]}/card_{i}.png')
