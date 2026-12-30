import sys
from PIL import Image
import os
d=os.path.dirname(os.path.abspath(__file__))+'/../.trabajo/prueba/'+sys.argv[1]+'/'; n=sys.argv[2:]
o=Image.new('RGB',(1920,540*((len(n)+1)//2)))
for i,x in enumerate(n): o.paste(Image.open(d+x+'.png').convert('RGB').resize((960,540),Image.LANCZOS),((i%2)*960,(i//2)*540))
o.save(d+'junto.png')
