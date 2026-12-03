(*==============================================================================
 * 组件名称 (Component)  : FB_DL_tcmatMatrixCsvWriter
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/BurksEngineering/TcMatrix ｜ 原 POU MatrixCsvWriter ｜ License MIT
 *                         来源文件：TcMatrix/TcMatrix/POUs/Csv/MatrixCsvWriter.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcmat
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION_BLOCK MatrixCsvWriter
VAR_IN_OUT
	M : Matrix;
END_VAR
VAR_INPUT
	bExecute : BOOL;
	sPathName : T_MaxString;
	tTimeout : TIME;//timeout applied indidivudally to each file operation
	pHeader : POINTER TO STRING;
	cbHeaderLen : UDINT;
END_VAR
VAR_OUTPUT
	bBusy : BOOL;
	bError : BOOL;
	nErrId : UDINT;
	nErrStep : UDINT;
END_VAR
VAR
	FileOpen : FB_FileOpen;
	CsvWrite : FB_CSVMemBufferWriter;
	FileWrite : FB_FileWrite;
	FileClose : FB_FileClose;
	
	hFile : UINT;
	buffer : STRING(bufferSize+1);
	bufferOffset : UINT;//0 or 1
	step : UDINT;
	
	Ri : UINT;
	Ci : UINT;
	BuffCmd : E_EnumCmdType;
END_VAR
VAR CONSTANT
	bufferSize : UDINT := 1024;
	dataSize : UDINT := 32;	

	stepReady : UDINT := 0;
	stepOpenFile : UDINT := 1;
	stepWriteHeader : UDINT := 2;
	stepFillBuffer : UDINT := 3;
	stepWriteBuffer : UDINT := 4;
	stepCloseFile : UDINT := 5;
	stepDone : UDINT := 6;
END_VAR
FileOpen(
			sNetId := '',
			sPathName := spathname,
			nMode := FOPEN_MODEWRITE OR FOPEN_MODEBINARY,
			ePath := E_OpenPath.PATH_GENERIC,
			bExecute := step = stepOpenFile,
			tTimeout := tTimeout);
FileWrite(snetId := '',
			hFile := hFile,
			//pWriteBuff := SET INDIVIDUALLY
			//cbWriteLen := SET INDIVIDUALLY
			bExecute := step = stepWriteBuffer OR step = stepWriteHeader,
			tTimeout := tTimeout);
FileClose(
			snetId := '',
			hFile := hFile,
			bexecute := step = stepCloseFile,
			tTimeout := tTimeout);
			
CASE step OF
	stepReady:
		bError := FALSE;
		nErrId := 0;
		nErrStep := 0;
		Ri := 0;
		Ci := 0;
		
		IF bExecute THEN
			IF NOT M.IsEmpty THEN
				bBusy := TRUE;
				step := stepOpenFile;
			END_IF
		END_IF
		
	stepOpenFile:
		
		IF FileOpen.bError THEN
			bError := TRUE;
			nErrId := FileOpen.nErrId;
			nErrStep := step;
			step := stepDone;
		ELSIF NOT(FileOpen.bBusy) THEN
			hFile := FileOpen.hFile;
			IF pHeader <> 0 AND cbHeaderLen > 0 THEN
				step := stepWriteHeader;
				FileWrite.pWriteBuff := pHeader;
				FileWrite.cbWriteLen := cbHeaderLen;
			ELSE
				step := stepFillBuffer;
			END_IF;
		END_IF
		
	stepWriteHeader:
		IF FileWrite.bError THEN
			bError := TRUE;
			nErrId := FileWrite.nErrId;
			nErrStep := step;
			step := stepCloseFile;
		ELSIF NOT(FileWrite.bBusy) THEN
			step := stepFillBuffer;
		END_IF
		
		
	stepFillBuffer:
		//add field divider manually at the beginning of the write block
		IF Ci > 0 THEN
			buffer[0] := DEFAULT_CSV_FIELD_SEP;
			bufferOffset := 1;
		ELSE
			bufferOffset := 0;
		END_IF
		
		BuffCmd := E_EnumCmdType.eEnumCmd_First;
		REPEAT
			CsvWrite(eCmd := BuffCmd,
				putValue := LREAL_TO_STRING(M.GetRC(Ri,Ci)),
				bCRLF := M.Cols = Ci+1,
				pBuffer := ADR(buffer)+bufferOffset,
				cbBuffer := bufferSize-bufferOffset);
				
			IF NOT(CsvWrite.bOk) THEN
				bError := TRUE;
				nErrId := 1;
				nErrStep := step;
				step := stepCloseFile;
				RETURN;
			END_IF
				
			BuffCmd := E_EnumCmdType.eEnumCmd_Next;
			Ci := Ci + 1;
			IF Ci >= M.Cols THEN
				Ci := 0;
				Ri := Ri + 1;
			END_IF
		UNTIL 
			Ri >= M.Rows OR CsvWrite.cbFree < dataSize
		END_REPEAT 
		step := stepWriteBuffer;
		FileWrite.pWriteBuff := ADR(buffer);
		FileWrite.cbWriteLen := CsvWrite.cbSize+bufferOffset;
		
		
	stepWriteBuffer:
		
		IF FileWrite.bError THEN
			bError := TRUE;
			nErrId := FileWrite.nErrId;
			nErrStep := step;
			step := stepDone;
		ELSIF NOT(FileWrite.bBusy) THEN
			IF Ri >= M.Rows THEN
				step := stepCloseFile;
			ELSE
				step := stepFillBuffer;
			END_IF
		END_IF
		
	stepCloseFile:
		
		IF FileClose.bError AND NOT bError THEN
			bError := TRUE;
			nErrId := FileClose.nErrId;
			nErrStep := step;
			step := stepDone;
		ELSIF NOT(FileClose.bBusy) THEN
			step := stepDone;
		END_IF
		
		
	stepDone:
		bBusy := FALSE;
END_CASE

IF NOT bExecute THEN
	step := stepReady;
	bBusy := FALSE;
END_IF

END_FUNCTION_BLOCK
