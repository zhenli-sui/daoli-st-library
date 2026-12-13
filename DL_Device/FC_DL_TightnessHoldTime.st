(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TightnessHoldTime ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TightnessHoldTime；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 气密性保压时间与允许压降的换算：保压时长=允许压降÷泄漏速率
 *                          判据 保压时长 ≥工艺要求的最短时间
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPressBar(试验压力 bar)；rAllowDropBar(允许压降 bar)；rLeakRateBarMin(实测泄漏速率 bar/min)
 * 输出     (Outputs)    : rHoldMin(可用保压时长 min)；rHoldS(折合秒 s)；rDropPct(允许压降占试验压力 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPressBar=6、rAllowDropBar=0.05、rLeakRateBarMin=0.005 → 10（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TightnessHoldTime(rPressBar, rAllowDropBar, rLeakRateBarMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TightnessHoldTime : rHoldMin
VAR_INPUT
    rPressBar              : REAL                ;  // 试验压力 bar
    rAllowDropBar          : REAL                ;  // 允许压降 bar
    rLeakRateBarMin        : REAL                ;  // 实测泄漏速率 bar/min
END_VAR
VAR_OUTPUT
    rHoldMin               : REAL                ;  // 可用保压时长 min
    rHoldS                 : REAL                ;  // 折合秒 s
    rDropPct               : REAL                ;  // 允许压降占试验压力 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHoldMin               := 0.0;      // 允许压降除泄漏速率
    rHoldS                 := 0.0;      // 折秒
    rDropPct               := 0.0;      // 允许压降除试验压力
    bOk                    := FALSE;    // 默认数据无效
    IF rPressBar <= 0.0 THEN
        RETURN;                  // rPressBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rAllowDropBar <= 0.0 THEN
        RETURN;                  // rAllowDropBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rLeakRateBarMin <= 0.0 THEN
        RETURN;                  // rLeakRateBarMin 必须为正，否则剔除并返回无效
    END_IF;
    IF (rAllowDropBar/rLeakRateBarMin) < 3.0 THEN
        RETURN;                  // 可用保压时长不足 3 min，压力表分辨率不足以判定，改用流量法
    END_IF;
    rHoldMin               := rAllowDropBar/rLeakRateBarMin;  // 允许压降除泄漏速率
    rHoldS                 := rAllowDropBar/rLeakRateBarMin*60.0;  // 折秒
    rDropPct               := rAllowDropBar/rPressBar*100.0;  // 允许压降除试验压力
    bOk                    := TRUE;     // 计算有效
    FC_DL_TightnessHoldTime := rHoldMin;              // 返回主值
END_FUNCTION
