// Entry point of every button. Runs in a popup task whose parent is
// the editor showing the notebook, so the click handler never blocks
// on training: it only updates settings and posts requests.

U0 HnHideSelf()
{// The popup running a click owns a window; long commands like SAVE
// would flash it on screen, so take it off the display right away.
  if (LBtr(&Fs->display_flags,DISPLAYf_SHOW))
    LBts(&sys_semas[SEMA_UPDATE_WIN_Z_BUF],0);
}

U0 HnSelectTask(I64 task)
{
  hn_sel_task=task;
  hn_sel_hidden=HnPresetHidden(task);
  hn_sel_lr=HnPresetLr(task);
  hn_req_reset=TRUE;
}

U0 HnToggleTraining()
{
  if (hn_running) {
    hn_running=FALSE;
    return;
  }
  if (hn_pub_loss<HN_DONE_LOSS)
    hn_req_reset=TRUE;
  hn_running=TRUE;
}

U0 HnCmd(I64 cmd)
{
  CDoc *doc;
  HnHideSelf;
  doc=HnPageOf(Fs->parent_task);
  if (!doc)
    return;
  HnPageBind(doc);
  switch (cmd) {
    case HN_CMD_TRAIN:	HnToggleTraining;		break;
    case HN_CMD_STEP:
      hn_running=FALSE;
      hn_req_steps++;
      break;
    case HN_CMD_RESET:
      hn_running=FALSE;
      hn_req_reset=TRUE;
      break;
    case HN_CMD_SAVE:	HnSave(doc);			break;
    case HN_CMD_BLOBS:	HnSelectTask(HN_TASK_BLOBS);	break;
    case HN_CMD_CIRCLES:	HnSelectTask(HN_TASK_CIRCLES);	break;
    case HN_CMD_SPIRALS:	HnSelectTask(HN_TASK_SPIRALS);	break;
    case HN_CMD_HIDDEN4:
      hn_sel_hidden=4;
      hn_req_reset=TRUE;
      break;
    case HN_CMD_HIDDEN8:
      hn_sel_hidden=8;
      hn_req_reset=TRUE;
      break;
    case HN_CMD_HIDDEN16:
      hn_sel_hidden=16;
      hn_req_reset=TRUE;
      break;
    case HN_CMD_LR_LOW:	hn_sel_lr=0.01;			break;
    case HN_CMD_LR_MID:	hn_sel_lr=0.03;			break;
    case HN_CMD_LR_HIGH:	hn_sel_lr=0.1;			break;
    case HN_CMD_SLOW:	hn_sel_speed=HN_SPEED_SLOW;	break;
    case HN_CMD_FAST:	hn_sel_speed=HN_SPEED_FAST;	break;
    case HN_CMD_MAX:	hn_sel_speed=HN_SPEED_MAX;	break;
  }
  HnPageBind(doc);
}
