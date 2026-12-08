from PIL import Image, ImageDraw
def draw(S):
    im=Image.new('RGBA',(S,S),(0,0,0,0)); d=ImageDraw.Draw(im)
    u=S/32.0
    R=lambda x0,y0,x1,y1: [round(x0*u),round(y0*u),round(x1*u)-1,round(y1*u)-1]
    # rounded background
    d.rounded_rectangle(R(1,1,31,31),radius=max(1,round(6*u)),fill=(24,92,170,255))
    lw=max(1,round(1.6*u)); c=(255,255,255,230)
    # trunk lines
    d.line([round(9*u),round(10*u),round(9*u),round(24*u)],fill=c,width=lw)
    for y in (16,24):
        d.line([round(9*u),round(y*u),round(15*u),round(y*u)],fill=c,width=lw)
    # nodes
    d.rounded_rectangle(R(5,5,13,11),radius=max(1,round(1.5*u)),fill=(255,196,61,255))
    d.rounded_rectangle(R(15,13,27,19),radius=max(1,round(1.5*u)),fill=(255,255,255,255))
    d.rounded_rectangle(R(15,21,27,27),radius=max(1,round(1.5*u)),fill=(255,255,255,255))
    return im
big=draw(256)
big.save('treeview.ico',sizes=[(16,16),(24,24),(32,32),(48,48),(64,64),(256,256)])
draw(64).save('treeview64.png'); draw(48).save('treeview48.png'); draw(256).save('treeview256.png')
