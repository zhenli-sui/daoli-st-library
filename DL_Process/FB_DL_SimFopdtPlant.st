(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimFopdtPlant
 * 类型 (Type)           : FB（有状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B8 设备工艺测试仿真·过程对象动力学
 * 功能 (Function)       :
 *   通用单容过程对象仿真：一阶惯性 + 纯滞后（FOPDT）。控制器参数整定与虚拟产线
 *   联调时用来替代真实被控对象。
 *   离散化取零阶保持精确解 a = exp(-Δt/T)，不是 1-Δt/T 的近似——后者在 Δt 接近
 *   T 时把等效时间常数放大近一倍（Δt=T 时误差 100%）。
 *   纯滞后用环形缓冲实现，延迟取整数拍且不做插值：插值会在阶跃时刻造出非物理的
 *   超前响应，使"对象本身"带上不存在的微分作用。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Seborg《Process Dynamics and Control》第 5、6 章（FOPDT 与 ZOH
 *                         离散化）、Åström & Hägglund《PID Controllers》第 2 章
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 IEC，无物理地址
 * 接口约定 (Contract)   : nDelayMax 运行中不得变更（改容量将使环形缓冲错位）；开机前历史输入按 0 处理，rY0 只决定输出初值
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)

// 参数说明 / Parameter reference
//   rU        输入（工程单位，如 % 或 m³/h）
//   rDt       采样间隔 [s]，须 >0，与上层任务周期一致
//   rGain     静态增益 K（输出单位/输入单位）
//   rTau      时间常数 T [s]，须 >0；T 越小响应越快
//   rDeadTime 纯滞后 θ [s]，>=0
//   nDelayMax 延迟缓冲容量 [1..64] 拍，须 >= ceil(θ/Δt)+1
//   rY0       输出初值（开机时 y(0)）
//   bEnable   FALSE 时输出冻结，只刷新 rYss（便于"暂停对象"做静态检查）
//   bReset    复位：清延迟缓冲并把 rY 置回 rY0
// 计算口径 / formula:
//   a = exp(-Δt/T)；y(k) = a·y(k-1) + (1-a)·K·u(k-d)，d = round(θ/Δt)
//   rYss = K·u(k)（不含滞后的稳态预测）；稳态带 = 2% 相对 或 1e-3 绝对
//   延迟拍数 d 被容量截断时置 bCapWarn，不静默降级
// 调用示例 / usage:
//   fbObj(rU := rMv, rDt := 0.1, rGain := 2.5, rTau := 30.0, rDeadTime := 5.0,
//         nDelayMax := 64, rY0 := 0.0, bEnable := TRUE, bReset := FALSE,
//         rY => rPv, rYss => rPvSoll, bSettled => bStable);
// 扫描周期 / 与 rDt 相同（典型 0.1 s）；bEnable=FALSE 时仍须每拍调用以刷新 rYss
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址、无动态内存
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimFopdtPlant
VAR_INPUT
    rU        : REAL;
    rDt       : REAL;
    rGain     : REAL;
    rTau      : REAL;
    rDeadTime : REAL;
    nDelayMax : INT;
    rY0       : REAL;
    bEnable   : BOOL;
    bReset    : BOOL;
END_VAR
VAR_OUTPUT
    rY        : REAL;   // 对象输出
    rYss      : REAL;   // 稳态预测 K·u（无滞后）
    rUDelayed : REAL;   // 实际参与计算的延迟后输入
    nDelayUsed: INT;    // 生效延迟拍数 d
    bSettled  : BOOL;   // 已进入 ±2% 稳态带
    bCapWarn  : BOOL;   // 缓冲容量不足，延迟被截断
    bParamErr : BOOL;   // rDt<=0 或 rTau<=0，本拍不更新
END_VAR
VAR
    aBuf : ARRAY[1..64] OF REAL;
    nCap : INT;
    nDelay: INT;
    nPos : INT;
    nSlotW: INT;
    nSlotD: INT;
    nTmp : INT;
    rA   : REAL;
    i    : INT;
END_VAR

// 段 1｜容量夹紧（越界不报错，按物理上限处理并留痕）
bCapWarn := FALSE;
bParamErr := FALSE;
nCap := nDelayMax;
IF nCap < 1 THEN
    nCap := 1;
END_IF;
IF nCap > 64 THEN
    nCap := 64;
END_IF;

IF bReset THEN
    // 段 2｜复位路径：清历史，回到初值
    FOR i := 1 TO 64 DO
        aBuf[i] := 0.0;
    END_FOR;
    nPos := 1;
    rY := rY0;
    rYss := rGain * rU;
    rUDelayed := 0.0;
    nDelayUsed := 0;
    bSettled := FALSE;
ELSE
    IF (rDt <= 0.0) OR (rTau <= 0.0) THEN
        bParamErr := TRUE;
    ELSE
        // 段 3｜延迟拍数：四舍五入取整拍，超容量截断并告警
        IF rDeadTime <= 0.0 THEN
            nDelay := 0;
        ELSE
            nDelay := REAL_TO_INT(ROUND(rDeadTime / rDt));
        END_IF;
        IF nDelay < 0 THEN
            nDelay := 0;
        END_IF;
        IF nDelay > (nCap - 1) THEN
            nDelay := nCap - 1;
            bCapWarn := TRUE;
        END_IF;
        nDelayUsed := nDelay;

        // 段 4｜离散系数：ZOH 精确解，Δt≪T 时退化为 Δt/T
        rA := EXP(0.0 - rDt / rTau);

        IF bEnable THEN
            // 写当前输入
            nSlotW := nPos;
            aBuf[nSlotW] := rU;
            // 读 d 拍之前的输入（d=0 读到的就是本拍刚写入的值）
            nTmp := nSlotW - nDelay;
            IF nTmp < 1 THEN
                nTmp := nTmp + nCap;
            END_IF;
            nSlotD := nTmp;
            rUDelayed := aBuf[nSlotD];

            rY := rA * rY + (1.0 - rA) * rGain * rUDelayed;

            nPos := nPos + 1;
            IF nPos > nCap THEN
                nPos := 1;
            END_IF;
        END_IF;

        // 段 5｜稳态预测与判稳
        rYss := rGain * rU;
        IF ABS(rYss) > 1.0E-6 THEN
            bSettled := ABS(rY - rYss) <= 0.02 * ABS(rYss);
        ELSE
            bSettled := ABS(rY - rYss) <= 1.0E-3;
        END_IF;
    END_IF;
END_IF;
END_FUNCTION_BLOCK
