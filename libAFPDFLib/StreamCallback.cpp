#include "StreamCallback.h"

StreamCallback::StreamCallback(READFROMSTREAM callback,long fullLenght, GFileOffset startA, GBool limitedA, GFileOffset lengthA, Object *dictA)
: BaseStream(dictA)
{
  _callback = callback;
  _fullLenght = fullLenght;
  currentPos=startA;
  start = startA;
  limited = limitedA;
  length = lengthA;
  bufPtr = bufEnd = buf;
  bufPos = start;
  savePos = 0;
  saved = gFalse;

}

StreamCallback::~StreamCallback() {
  close();  
}

Stream *StreamCallback::copy() {
  Object dictA;
  dict.copy(&dictA);
  return new StreamCallback(_callback,_fullLenght, start, limited, length, &dictA);
}

Stream *StreamCallback::makeSubStream(GFileOffset startA, GBool limitedA, GFileOffset lengthA, Object *dictA) {
  return new StreamCallback(_callback,_fullLenght, startA, limitedA, lengthA, dictA);
}


void StreamCallback::reset() 
{
  savePos = currentPos+start;
  currentPos =start;

  saved = gTrue;
  bufPtr = bufEnd = buf;
  bufPos = start;
}


void StreamCallback::close() {
  if (saved) {
	currentPos=savePos;	
    saved = gFalse;
  }
}

GBool StreamCallback::fillBuf() {
  int n;
  gLockMutex(&gStreamMutex);
  __try { 	  
	  if(_callback==0)
		  return gFalse;
	  
	  bufPos += bufEnd - buf;
	  bufPtr = bufEnd = buf;
	  if (limited && bufPos >= start + length) 
		return gFalse;

	  if (limited && bufPos + fileStreamBufSize > start + length) {
		n = (int)(start + length - bufPos);
	  } else {
		n = fileStreamBufSize;
	  }
	  if(bufPos + n > _fullLenght)
		  n = (int)(_fullLenght - bufPos);
	  if(n <= 0)
		  return gFalse;
	  _callback((unsigned char *)buf,1,(int)bufPos,n);
	  //n = fread(buf, 1, n, f);
	  bufEnd = buf + n;
	  if (bufPtr >= bufEnd) 
		return gFalse;
	  
	  return gTrue;
  }
  __finally 
  {
	  gUnlockMutex(&gStreamMutex);
  }
}


void StreamCallback::setPos(GFileOffset pos, int dir) {
  if (dir >= 0) {
	currentPos = pos;
    bufPos = pos;
  } else {
	
    if (pos > _fullLenght)
      pos = _fullLenght;
    
    bufPos = _fullLenght-pos;
	currentPos = bufPos;
  }
  bufPtr = bufEnd = buf;
}

void StreamCallback::moveStart(int delta) {
  start += delta;
  bufPtr = bufEnd = buf;
  bufPos = start;
}
