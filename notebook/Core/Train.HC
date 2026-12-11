// Full-batch training loop plus a fixed-size loss history.
// History keeps one sample per chart column; when it fills up,
// it is squeezed 2:1 and the sampling stride doubles.

I64 hn_task=0;
F64 hn_lr=0.0;
I64 hn_epoch=0;
F64 hn_loss=0.0;
F64 hn_acc=0.0;

F64 hn_hist_loss[HN_HISTORY];
F64 hn_hist_acc[HN_HISTORY];
I64 hn_hist_len=0;
I64 hn_hist_stride=1;

U0 HnHistClear()
{
  hn_hist_len=0;
  hn_hist_stride=1;
}

U0 HnHistSqueeze()
{
  I64 i;
  for (i=0;i<HN_HISTORY/2;i++) {
    hn_hist_loss[i]=hn_hist_loss[2*i+1];
    hn_hist_acc[i]=hn_hist_acc[2*i+1];
  }
  hn_hist_len=HN_HISTORY/2;
  hn_hist_stride*=2;
}

U0 HnHistRecord()
{
  if (hn_epoch%hn_hist_stride==0) {
    if (hn_hist_len==HN_HISTORY)
      HnHistSqueeze();
    hn_hist_loss[hn_hist_len]=hn_loss;
    hn_hist_acc[hn_hist_len]=hn_acc;
    hn_hist_len++;
  }
}

U0 HnTrainMeasure()
{// Loss and accuracy of the current weights, no update.
  I64 i,hits;
  F64 total;
  total=0.0;
  hits=0;
  HnMlpZeroGrad();
  for (i=0;i<hn_points;i++) {
    total+=HnMlpBackward(hn_px[i],hn_py[i],hn_label[i]);
    if ((hn_z>=0.0)==(hn_label[i]==1))
      hits++;
  }
  hn_loss=total/hn_points;
  hn_acc=ToF64(hits)/hn_points;
}

U0 HnTrainReset(I64 task,I64 hidden,F64 lr,U64 seed)
{
  hn_task=task;
  hn_lr=lr;
  hn_epoch=0;
  HnDataMake(task,seed);
  HnMlpInit(hidden,seed+1);
  HnTrainMeasure();
  HnHistClear();
  HnHistRecord();
}

U0 HnTrainEpoch()
{// One Adam step on the whole dataset. Loss/acc describe the
// weights before the step, which is what the gradient saw.
  I64 i,hits;
  F64 total;
  total=0.0;
  hits=0;
  HnMlpZeroGrad();
  for (i=0;i<hn_points;i++) {
    total+=HnMlpBackward(hn_px[i],hn_py[i],hn_label[i]);
    if ((hn_z>=0.0)==(hn_label[i]==1))
      hits++;
  }
  HnAdamStep(hn_lr,hn_points);
  hn_loss=total/hn_points;
  hn_acc=ToF64(hits)/hn_points;
  hn_epoch++;
  HnHistRecord();
}
