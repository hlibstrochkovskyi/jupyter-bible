// State shared by three parties:
//   command task  - short-lived popup that runs HnCmd() on each click
//   worker        - trains and renders, on core 1 when there is one
//   frame hook    - window manager callback that refreshes the canvas
// Commands only post requests; the worker owns the network.

#define HN_CMD_TRAIN	1
#define HN_CMD_STEP	2
#define HN_CMD_RESET	3
#define HN_CMD_SAVE	4
#define HN_CMD_BLOBS	10
#define HN_CMD_CIRCLES	11
#define HN_CMD_SPIRALS	12
#define HN_CMD_HIDDEN4	20
#define HN_CMD_HIDDEN8	21
#define HN_CMD_HIDDEN16	22
#define HN_CMD_LR_LOW	30
#define HN_CMD_LR_MID	31
#define HN_CMD_LR_HIGH	32
#define HN_CMD_SLOW	40
#define HN_CMD_FAST	41
#define HN_CMD_MAX	42

#define HN_SPEED_SLOW	0
#define HN_SPEED_FAST	1
#define HN_SPEED_MAX	2

#define HN_FRAME_MS	33
#define HN_DONE_LOSS	0.01
#define HN_FRAME_BYTES	(HN_FRAME_W*HN_FRAME_H)

I64 hn_sel_task=0,hn_sel_hidden=0,hn_sel_speed=HN_SPEED_FAST;
F64 hn_sel_lr=0.0;

Bool hn_running=FALSE,hn_req_reset=FALSE,hn_worker_idle=TRUE;
I64 hn_req_steps=0;
CTask *hn_worker=NULL;
I64 hn_saves=0;		// finished SAVEs, lets a script wait for one

// Last finished frame, handed from the worker to the frame hook.
I64 hn_pub_lock=0,hn_pub_seq=0,hn_shown_seq=-1;
U8 hn_pub_frame[HN_FRAME_BYTES];
I64 hn_pub_epoch=0;
F64 hn_pub_loss=0.0,hn_pub_acc=0.0;

U8 *HnTaskName(I64 task)
{
  if (task==HN_TASK_BLOBS)
    return "Blobs";
  if (task==HN_TASK_CIRCLES)
    return "Circles";
  return "Spirals";
}

U0 HnPublish()
{
  while (LBts(&hn_pub_lock,0))
    Yield;
  MemCpy(hn_pub_frame,hn_frame,HN_FRAME_BYTES);
  hn_pub_epoch=hn_epoch;
  hn_pub_loss=hn_loss;
  hn_pub_acc=hn_acc;
  hn_pub_seq++;
  LBtr(&hn_pub_lock,0);
}

U0 HnPause()
{// Stops training and waits until the worker is between batches.
  hn_running=FALSE;
  while (!hn_worker_idle)
    Yield;
}
