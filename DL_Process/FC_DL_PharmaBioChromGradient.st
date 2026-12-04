(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PharmaBioChromGradient
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·生物制药上游（层析）
 * 功能 (Function)       :
 *   层析梯度洗脱的 B%（洗脱液比例）与时长核算，支持线性梯度与台阶梯度两种。
 *   ① 梯度长度按 **CV（柱体积）** 给，必须先折成体积再折成 B%：
 *      B% = 100 × V_已洗脱 / (CV × V_col)；直接拿"已洗脱毫升数"除以 CV 数是
 *      把体积当柱数，结果差 V_col 倍，且随柱型不同而不同，最难察觉；
 *   ② 线性梯度的总时长 = CV × V_col / 流量；台阶梯度没有"坡度"，其时长是
 *      "到台阶点的体积 / 流量"，本件按模式分别给出，不混用一个公式；
 *   ③ B% 在梯度结束后按 100% 封顶（线性）或保持台阶值（台阶），
 *      不继续外推——外推到 120% 会让配液泵超量程报警。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GE/ Cytiva《Protein
 *                         Purification Handbook》第 6 章梯度洗脱与 CV 定义，
 *                         及《生物分离工程》第 5 章层析操作参数
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL
 * 接口约定 (Contract)   : nMode ∈ {1 线性, 2 台阶}；rCvLen>0；rColVolL>0；rFlowLph>0
 * 轮次 (Round)          : AUTHOR-R142 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nMode      : INT  ｜ 1=线性梯度 2=台阶梯度
// [IN ] rCvLen     : REAL ｜ 梯度长度，柱体积数 CV（线性=梯度总 CV；台阶=到达台阶的 CV）
// [IN ] rColVolL   : REAL ｜ 柱体积 L
// [IN ] rFlowLph   : REAL ｜ 流速 L/h
// [IN ] rVolEluted : REAL ｜ 已洗脱体积 L（从梯度起点算）
// [IN ] rStepPct   : REAL ｜ 台阶模式的目标 B%（仅 nMode=2 有效）
// [OUT] rBPct      : REAL ｜ 当前 B%（0..100）
// [OUT] rGradVolL  : REAL ｜ 梯度总/到台阶体积 L
// [OUT] rGradMin   : REAL ｜ 梯度总/到台阶时长 min
// [OUT] rRemainMin : REAL ｜ 距梯度结束/到台阶的剩余时长 min
// [OUT] bBad       : BOOL ｜ 入参非法
// [RET] 有效       : BOOL（= NOT bBad）
// 计算口径 / formula: 线性 B=100*V/(CV*Vcol)；台阶 B=step(V≥CV*Vcol)；时长=体积/流量*60
// 调用示例 / usage:
//   // 线性 20 CV、柱体积 1.0 L、流速 2.0 L/h、已洗 8 L
//   bOk := FC_DL_PharmaBioChromGradient(nMode := 1, rCvLen := 20.0, rColVolL := 1.0,
//            rFlowLph := 2.0, rVolEluted := 8.0, rStepPct := 0.0,
//            rBPct => rB, rGradVolL => rV, rGradMin => rM, rRemainMin => rR, bBad => bX);
//   // 梯度体积 20 L → rB=40%；总时长 600 min；剩余 360 min
// 扫描周期 / scan:  每周期（或每 5 s）调用刷新显示；无状态，可重入
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PharmaBioChromGradient : BOOL
VAR_INPUT
    nMode      : INT;
    rCvLen     : REAL;
    rColVolL   : REAL;
    rFlowLph   : REAL;
    rVolEluted : REAL;
    rStepPct   : REAL;
END_VAR
VAR_OUTPUT
    rBPct      : REAL;
    rGradVolL  : REAL;
    rGradMin   : REAL;
    rRemainMin : REAL;
    bBad       : BOOL;
END_VAR
VAR
    rV : REAL;
END_VAR

FC_DL_PharmaBioChromGradient := FALSE;
rBPct := 0.0; rGradVolL := 0.0; rGradMin := 0.0; rRemainMin := 0.0; bBad := FALSE;

// 段 1｜入参校验
IF (rCvLen <= 0.0) OR (rColVolL <= 0.0) OR (rFlowLph <= 0.0) THEN
    bBad := TRUE; RETURN;
END_IF;
IF rVolEluted < 0.0 THEN
    bBad := TRUE; RETURN;
END_IF;
IF (nMode <> 1) AND (nMode <> 2) THEN
    bBad := TRUE; RETURN;
END_IF;
IF (nMode = 2) AND ((rStepPct < 0.0) OR (rStepPct > 100.0)) THEN
    bBad := TRUE; RETURN;
END_IF;

// 段 2｜CV → 体积 → 时长（体积是唯一中间量，避免两处各折一次）
rGradVolL := rCvLen * rColVolL;
rGradMin := rGradVolL / rFlowLph * 60.0;

// 段 3｜按模式算 B%
IF nMode = 1 THEN
    IF rGradVolL > 0.0 THEN
        rV := rVolEluted / rGradVolL * 100.0;
    ELSE
        rV := 0.0;
    END_IF;
    IF rV > 100.0 THEN
        rBPct := 100.0;              // 封顶：不外推到 120%
    ELSIF rV < 0.0 THEN
        rBPct := 0.0;
    ELSE
        rBPct := rV;
    END_IF;
ELSE
    IF rVolEluted >= rGradVolL THEN
        rBPct := rStepPct;           // 到达台阶：直接跳到目标 B%
    ELSE
        rBPct := 0.0;
    END_IF;
END_IF;

// 段 4｜剩余时长（到梯度结束 / 到台阶点）
IF rVolEluted >= rGradVolL THEN
    rRemainMin := 0.0;
ELSE
    rRemainMin := (rGradVolL - rVolEluted) / rFlowLph * 60.0;
END_IF;

FC_DL_PharmaBioChromGradient := TRUE;
END_FUNCTION
