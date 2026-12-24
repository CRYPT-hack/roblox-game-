"""Deterministic scalar fields for Tidewatch. Requires NumPy and Pillow."""
from pathlib import Path
import numpy as np
from PIL import Image

out = Path(__file__).parent
n = 512
y, x = np.indices((n, n)) / n
rng = np.random.default_rng(6104)
noise = rng.standard_normal(x.shape)

def save(name, *channels):
    Image.fromarray(np.uint8(np.clip(np.stack(channels, -1), 0, 1)*255+.5)).save(out/(name+'.png'))

def field(mean, variation):
    a = mean + noise*variation
    return a,a,a

save("PaintRoughness", *field(.55, .021))
save("PaintMetalness", *field(.20, .005))
save("WetRoughness", *field(.29, .013))
# Alpha masks for a streaked hull and a carbon-stained deck.
u = x+.012*np.sin(24*y)+.006*noise
streaks = sum(np.exp(-((u-c)/w)**2 - ((y-.2)/length)**2) for c,w,length in
              [(.22,.038,.28),(.36,.062,.40),(.49,.092,.49),(.62,.04,.24),(.76,.031,.31)])
alpha = streaks*np.minimum(1,y*13)*(1-y)*(.78+.2*noise)
save("Rust", .52+.08*noise,.237+.048*noise,.10+.03*noise,alpha)
r=np.hypot(x-.5,y-.5)
a=np.arctan2(y-.5,x-.5)
save("Scorch",*field(.08,.024),np.maximum(0,1-2.3*r)**1.35*(1.6+.18*np.sin(8*a)+.35*noise))
