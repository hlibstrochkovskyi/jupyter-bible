// Background task: applies requests, trains a batch of epochs,
// renders a frame, publishes it, sleeps one frame. Repeat forever.

I64 HnEpochsPerFrame()
{// Spirals need ~490 epochs at ~23 frames/s: about 21 s slow,
// 7 s fast (made to fit a short demo), 2 s max.
  if (hn_sel_speed==HN_SPEED_SLOW)
    return 1;
  if (hn_sel_speed==HN_SPEED_FAST)
    return 3;
  return 10;
}

U0 HnWorkerRun(I64 epochs)
{
  I64 i;
  hn_lr=hn_sel_lr;
  for (i=0;i<epochs;i++)
    HnTrainEpoch;
  HnFrameDraw;
  HnPublish;
  if (hn_loss<HN_DONE_LOSS)
    hn_running=FALSE;
}

U0 HnWorkerMain(U8 *)
{
  I64 epochs;
  while (TRUE) {
    hn_worker_idle=FALSE;
    if (hn_req_reset) {
      hn_req_reset=FALSE;
      HnTrainReset(hn_sel_task,hn_sel_hidden,hn_sel_lr,HN_SEED);
      HnFrameDraw;
      HnPublish;
    }
    epochs=0;
    if (hn_running)
      epochs=HnEpochsPerFrame;
    else if (hn_req_steps>0) {
      epochs=hn_req_steps;
      hn_req_steps=0;
    }
    if (epochs>0)
      HnWorkerRun(epochs);
    hn_worker_idle=TRUE;
    Sleep(HN_FRAME_MS);
  }
}
