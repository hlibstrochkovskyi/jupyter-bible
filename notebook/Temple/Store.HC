// Bakes the current run into the notebook file itself: the canvas
// sprite already holds the picture, so this writes the "last run"
// line and regenerates HnStateLoad() with the weights, then saves.

U0 HnWriteState(CDoc *doc)
{
  I64 i;
  HnReplace(doc,"state-begin","state-end",NULL);
  DocPrint(doc,"U0 HnStateLoad()\n{\n");
  DocPrint(doc,"  HnSnapOpen(%d,%d,0x%X,%d,%d,%d);\n",hn_task,hn_hidden,
        HnBitsOf(hn_lr),hn_epoch,hn_hist_len,hn_hist_stride);
  for (i=0;i<hn_params;i++)
    DocPrint(doc,"  HnSnapBits(HN_SNAP_PARAM,%d,0x%X);\n",i,
          HnBitsOf(hn_param[i]));
  for (i=0;i<hn_hist_len;i++) {
    DocPrint(doc,"  HnSnapBits(HN_SNAP_LOSS,%d,0x%X);",i,
          HnBitsOf(hn_hist_loss[i]));
    DocPrint(doc,"HnSnapBits(HN_SNAP_ACC,%d,0x%X);\n",i,
          HnBitsOf(hn_hist_acc[i]));
  }
  DocPrint(doc,"  HnSnapClose;\n}\n");
}

U0 HnWriteLastRun(CDoc *doc)
{
  U8 buf[STR_LEN];
  StrPrint(buf,"%s, hidden %d, lr %5.3f: epoch %d, loss %7.4f, acc %5.1f%%",
        HnTaskName(hn_task),hn_hidden,hn_lr,hn_epoch,hn_loss,hn_acc*100.0);
  HnReplace(doc,"last-begin","last-end",buf);
}

U0 HnSave(CDoc *doc)
{
  Bool unlock;
  HnPause;
  unlock=DocLock(doc);
  hn_shown_seq=-1;
  HnCanvasSync(doc);
  HnWriteLastRun(doc);
  HnWriteState(doc);
  DocTop(doc);
  DocWrite(doc);
  if (unlock)
    DocUnlock(doc);
}
