// Runs once, inside the adam task, the first time any button is
// clicked: restores the saved run, draws it and starts the worker.

U0 HnBoot()
{
  I64 cpu=0;
  HnTrainReset(HN_TASK_SPIRALS,HnPresetHidden(HN_TASK_SPIRALS),
        HnPresetLr(HN_TASK_SPIRALS),HN_SEED);
  HnStateLoad;
  hn_sel_task=hn_task;
  hn_sel_hidden=hn_hidden;
  hn_sel_lr=hn_lr;
  HnFrameDraw;
  HnPublish;
  if (mp_cnt>1)
    cpu=1;
  hn_worker=Spawn(&HnWorkerMain,NULL,"HolyNotebook",cpu);
}

HnBoot;
