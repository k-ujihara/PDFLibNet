#pragma once
#include "stdafx.h"
#include "Object.h"
#include "globals.h"

#define fileStreamBufSize 8192
typedef void (__stdcall *READFROMSTREAM)(unsigned char *,int,int,int);
class StreamCallback: 
	public BaseStream {
public:

  /*StreamCallback(FILE *fA, Guint startA, GBool limitedA,
	     Guint lengthA, Object *dictA);*/
 StreamCallback(READFROMSTREAM callback,long fullLenght, GFileOffset startA, GBool limitedA,GFileOffset lengthA, Object *dictA);
  virtual ~StreamCallback();
  virtual Stream *copy();
  virtual Stream *makeSubStream(GFileOffset startA, GBool limitedA,GFileOffset lengthA, Object *dictA);
  virtual StreamKind getKind() { return strFile; }
  virtual void reset();
  virtual void close();
  virtual int getChar()
    { return (bufPtr >= bufEnd && !fillBuf()) ? EOF : (*bufPtr++ & 0xff); }
  virtual int lookChar()
    { return (bufPtr >= bufEnd && !fillBuf()) ? EOF : (*bufPtr & 0xff); }
  virtual GFileOffset getPos() { return bufPos + (int)(bufPtr - buf); }
  virtual void setPos(GFileOffset pos, int dir = 0);
  virtual GFileOffset getStart() { return start; }
  virtual void moveStart(int delta);
private:

  GBool fillBuf();

  READFROMSTREAM _callback;
  long _fullLenght;
  GFileOffset start;
  GBool limited;
  GFileOffset length;
  char buf[fileStreamBufSize];
  char *bufPtr;
  char *bufEnd;
  GFileOffset bufPos;
  GFileOffset savePos;
  GFileOffset currentPos;

  GBool saved;
};