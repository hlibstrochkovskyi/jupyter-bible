// Toy 2D datasets. Every point lies roughly inside [-1,1] x [-1,1].

F64 hn_px[HN_MAX_POINTS];
F64 hn_py[HN_MAX_POINTS];
I64 hn_label[HN_MAX_POINTS];
I64 hn_points=0;

U0 HnDataAdd(F64 x,F64 y,I64 label)
{
  if (hn_points<HN_MAX_POINTS) {
    hn_px[hn_points]=x;
    hn_py[hn_points]=y;
    hn_label[hn_points]=label;
    hn_points++;
  }
}

U0 HnDataBlobs()
{// Two gaussian clouds: a straight line is enough.
  I64 i;
  for (i=0;i<60;i++) {
    HnDataAdd(-0.45+0.22*HnRngGauss(),-0.35+0.22*HnRngGauss(),0);
    HnDataAdd(0.45+0.22*HnRngGauss(),0.35+0.22*HnRngGauss(),1);
  }
}

U0 HnDataCircles()
{// A disc inside a ring: needs a hidden layer.
  I64 i;
  F64 a,r;
  for (i=0;i<80;i++) {
    a=HnRngRange(0.0,2.0*HN_PI);
    r=0.35*Sqrt(HnRngUniform());
    HnDataAdd(r*Cos(a),r*Sin(a),0);
    a=HnRngRange(0.0,2.0*HN_PI);
    r=HnRngRange(0.65,0.95);
    HnDataAdd(r*Cos(a),r*Sin(a),1);
  }
}

U0 HnDataSpirals()
{// Two interleaved arms: the hard one.
  I64 i;
  F64 t,a,r;
  for (i=0;i<80;i++) {
    t=0.08+0.92*i/79.0;
    r=0.95*t;
    a=1.5*2.0*HN_PI*t;
    HnDataAdd(r*Cos(a)+0.02*HnRngGauss(),r*Sin(a)+0.02*HnRngGauss(),0);
    HnDataAdd(-r*Cos(a)+0.02*HnRngGauss(),-r*Sin(a)+0.02*HnRngGauss(),1);
  }
}

U0 HnDataMake(I64 task,U64 seed)
{
  hn_points=0;
  HnRngSeed(seed);
  if (task==HN_TASK_BLOBS)
    HnDataBlobs();
  if (task==HN_TASK_CIRCLES)
    HnDataCircles();
  if (task==HN_TASK_SPIRALS)
    HnDataSpirals();
}
