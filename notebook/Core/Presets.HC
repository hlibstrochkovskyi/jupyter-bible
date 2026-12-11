// Default settings per task, tuned on the host with host/Reference.c
// so that every task visibly converges within its epoch budget.

#define HN_SEED	1337

I64 HnPresetHidden(I64 task)
{
  if (task==HN_TASK_BLOBS)
    return 4;
  if (task==HN_TASK_CIRCLES)
    return 8;
  return 16;
}

F64 HnPresetLr(I64 task)
{
  if (task==HN_TASK_BLOBS)
    return 0.03;
  if (task==HN_TASK_CIRCLES)
    return 0.03;
  return 0.03;
}

I64 HnPresetEpochs(I64 task)
{
  if (task==HN_TASK_BLOBS)
    return 300;
  if (task==HN_TASK_CIRCLES)
    return 600;
  return 2000;
}
