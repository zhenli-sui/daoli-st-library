(*==============================================================================
 * 组件名称 (Component)  : FC_DL_tcmatMatrixInvertSquare
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/BurksEngineering/TcMatrix ｜ 原 POU Matrix_InvertSquare ｜ License MIT
 *                         来源文件：TcMatrix/TcMatrix/POUs/Functions/Matrix/Matrix_InvertSquare.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcmat
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION Matrix_InvertSquare : BOOL
VAR_IN_OUT
	M : Matrix;
END_VAR
VAR_INPUT
	Tolerance : LREAL;//numbers with a smaller magnitude than this will not be used as denominators, sintead resulting in an abort
END_VAR

VAR
	Ri : UINT;
	Ci : UINT;
	Ni : UINT;
	Mi : UINT;
	temp : LREAL;
END_VAR
IF NOT(M.IsSquare)THEN
	Matrix_InvertSquare := FALSE;
	RETURN;
END_IF

Matrix_InvertSquare := TRUE;

IF M.Length <= 1 THEN
	RETURN;
END_IF

FOR Mi := 0 TO M.Cols-1 DO
	//for each element RC(Ni,Ni)....
	temp := M.GetRC(Mi,Mi);//used as denominator everywhere
	IF ABS(temp) < Tolerance THEN
		Matrix_InvertSquare := FALSE;
		RETURN;
	END_IF;
	
	//Kron reduction
	FOR Ri := 0 TO M.Rows-1 DO
		IF Ri <> Mi THEN
			FOR Ci := 0 TO M.Cols-1 DO
				IF Ci <> Mi THEN
					M.SetRC(Ri,Ci,M.GetRC(Ri,Ci) - M.GetRC(Ri,Mi)*M.GetRC(Mi,Ci)/temp);
				END_IF
			END_FOR
		END_IF;
	END_FOR
	
	temp := -1/temp;
	M.SetRC(Mi,Mi,temp);
	FOR Ni := 0 TO M.Cols-1 DO
		IF Ni <> Mi THEN
			M.SetRC(Mi,Ni,M.GetRC(Mi,Ni)*temp);
			M.SetRC(Ni,Mi,M.GetRC(Ni,Mi)*temp);
		END_IF;
	END_FOR
	
END_FOR

M.Scale(-1);

END_FUNCTION
