(*==============================================================================
 * 组件名称 (Component)  : FC_DL_tcmatVectorCrossProduct
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/BurksEngineering/TcMatrix ｜ 原 POU Vector_CrossProduct ｜ License MIT
 *                         来源文件：TcMatrix/TcMatrix/POUs/Functions/Vector/Vector_CrossProduct.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcmat
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION Vector_CrossProduct : BOOL
VAR_IN_OUT
	Res : Matrix;
END_VAR
VAR_IN_OUT CONSTANT
	Vectors : ARRAY[*] OF POINTER TO Matrix;
END_VAR
VAR
	Ri : UINT;
	Ci : UINT;
	I : DINT;
	M_Vectors : DynamicMatrix;
	M_Det : ShrunkMatrixAccessor;
	Det : LREAL;
	Sign : LREAL;
END_VAR
//a cross product in N dimensions space requires N-1 vectors of length N, the result of which is an N-length vector orthogonal to all supplied vectors. Order of vectors matters.
//if you arrange all supplied vectors horizontally into an almost-square matrix, then each component of the result vector is simply the determinate of the aggregate matrix with the corresponding column removed

IF NOT(Res.IsVector) OR Res.IsEmpty OR (UPPER_BOUND(Vectors,1) - LOWER_BOUND(Vectors,1) + 1) <> Res.Length - 1 THEN
	Vector_CrossProduct := FALSE;
	RETURN;
END_IF

FOR I := LOWER_BOUND(Vectors,1) TO UPPER_BOUND(Vectors,1) DO
	IF Vectors[I] = 0 THEN
		Vector_CrossProduct := FALSE;
		RETURN;
	END_IF
	IF NOT(Vectors[I]^.IsVector) OR Vectors[I]^.Length <> Res.Length THEN
		Vector_CrossProduct := FALSE;
		RETURN;
	END_IF
END_FOR


IF NOT(M_Vectors.Init(Res.Length,Res.Length)) THEN
	Vector_CrossProduct := FALSE;
	RETURN;
END_IF


//build aggregate matrix
FOR Ri := 0 TO M_Vectors.Rows-1 DO
	FOR Ci := 0 TO M_Vectors.Cols-1 DO
		IF Ri = 0 THEN
			M_Vectors.SetRC(Ri,Ci,1);
		ELSE
			I := LOWER_BOUND(Vectors,1)-1 + Ri;
			M_Vectors.SetRC(Ri,Ci,Vectors[I]^.GetI(Ci));
		END_IF
	END_FOR
END_FOR

//if some vectors are parallel or whatever there is no 'one' cross product, so return false
IF M_Vectors.GetDeterminant() = 0 THEN
	Vector_CrossProduct := FALSE;
	RETURN;
END_IF

Vector_CrossProduct := TRUE;

//take determiantes
FOR Ci := 0 TO M_Vectors.Cols-1 DO
	M_Det.Init(M_Vectors,0,Ci);
	IF NOT(Matrix_DeterminateSquare(M_Det, Res=>Det)) THEN
		Vector_CrossProduct := FALSE;
		RETURN;
	END_IF
	Sign := ((UINT_TO_INT(Ci)+1) MOD 2)*2 -1;//even columns are positive, odd columns are negative
	Res.SetI(Ci,Det*Sign);
END_FOR


END_FUNCTION
