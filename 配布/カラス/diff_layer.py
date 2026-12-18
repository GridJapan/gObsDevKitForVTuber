# 元の絵と、目やくちばしだけを描き変えた絵を比べ、違う画素だけを透明な PNG（差分の部品）にする。
# 使い方: python3 diff_layer.py 元の絵.png 描き変えた絵.png 出力.png
import sys
import numpy as np
from PIL import Image
from scipy import ndimage

base_path, edit_path, out_path = sys.argv[1:4]
base = np.array(Image.open(base_path).convert("RGB")).astype(np.float32)
edit = np.array(Image.open(edit_path).convert("RGB")).astype(np.float32)

# 1. 違う画素（RGB の差の合計が 30 より大きい所）を拾う
diff = np.abs(edit - base).sum(axis=-1) > 30
# 2. 縁が切れないように 5 画素広げ、ぼかして境目をなじませる
mask = ndimage.binary_dilation(diff, iterations=5).astype(np.float32)
mask = ndimage.gaussian_filter(mask, 2)
# 3. 緑の背景（#00FF00）を透明にする
r, g, b = edit[..., 0], edit[..., 1], edit[..., 2]
green = np.clip((g - np.maximum(r, b) - 25) / 70, 0, 1)
alpha = mask * (1 - green)

Image.fromarray(np.dstack([edit, alpha * 255]).astype(np.uint8), "RGBA").save(out_path)
ys, xs = np.nonzero(alpha > 0.5)
print(f"{out_path}: 違う画素 {int(diff.sum())} 個、範囲 x={xs.min()}〜{xs.max()} y={ys.min()}〜{ys.max()}")
