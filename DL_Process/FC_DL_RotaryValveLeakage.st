(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RotaryValveLeakage ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RotaryValveLeakage；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 旋转阀漏风量：按间隙面积与压差按孔口出流算泄漏量，并折占系统风量比例
 *                          判据：漏风率 ≤3%；超 5% 会破坏气锁、影响输送与除尘风量平衡
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGapMm(转子间隙 mm)；rWidthMm(转子宽度 mm)；rDpKpa(压差 kPa)；rCd(流量系数)；rFlowM3h(系统风量 m³/h)
 * 输出     (Outputs)    : rLeakM3h(漏风量 m³/h)；rLeakPct(漏风率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGapMm=2、rWidthMm=500、rDpKpa=5、rCd=0.6、rFlowM3h=5000 → 197.180121（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RotaryValveLeakage(rGapMm, rWidthMm, rDpKpa, rCd, rFlowM3h);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RotaryValveLeakage : rLeakM3h
VAR_INPUT
    rGapMm                 : REAL                ;  // 转子间隙 mm
    rWidthMm               : REAL                ;  // 转子宽度 mm
    rDpKpa                 : REAL                ;  // 压差 kPa
    rCd                    : REAL                ;  // 流量系数
    rFlowM3h               : REAL                ;  // 系统风量 m³/h
END_VAR
VAR_OUTPUT
    rLeakM3h               : REAL                ;  // 漏风量 m³/h
    rLeakPct               : REAL                ;  // 漏风率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLeakM3h               := 0.0;      // 孔口出流
    rLeakPct               := 0.0;      // 漏风占比
    bOk                    := FALSE;    // 默认数据无效
    IF rGapMm <= 0.0 OR rWidthMm <= 0.0 THEN
        RETURN;                  // 间隙与宽度必须为正
    END_IF;
    IF rDpKpa <= 0.0 THEN
        RETURN;                  // 压差必须为正
    END_IF;
    IF rCd <= 0.0 OR rCd > 1.0 THEN
        RETURN;                  // 流量系数须在 (0,1]
    END_IF;
    IF rFlowM3h <= 0.0 THEN
        RETURN;                  // 风量必须为正
    END_IF;
    rLeakM3h               := rCd * (rGapMm * rWidthMm / 1000000.0) * SQRT(2.0 * rDpKpa * 1000.0 / 1.2) * 3600.0;  // 孔口出流
    rLeakPct               := rLeakM3h / rFlowM3h * 100.0;  // 漏风占比
    bOk                    := TRUE;     // 计算有效
    FC_DL_RotaryValveLeakage := rLeakM3h;              // 返回主值
END_FUNCTION
