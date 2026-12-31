#pragma once
#include <stdio.h>

// Redirects a standard stream to a file.
// freopen() closes the stream even when the file cannot be opened, and any
// later write to it is then reported as an invalid parameter by the CRT
// (assertion in Debug, process termination in Release). So make sure that
// the file is writable first, and leave the stream untouched if it is not.
inline bool redirectStdStream(const char *fileName, FILE *stream)
{
	if (!fileName || !*fileName)
		return false;
	FILE *test = fopen(fileName, "a");
	if (!test)
		return false;
	fclose(test);
	if (freopen(fileName, "w", stream))
		return true;
	// The stream has been closed: keep it valid by discarding the output.
	freopen("NUL", "w", stream);
	return false;
}
