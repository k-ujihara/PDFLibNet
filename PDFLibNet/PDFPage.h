#pragma once
#include "AFPDFDocInterop.h"
#include "PDFPageInterop.h"

using namespace System;
using namespace System::Drawing;
using namespace System::Runtime::InteropServices;

namespace PDFLibNet
{
	public delegate void WriteToStreamHandler(wchar_t *text, int len);
	public delegate void ReadFromStreamHandler(unsigned char *buffer,int dir,  int pos, int len);
	public delegate	void RenderNotifyFinishedHandler(int page, bool bSuccesss);

	public ref class xPDFStream
		: public System::IO::StreamWriter {
	private:
		GCHandle _gchwriteToStream;
		WriteToStreamHandler ^_writeToStream;
		void _WriteToStreamFunc(wchar_t *str,int len);
	internal:
		void *GetWritePointer();
	public:
		xPDFStream::xPDFStream(System::IO::Stream ^stream,System::Text::Encoding ^enc);
		xPDFStream(System::IO::Stream ^stream);
		xPDFStream(String ^fileName);
		!xPDFStream();
		~xPDFStream();
	};

	public ref class xPDFBinaryReader
		: public System::IO::BinaryReader
	{
	private:
		System::Object ^_readLock;
		GCHandle _gchReadFromStream;
		void *_ptrReadFromStream;
		ReadFromStreamHandler ^_readFromStream;
		void _ReadFromStreamFunc(unsigned char *buffer,int dir,  int pos, int len);
	internal:
		void *GetReadPointer();
	public:
		xPDFBinaryReader(System::IO::Stream ^stream);
		!xPDFBinaryReader();
		~xPDFBinaryReader();
	};
	
	public ref class PDFPage
	{
	private:
		Object ^_errorRender;
		RenderNotifyFinishedHandler ^_internalRenderNotifyFinished;
		RenderNotifyFinishedHandler ^_evRenderNotifyFinished;
		GCHandle _gchRenderNotifyFinished;
		bool _isSuccesed;
		System::IntPtr _thumbHdc;
		PDFPageInterop *_page;
		AFPDFDocInterop *_pdfDoc;
		System::String ^_text;
		System::Drawing::Bitmap ^_thumbNail;
		System::Drawing::Graphics ^_thumbG;
		bool _loaded;
		int _pageNumber;
		void loadPage();
		void extractImages();
		void _RenderNotifyFinished(int page, bool bSuccesss);
		static int MakeCOLORREF(unsigned char r, unsigned char g, unsigned char b)
		{
			return  (int) (((unsigned int)r) | ( ((unsigned int)g) <<8 ) |  ( ((unsigned int)b) << 16 ));
		}
	internal:
		PDFPage(AFPDFDocInterop *pdfDoc, PDFPageInterop *page);
		PDFPage(AFPDFDocInterop *pdfDoc, int page);
		
	public:
		~PDFPage(void);
		property int ImagesCount{
			int get(){
				extractImages();
				return _page->getImagesCount();
			}
		}
		System::Drawing::Image ^GetImage(int index);
		///<summary>
		///Get the text inside a rectangle. The unit is the point (1/72 inch), and the origin is the
		///top left corner of the displayed page. A character is included if its center is inside
		///</summary>
		String ^ExtractText(System::Drawing::Rectangle rect);
		//String ^ExtractWord(System::Drawing::Point p);
		//String ^ExtractWord(System::Drawing::Point p, int iWord, int iCount);

		property String ^ISOAName
		{
			String ^get(){
				char *iso = _page->getISOANum();
				String ^isoS = gcnew String(iso);
				delete iso;
				return isoS;
			}
		}
		property int Rotation
		{
			int get() {
				loadPage();
				return _page->getPageRotate();
			}
		}
		property double Width
		{
			double get(){
				loadPage();
				return _page->getPageWidth();
			}
		}
		property double Height
		{
			double get(){
				loadPage();
				return _page->getPageHeight();
			}
		}

		property System::IO::StreamWriter ^TextStream
		{
			System::IO::StreamWriter ^get(){
				loadPage();
				System::IO::MemoryStream ^mems =  gcnew System::IO::MemoryStream();
				xPDFStream ^str =gcnew xPDFStream((System::IO::Stream ^)mems);
				
				try{
					_page->getTextStream(str->GetWritePointer());
				}catch(System::Runtime::InteropServices::SEHException ^e){
			//Native exception: invalid size in the file, or out of memory
			throw gcnew System::OutOfMemoryException("The page is damaged or too large",e);
		}
				//swr->Flush();
				mems->Flush();
				return str;
			}
		}
		property System::String ^Text{
			String ^get(){
				loadPage();
				if(_text==nullptr){
					wchar_t *text;
					try{
						text=_page->getText();
					}catch(System::Runtime::InteropServices::SEHException ^e){
			//Native exception: invalid size in the file, or out of memory
			throw gcnew System::OutOfMemoryException("The page is damaged or too large",e);
		}
					if(text!=0){
						_text = gcnew String(text);
					}else 
						return String::Empty;
				}
				return _text;
			}
		}
		Boolean HasText(Int32 x, Int32 y){
			loadPage();
			if(!_page)
				return false;
			try{
				return _page->hasText(x,y);
			}catch(System::Runtime::InteropServices::SEHException ^e){
			//Native exception: invalid size in the file, or out of memory
			throw gcnew System::OutOfMemoryException("The page is damaged or too large",e);
		}
		}

		
		///<summary>
		///Get a bitmap asynchronous
		///</summary>
		System::Drawing::Bitmap ^LoadThumbnail(System::Int32 width, System::Int32 height);

		System::Drawing::Bitmap ^GetBitmap(System::Int32 width, System::Int32 height);
		System::Drawing::Bitmap ^GetBitmap(System::Int32 width, System::Int32 height, System::Boolean antialias);
		System::Drawing::Bitmap ^GetBitmap(System::Double dpi, System::Boolean antialias);
		System::Drawing::Bitmap ^GetBitmap(System::Double dpi);

		/*///<summary>
		///Calculate the proportional Height
		///</summary>
		System::Int32 CalcHeight(System::Int32 width);
		System::Int32 CalcWidth(System::Int32 height);
		System::Int32 CalcDPI(System::Int32 width,System::Int32 height);
		*/

		
		event RenderNotifyFinishedHandler ^RenderThumbnailFinished{
			void add(RenderNotifyFinishedHandler ^ ev){
				this->_evRenderNotifyFinished += ev;
			}
			void remove(RenderNotifyFinishedHandler ^ev){
				this->_evRenderNotifyFinished -= ev;
			}
			 void raise(int p, bool b) {
				 RenderNotifyFinishedHandler^ tmp = _evRenderNotifyFinished;
				 if (tmp) {
					return tmp->Invoke(p,b);
				 }
			  }

		}
	};
}