// Everything that touches the open notebook document: finding the
// anchors placed by the header, the canvas sprite, the live status
// line and the selection marks on option buttons.
//
// Anchors used:  canvas  status  last-begin  last-end
//                state-begin  state-end
// After "status" come the per-frame hook (empty, +TC) and the status text.

CDocEntry *HnAnchor(CDoc *doc,U8 *name)
{
  CDocEntry *e=doc->head.next;
  while (e!=doc) {
    if (e->type_u8==DOCT_ANCHOR && (e->de_flags&DOCEF_AUX_STR) &&
          e->aux_str && !StrCmp(e->aux_str,name))
      return e;
    e=e->next;
  }
  return NULL;
}

U8 *HnCanvasPixels(CDoc *doc)
{// Pixel bytes of the bitmap sprite right after the canvas anchor.
  CDocEntry *e=HnAnchor(doc,"canvas");
  CSprite *s;
  if (!e)
    return NULL;
  e=e->next;
  if (e==doc || e->type_u8!=DOCT_SPRITE || !e->bin_data ||
        !e->bin_data->data)
    return NULL;
  s=e->bin_data->data-offset(CSprite.start);
  if ((s->type&SPG_TYPE_MASK)!=SPT_BITMAP ||
        s->pwhu.width!=HN_FRAME_W || s->pwhu.height!=HN_FRAME_H)
    return NULL;
  return &s->pwhu.u;
}

U0 HnCanvasEnsure(CDoc *doc)
{// First run on a fresh file: put an empty bitmap after the anchor.
  CDocEntry *a,*old_entry;
  I64 old_col;
  CDC *dc;
  U8 *elems;
  if (HnCanvasPixels(doc) || !(a=HnAnchor(doc,"canvas")))
    return;
  dc=DCNew(HN_FRAME_W,HN_FRAME_H);
  elems=DC2Sprite(dc);
  DCDel(dc);
  old_entry=doc->cur_entry;
  old_col=doc->cur_col;
  doc->cur_entry=a->next;
  doc->cur_col=0;
  DocSprite(doc,elems);
  doc->cur_entry=old_entry;
  doc->cur_col=old_col;
  Free(elems);
}

U0 HnCanvasSync(CDoc *doc)
{// Copies the newest published frame into the sprite, if it is free.
  U8 *px;
  if (hn_shown_seq==hn_pub_seq || !(px=HnCanvasPixels(doc)))
    return;
  if (LBts(&hn_pub_lock,0))
    return;
  MemCpy(px,hn_pub_frame,HN_FRAME_BYTES);
  hn_shown_seq=hn_pub_seq;
  LBtr(&hn_pub_lock,0);
}

U0 HnStatusText(U8 *buf)
{
  U8 *state="paused";
  if (hn_running)
    state="training";
  StrPrint(buf,"%s  epoch %d  loss %7.4f  acc %5.1f%%  %s",
        HnTaskName(hn_sel_task),hn_pub_epoch,hn_pub_loss,
        hn_pub_acc*100.0,state);
}

U8 *HnFrameCb(CDoc *doc,CDocEntry *hook,CTask *mem_task)
{// Called by the window manager on every frame while the doc is shown.
// The hook itself stays empty; it rewrites the plain status text right
// after it, so whatever the editor saves keeps the last status.
  U8 buf[STR_LEN];
  CDocEntry *st=hook->next;
  HnCanvasSync(doc);
  if (st!=doc && st->type_u8==DOCT_TEXT && st->tag) {
    HnStatusText(buf);
    if (StrCmp(buf,st->tag)) {
      Free(st->tag);
      st->tag=StrNew(buf,doc->mem_task);
    }
  }
  return StrNew("",mem_task);
}

U0 HnMark(CDoc *doc,U8 *cmd,Bool on)
{// Option buttons read "[ Label ]"; the chosen one becomes "[>Label<]".
  CDocEntry *e=doc->head.next;
  I64 n;
  while (e!=doc) {
    if (e->type_u8==DOCT_MACRO && e->left_macro && e->tag &&
          StrMatch(cmd,e->left_macro)) {
      n=StrLen(e->tag);
      if (n>=4 && e->tag[0]=='[' && e->tag[n-1]==']') {
        if (on) {
          e->tag[1]='>';
          e->tag[n-2]='<';
        } else {
          e->tag[1]=' ';
          e->tag[n-2]=' ';
        }
      }
    }
    e=e->next;
  }
}

U0 HnMarkAll(CDoc *doc)
{
  HnMark(doc,"(HN_CMD_BLOBS)",hn_sel_task==HN_TASK_BLOBS);
  HnMark(doc,"(HN_CMD_CIRCLES)",hn_sel_task==HN_TASK_CIRCLES);
  HnMark(doc,"(HN_CMD_SPIRALS)",hn_sel_task==HN_TASK_SPIRALS);
  HnMark(doc,"(HN_CMD_HIDDEN4)",hn_sel_hidden==4);
  HnMark(doc,"(HN_CMD_HIDDEN8)",hn_sel_hidden==8);
  HnMark(doc,"(HN_CMD_HIDDEN16)",hn_sel_hidden==16);
  HnMark(doc,"(HN_CMD_LR_LOW)",hn_sel_lr<0.02);
  HnMark(doc,"(HN_CMD_LR_MID)",0.02<=hn_sel_lr<0.05);
  HnMark(doc,"(HN_CMD_LR_HIGH)",hn_sel_lr>=0.05);
  HnMark(doc,"(HN_CMD_SLOW)",hn_sel_speed==HN_SPEED_SLOW);
  HnMark(doc,"(HN_CMD_FAST)",hn_sel_speed==HN_SPEED_FAST);
  HnMark(doc,"(HN_CMD_MAX)",hn_sel_speed==HN_SPEED_MAX);
}

U0 HnReplace(CDoc *doc,U8 *begin,U8 *end,U8 *text)
{// Replaces everything between two anchors with plain text.
  CDocEntry *b=HnAnchor(doc,begin),*z=HnAnchor(doc,end),*e,*next;
  if (!b || !z)
    return;
  e=b->next;
  while (e!=z && e!=doc) {
    next=e->next;
    DocEntryDel(doc,e);
    e=next;
  }
  doc->cur_entry=z;
  doc->cur_col=0;
  if (text)
    DocPrint(doc,"%s",text);
}

CDoc *HnPageOf(CTask *task)
{// The notebook as opened in the editor that launched the command.
  CDoc *doc;
  if (!TaskValidate(task))
    return NULL;
  doc=task->put_doc;
  if (doc && doc->doc_signature==DOC_SIGNATURE_VAL && HnAnchor(doc,"canvas"))
    return doc;
  doc=task->display_doc;
  if (doc && doc->doc_signature==DOC_SIGNATURE_VAL && HnAnchor(doc,"canvas"))
    return doc;
  return NULL;
}

U0 HnPageBind(CDoc *doc)
{// Hooks the live document up to the runtime. Safe to repeat.
  CDocEntry *e;
  Bool unlock=DocLock(doc);
  HnCanvasEnsure(doc);
  if ((e=HnAnchor(doc,"status")) && (e=e->next)!=doc &&
        e->type_u8==DOCT_TEXT) {
    e->tag_cb=&HnFrameCb;
    e->de_flags|=DOCEF_TAG_CB;
  }
  hn_shown_seq=-1;
  HnMarkAll(doc);
  if (unlock)
    DocUnlock(doc);
}
