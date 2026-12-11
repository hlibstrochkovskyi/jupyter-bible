// Restores a training snapshot. The notebook saves itself as a
// HnStateLoad() function made of these calls; floats travel as raw
// 64-bit patterns so nothing is lost to decimal printing.

#define HN_SNAP_PARAM	0
#define HN_SNAP_LOSS	1
#define HN_SNAP_ACC	2

U0 HnSnapOpen(I64 task,I64 hidden,U64 lr_bits,I64 epoch,
              I64 hist_len,I64 hist_stride)
{
  F64 lr;
  MemCpy(&lr,&lr_bits,8);
  HnTrainReset(task,hidden,lr,HN_SEED);
  hn_epoch=epoch;
  hn_hist_len=hist_len;
  hn_hist_stride=hist_stride;
}

U0 HnSnapBits(I64 table,I64 i,U64 bits)
{
  if (table==HN_SNAP_PARAM && i<HN_MAX_PARAMS)
    MemCpy(&hn_param[i],&bits,8);
  if (table==HN_SNAP_LOSS && i<HN_HISTORY)
    MemCpy(&hn_hist_loss[i],&bits,8);
  if (table==HN_SNAP_ACC && i<HN_HISTORY)
    MemCpy(&hn_hist_acc[i],&bits,8);
}

U0 HnSnapClose()
{
  HnTrainMeasure();
}

U64 HnBitsOf(F64 x)
{
  U64 bits;
  MemCpy(&bits,&x,8);
  return bits;
}
