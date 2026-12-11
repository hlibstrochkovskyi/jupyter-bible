// Renders the whole notebook picture into hn_frame:
// decision map with data points, and the loss/accuracy chart.

I64 hn_cell_side[HN_MAP_CELLS*HN_MAP_CELLS];

F64 HnCellCoord(I64 i)
{
  return -HN_MAP_RANGE+(i+0.5)*(2.0*HN_MAP_RANGE)/HN_MAP_CELLS;
}

I64 HnToMapX(F64 x)
{
  return HN_MAP_X+ToI64((x+HN_MAP_RANGE)*HN_MAP_SIZE/(2.0*HN_MAP_RANGE));
}

I64 HnToMapY(F64 y)
{
  return HN_MAP_Y+ToI64((HN_MAP_RANGE-y)*HN_MAP_SIZE/(2.0*HN_MAP_RANGE));
}

U0 HnDrawCells()
{// Pastel blue/red tint, stronger where the net is more confident.
  I64 cx,cy,px,py,level,side,on;
  F64 p;
  for (cy=0;cy<HN_MAP_CELLS;cy++)
    for (cx=0;cx<HN_MAP_CELLS;cx++) {
      p=HnMlpPredict(HnCellCoord(cx),-HnCellCoord(cy));
      side=0;
      on=HN_LTBLUE;
      if (p>=0.5) {
        side=1;
        on=HN_LTRED;
      }
      hn_cell_side[cy*HN_MAP_CELLS+cx]=side;
      level=ToI64(Abs(p-0.5)*2.0*(HN_MAP_TINT+1));
      if (level>HN_MAP_TINT)
        level=HN_MAP_TINT;
      for (py=0;py<2;py++)
        for (px=0;px<2;px++)
          HnPut(HN_MAP_X+2*cx+px,HN_MAP_Y+2*cy+py,
                HnDither(2*cx+px,2*cy+py,level,on,HN_WHITE));
    }
}

U0 HnDrawBoundary()
{// Dark pixels where the predicted class flips between neighbours.
  I64 cx,cy,s;
  for (cy=0;cy<HN_MAP_CELLS;cy++)
    for (cx=0;cx<HN_MAP_CELLS;cx++) {
      s=hn_cell_side[cy*HN_MAP_CELLS+cx];
      if (cx+1<HN_MAP_CELLS && hn_cell_side[cy*HN_MAP_CELLS+cx+1]!=s)
        HnFill(HN_MAP_X+2*cx+1,HN_MAP_Y+2*cy,2,2,HN_DKGRAY);
      if (cy+1<HN_MAP_CELLS && hn_cell_side[(cy+1)*HN_MAP_CELLS+cx]!=s)
        HnFill(HN_MAP_X+2*cx,HN_MAP_Y+2*cy+1,2,2,HN_DKGRAY);
    }
}

U0 HnDrawPoints()
{
  I64 i,x,y,c;
  for (i=0;i<hn_points;i++) {
    x=HnToMapX(hn_px[i]);
    y=HnToMapY(hn_py[i]);
    c=HN_BLUE;
    if (hn_label[i]==1)
      c=HN_RED;
    if (x>HN_MAP_X && x<HN_MAP_X+HN_MAP_SIZE-1 &&
        y>HN_MAP_Y && y<HN_MAP_Y+HN_MAP_SIZE-1)
      HnFill(x-1,y-1,3,3,c);
  }
}

I64 HnLossY(F64 loss)
{// Log scale: 1.0 at the top, HN_CHART_LOSS_MIN at the bottom.
  F64 t;
  if (loss<HN_CHART_LOSS_MIN)
    loss=HN_CHART_LOSS_MIN;
  t=Ln(loss)/Ln(HN_CHART_LOSS_MIN);
  if (t<0.0)
    t=0.0;
  return HN_CHART_Y+ToI64(t*(HN_CHART_H-1));
}

I64 HnAccY(F64 acc)
{// Linear: 100% at the top, 50% (a coin flip) at the bottom.
  F64 t;
  t=(acc-0.5)*2.0;
  if (t<0.0)
    t=0.0;
  return HN_CHART_Y+HN_CHART_H-1-ToI64(t*(HN_CHART_H-1));
}

U0 HnDrawChart()
{
  I64 i,x,y;
  F64 g;
  // Dotted grid at every decade of loss.
  g=0.1;
  while (g>=HN_CHART_LOSS_MIN*0.99) {
    y=HnLossY(g);
    for (x=HN_CHART_X;x<HN_CHART_X+HN_CHART_W;x+=3)
      HnPut(x,y,HN_LTGRAY);
    g/=10.0;
  }
  for (i=1;i<hn_hist_len;i++) {
    x=HN_CHART_X+i;
    HnLine(x-1,HnAccY(hn_hist_acc[i-1]),x,HnAccY(hn_hist_acc[i]),HN_GREEN);
    HnLine(x-1,HnLossY(hn_hist_loss[i-1]),x,HnLossY(hn_hist_loss[i]),HN_RED);
  }
  HnBox(HN_CHART_X-1,HN_CHART_Y-1,HN_CHART_W+2,HN_CHART_H+2,HN_DKGRAY);
}

U0 HnFrameDraw()
{
  HnFill(0,0,HN_FRAME_W,HN_FRAME_H,HN_WHITE);
  HnDrawCells();
  HnDrawBoundary();
  HnDrawPoints();
  HnBox(HN_MAP_X-1,HN_MAP_Y-1,HN_MAP_SIZE+2,HN_MAP_SIZE+2,HN_DKGRAY);
  HnDrawChart();
}
