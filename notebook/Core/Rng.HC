// xorshift64: same sequence on TempleOS and on the host,
// so datasets and initial weights match bit for bit.

U64 hn_rng=1;

U0 HnRngSeed(U64 seed)
{
  hn_rng=seed;
  if (hn_rng==0)
    hn_rng=0x9E3779B97F4A7C15;
}

U64 HnRngNext()
{
  hn_rng=hn_rng^(hn_rng<<13);
  hn_rng=hn_rng^(hn_rng>>7);
  hn_rng=hn_rng^(hn_rng<<17);
  return hn_rng;
}

F64 HnRngUniform()
{// [0,1)
  I64 bits;
  bits=(HnRngNext()>>11)&0x1FFFFFFFFFFFFF;
  return bits/9007199254740992.0;
}

F64 HnRngRange(F64 lo,F64 hi)
{
  return lo+(hi-lo)*HnRngUniform();
}

F64 HnRngGauss()
{// Box-Muller, one sample per call.
  F64 u,v;
  u=HnRngUniform();
  if (u<0.000000000001)
    u=0.000000000001;
  v=HnRngUniform();
  return Sqrt(-2.0*Ln(u))*Cos(2.0*HN_PI*v);
}
