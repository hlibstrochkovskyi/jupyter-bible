// 8-bit indexed frame buffer (one TempleOS colour per byte) and
// the few primitives the plots need.

U8 hn_frame[HN_FRAME_W*HN_FRAME_H];

// 4x4 ordered dither thresholds, 0..15.
I64 hn_bayer[16]={0,8,2,10,12,4,14,6,3,11,1,9,15,7,13,5};

U0 HnPut(I64 x,I64 y,I64 c)
{
  if (x>=0 && x<HN_FRAME_W && y>=0 && y<HN_FRAME_H)
    hn_frame[y*HN_FRAME_W+x]=c;
}

U0 HnFill(I64 x,I64 y,I64 w,I64 h,I64 c)
{
  I64 i,j;
  for (j=0;j<h;j++)
    for (i=0;i<w;i++)
      HnPut(x+i,y+j,c);
}

U0 HnBox(I64 x,I64 y,I64 w,I64 h,I64 c)
{// Outline only.
  HnFill(x,y,w,1,c);
  HnFill(x,y+h-1,w,1,c);
  HnFill(x,y,1,h,c);
  HnFill(x+w-1,y,1,h,c);
}

U0 HnLine(I64 x0,I64 y0,I64 x1,I64 y1,I64 c)
{// Bresenham.
  I64 dx,dy,sx,sy,err,e2;
  dx=x1-x0;
  sx=1;
  if (dx<0) {
    dx=-dx;
    sx=-1;
  }
  dy=y1-y0;
  sy=1;
  if (dy<0) {
    dy=-dy;
    sy=-1;
  }
  err=dx-dy;
  while (TRUE) {
    HnPut(x0,y0,c);
    if (x0==x1 && y0==y1)
      return;
    e2=2*err;
    if (e2>-dy) {
      err-=dy;
      x0+=sx;
    }
    if (e2<dx) {
      err+=dx;
      y0+=sy;
    }
  }
}

I64 HnDither(I64 x,I64 y,I64 level,I64 on,I64 off)
{// level 0..16: share of pixels that get the "on" colour.
  if (hn_bayer[(y&3)*4+(x&3)]<level)
    return on;
  return off;
}
