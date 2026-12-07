(*==============================================================================
 * 组件名称 (Component)  : FC_DL_InterpLinear1D
 * 类型 (Type)           : FC（一维分段线性插值）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （分段线性插值：定位 X 所在区间后按斜率线性过渡，
 *                          数值分析教科书标准式，未复制任何 C 源码行）
 * 装配说明 (Assembly)   : 单 POU 自包含；X/Y 各定长 64
 * 适配范围 (Scope)      : 传感器特性曲线线性化、断点表给定、温度补偿表、查表换算
 * 平台映射 (Porting)    :
 *   CODESYS 3.5 / TwinCAT 3 / 汇川 : 均直接可用
 * 端口语义 (Interface)  :
 *   返回插值结果；bInRange=FALSE 表示查询点超出表范围（已按边界值钳位输出）
 *   bAscending 说明 X 表方向；X 表必须严格单调，否则返回 bValid=FALSE
 *   bValid=FALSE 时返回值 = 0.0，调用方须据此拒绝使用
 * 设计约束 (Design)     :
 *   ① X 相邻点相等（斜率为 0/0）时跳过，取该段右值，避免除零
 *   ② 超出范围不外推，按端点钳位——外推在工艺表上通常是错的
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R115
 * 免责 (Notice)         : MIT/Apache-2.0 发布
 *============================================================================*)
FUNCTION FC_DL_InterpLinear1D : REAL
VAR_IN_OUT
    afX : ARRAY[1..64] OF REAL;      (* 自变量表（严格单调）*)
    afY : ARRAY[1..64] OF REAL;      (* 因变量表 *)
END_VAR
VAR_INPUT
    nCount     : INT;
    fXq        : REAL;               (* 查询点 *)
    bAscending : BOOL := TRUE;
END_VAR
VAR_OUTPUT
    bValid   : BOOL;
    bInRange : BOOL;
END_VAR
VAR
    i     : INT;
    fDx   : REAL;
    fT    : REAL;
    bOk   : BOOL;
    bMono : BOOL;
END_VAR

FC_DL_InterpLinear1D := 0.0;
bValid   := FALSE;
bInRange := FALSE;

IF (nCount < 2) OR (nCount > 64) THEN
    RETURN;
END_IF;
IF (fXq <> fXq) OR ((fXq - fXq) <> 0.0) THEN
    RETURN;
END_IF;

(* ---- 全量有限性 + X 表单调性校验 ---- *)
bOk   := TRUE;
bMono := TRUE;
FOR i := 1 TO nCount DO
    IF (afX[i] <> afX[i]) OR ((afX[i] - afX[i]) <> 0.0) THEN
        bOk := FALSE;
    END_IF;
    IF (afY[i] <> afY[i]) OR ((afY[i] - afY[i]) <> 0.0) THEN
        bOk := FALSE;
    END_IF;
    IF i >= 2 THEN
        IF bAscending THEN
            IF afX[i] <= afX[i - 1] THEN
                bMono := FALSE;
            END_IF;
        ELSE
            IF afX[i] >= afX[i - 1] THEN
                bMono := FALSE;
            END_IF;
        END_IF;
    END_IF;
END_FOR;
IF (NOT bOk) OR (NOT bMono) THEN
    RETURN;                          (* 表非法：不猜，直接作废本拍 *)
END_IF;

(* ---- 范围判定（不外推）---- *)
IF bAscending THEN
    IF fXq < afX[1] THEN
        FC_DL_InterpLinear1D := afY[1];
        bValid := TRUE;              (* 钳位输出，但 bInRange=FALSE 提示调用方 *)
        RETURN;
    END_IF;
    IF fXq > afX[nCount] THEN
        FC_DL_InterpLinear1D := afY[nCount];
        bValid := TRUE;
        RETURN;
    END_IF;
ELSE
    IF fXq > afX[1] THEN
        FC_DL_InterpLinear1D := afY[1];
        bValid := TRUE;
        RETURN;
    END_IF;
    IF fXq < afX[nCount] THEN
        FC_DL_InterpLinear1D := afY[nCount];
        bValid := TRUE;
        RETURN;
    END_IF;
END_IF;

bInRange := TRUE;

(* ---- 定位区间 [i-1, i] 并线性插值 ---- *)
FOR i := 2 TO nCount DO
    IF bAscending THEN
        bOk := (fXq >= afX[i - 1]) AND (fXq <= afX[i]);
    ELSE
        bOk := (fXq <= afX[i - 1]) AND (fXq >= afX[i]);
    END_IF;
    IF bOk THEN
        fDx := afX[i] - afX[i - 1];  (* 单调性已校验，故 fDx <> 0 *)
        IF fDx = 0.0 THEN
            FC_DL_InterpLinear1D := afY[i];   (* 理论不可达，双保险 *)
        ELSE
            fT := (fXq - afX[i - 1]) / fDx;
            FC_DL_InterpLinear1D := afY[i - 1] + fT * (afY[i] - afY[i - 1]);
        END_IF;
        bValid := TRUE;
        RETURN;
    END_IF;
END_FOR;

(* 单调性成立时必然在上面的循环内返回；到此说明浮点边界退化，取末点 *)
FC_DL_InterpLinear1D := afY[nCount];
bValid := TRUE;
END_FUNCTION
