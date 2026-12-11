// Tiny MLP: 2 -> hidden -> hidden -> 1, tanh inside, sigmoid out,
// binary cross-entropy loss, Adam optimizer.
// All weights live in one flat vector so saving and Adam stay trivial.

I64 hn_hidden=0;
I64 hn_params=0;
F64 hn_param[HN_MAX_PARAMS];
F64 hn_grad[HN_MAX_PARAMS];
F64 hn_adam_m[HN_MAX_PARAMS];
F64 hn_adam_v[HN_MAX_PARAMS];
F64 hn_adam_b1t=1.0;
F64 hn_adam_b2t=1.0;

// Offsets of each tensor inside hn_param.
I64 hn_w1=0,hn_b1=0,hn_w2=0,hn_b2=0,hn_w3=0,hn_b3=0;

// Logit, activations and deltas of the last forward/backward pass.
F64 hn_z=0.0;
F64 hn_h1[HN_MAX_HIDDEN];
F64 hn_h2[HN_MAX_HIDDEN];
F64 hn_d1[HN_MAX_HIDDEN];
F64 hn_d2[HN_MAX_HIDDEN];

F64 HnTanh(F64 x)
{
  F64 e;
  if (x>20.0)
    return 1.0;
  if (x<-20.0)
    return -1.0;
  e=Exp(2.0*x);
  return (e-1.0)/(e+1.0);
}

F64 HnSigmoid(F64 x)
{
  F64 e;
  if (x>=0.0) {
    e=Exp(-x);
    return 1.0/(1.0+e);
  }
  e=Exp(x);
  return e/(1.0+e);
}

U0 HnMlpLayout(I64 hidden)
{
  hn_hidden=hidden;
  hn_w1=0;
  hn_b1=hn_w1+2*hidden;
  hn_w2=hn_b1+hidden;
  hn_b2=hn_w2+hidden*hidden;
  hn_w3=hn_b2+hidden;
  hn_b3=hn_w3+hidden;
  hn_params=hn_b3+1;
}

U0 HnMlpFill(I64 at,I64 count,F64 limit)
{
  I64 i;
  for (i=0;i<count;i++)
    hn_param[at+i]=HnRngRange(-limit,limit);
}

U0 HnMlpInit(I64 hidden,U64 seed)
{// Glorot uniform weights, zero biases, fresh Adam state.
  I64 i;
  HnMlpLayout(hidden);
  HnRngSeed(seed);
  for (i=0;i<HN_MAX_PARAMS;i++) {
    hn_param[i]=0.0;
    hn_grad[i]=0.0;
    hn_adam_m[i]=0.0;
    hn_adam_v[i]=0.0;
  }
  HnMlpFill(hn_w1,2*hidden,Sqrt(6.0/(2+hidden)));
  HnMlpFill(hn_w2,hidden*hidden,Sqrt(6.0/(hidden+hidden)));
  HnMlpFill(hn_w3,hidden,Sqrt(6.0/(hidden+1)));
  hn_adam_b1t=1.0;
  hn_adam_b2t=1.0;
}

F64 HnMlpForward(F64 x,F64 y)
{// Returns the logit; keeps hidden activations for backprop.
  I64 i,j,h;
  F64 s;
  h=hn_hidden;
  for (i=0;i<h;i++) {
    s=hn_param[hn_b1+i]+hn_param[hn_w1+2*i]*x+hn_param[hn_w1+2*i+1]*y;
    hn_h1[i]=HnTanh(s);
  }
  for (i=0;i<h;i++) {
    s=hn_param[hn_b2+i];
    for (j=0;j<h;j++)
      s+=hn_param[hn_w2+i*h+j]*hn_h1[j];
    hn_h2[i]=HnTanh(s);
  }
  s=hn_param[hn_b3];
  for (i=0;i<h;i++)
    s+=hn_param[hn_w3+i]*hn_h2[i];
  return s;
}

F64 HnMlpPredict(F64 x,F64 y)
{// Probability of label 1.
  return HnSigmoid(HnMlpForward(x,y));
}

U0 HnMlpZeroGrad()
{
  I64 i;
  for (i=0;i<hn_params;i++)
    hn_grad[i]=0.0;
}

F64 HnMlpBackward(F64 x,F64 y,I64 label)
{// Accumulates gradients for one point, returns its loss.
  I64 i,j,h;
  F64 z,dz,s,loss;
  h=hn_hidden;
  z=HnMlpForward(x,y);
  hn_z=z;
  dz=HnSigmoid(z)-label;
  // Stable BCE on logits: max(z,0) - z*t + ln(1+exp(-|z|)).
  loss=Ln(1.0+Exp(-Abs(z)))-z*label;
  if (z>0.0)
    loss+=z;

  hn_grad[hn_b3]+=dz;
  for (i=0;i<h;i++) {
    hn_grad[hn_w3+i]+=dz*hn_h2[i];
    hn_d2[i]=dz*hn_param[hn_w3+i]*(1.0-hn_h2[i]*hn_h2[i]);
  }
  for (j=0;j<h;j++) {
    s=0.0;
    for (i=0;i<h;i++) {
      hn_grad[hn_w2+i*h+j]+=hn_d2[i]*hn_h1[j];
      s+=hn_d2[i]*hn_param[hn_w2+i*h+j];
    }
    hn_d1[j]=s*(1.0-hn_h1[j]*hn_h1[j]);
  }
  for (i=0;i<h;i++) {
    hn_grad[hn_b2+i]+=hn_d2[i];
    hn_grad[hn_b1+i]+=hn_d1[i];
    hn_grad[hn_w1+2*i]+=hn_d1[i]*x;
    hn_grad[hn_w1+2*i+1]+=hn_d1[i]*y;
  }
  return loss;
}

U0 HnAdamStep(F64 lr,I64 batch)
{
  I64 i;
  F64 g,mh,vh;
  hn_adam_b1t*=0.9;
  hn_adam_b2t*=0.999;
  for (i=0;i<hn_params;i++) {
    g=hn_grad[i]/batch;
    hn_adam_m[i]=0.9*hn_adam_m[i]+0.1*g;
    hn_adam_v[i]=0.999*hn_adam_v[i]+0.001*g*g;
    mh=hn_adam_m[i]/(1.0-hn_adam_b1t);
    vh=hn_adam_v[i]/(1.0-hn_adam_b2t);
    hn_param[i]-=lr*mh/(Sqrt(vh)+0.00000001);
  }
}
