// Bakes the current run into the notebook file itself: the canvas
// sprite already holds the picture, so this writes the "last run"
// line and regenerates HnStateLoad() with the weights, then saves.
// The window manager skips a locked document, so the lock is held only
// while entries change, not while text is built or the file written.

#define HN_STATE_LINE	64	// longest generated line is ~53 chars

U8 *HnStateText()
{// The whole HnStateLoad() as one string: one DocPrint is far cheaper
// than hundreds of small ones.
  I64 i;
  U8 *text=MAlloc(HN_STATE_LINE*(HN_MAX_PARAMS+2*HN_HISTORY+4)),*end=text;
  end+=StrLen(StrPrint(end,"U0 HnStateLoad()\n{\n"));
  end+=StrLen(StrPrint(end,"  HnSnapOpen(%d,%d,0x%X,%d,%d,%d);\n",
        hn_task,hn_hidden,HnBitsOf(hn_lr),hn_epoch,hn_hist_len,
        hn_hist_stride));
  for (i=0;i<hn_params;i++)
    end+=StrLen(StrPrint(end,"  HnSnapBits(HN_SNAP_PARAM,%d,0x%X);\n",i,
          HnBitsOf(hn_param[i])));
  for (i=0;i<hn_hist_len;i++) {
    end+=StrLen(StrPrint(end,"  HnSnapBits(HN_SNAP_LOSS,%d,0x%X);\n",i,
          HnBitsOf(hn_hist_loss[i])));
    end+=StrLen(StrPrint(end,"  HnSnapBits(HN_SNAP_ACC,%d,0x%X);\n",i,
          HnBitsOf(hn_hist_acc[i])));
  }
  StrPrint(end,"  HnSnapClose;\n}\n");
  return text;
}

U0 HnSave(CDoc *doc)
{
  U8 last[STR_LEN],*state;
  Bool unlock;
  HnPause;
  StrPrint(last,"%s, hidden %d, lr %5.3f: epoch %d, loss %7.4f, acc %5.1f%%",
        HnTaskName(hn_task),hn_hidden,hn_lr,hn_epoch,hn_loss,hn_acc*100.0);
  state=HnStateText;
  unlock=DocLock(doc);
  hn_shown_seq=-1;
  HnCanvasSync(doc);
  HnReplace(doc,"last-begin","last-end",last);
  HnReplace(doc,"state-begin","state-end",state);
  DocTop(doc);
  if (unlock)
    DocUnlock(doc);
  Free(state);
  DocWrite(doc);
  hn_saves++;
}
