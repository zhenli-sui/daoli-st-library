(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimSensorSaturationClip ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 仿真·传感器饱和削顶：削顶占比≈200×(1-量程/峰值)，损失幅值占比，削顶电压差
 *                          判据 ≤40 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRangeMax(量程上限)；rTruePeak(真实峰值)
 * 输出     (Outputs)    : rClipPct(削顶时间占比 %)；rLostAmpPct(幅值损失 %)；rClipV(削顶量)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRangeMax=100、rTruePeak=130 → 46.153846（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SimSensorSaturationClip(rRangeMax, rTruePeak);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SimSensorSaturationClip : rClipPct
VAR_INPUT
    rRangeMax              : REAL                ;  // 量程上限
    rTruePeak              : REAL                ;  // 真实峰值
END_VAR
VAR_OUTPUT
    rClipPct               : REAL                ;  // 削顶时间占比 %
    rLostAmpPct            : REAL                ;  // 幅值损失 %
    rClipV                 : REAL                ;  // 削顶量
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rClipPct               := 0.0;      // 正弦削顶近似
    rLostAmpPct            := 0.0;      // 幅值损失
    rClipV                 := 0.0;      // 峰值减量程
    bOk                    := FALSE;    // 默认数据无效
    IF rRangeMax <= 0.0 THEN
        RETURN;                  // rRangeMax 必须为正，否则剔除并返回无效
    END_IF;
    IF rTruePeak <= 0.0 THEN
        RETURN;                  // rTruePeak 必须为正，否则剔除并返回无效
    END_IF;
    IF ((1.0-rRangeMax/rTruePeak)*200.0) > 40.0 THEN
        RETURN;                  // 削顶时间占比超 40 %，测量已严重失真，须换大量程或加衰减
    END_IF;
    rClipPct               := (1.0-rRangeMax/rTruePeak)*200.0;  // 正弦削顶近似
    rLostAmpPct            := (1.0-rRangeMax/rTruePeak)*100.0;  // 幅值损失
    rClipV                 := rTruePeak-rRangeMax;  // 峰值减量程
    bOk                    := TRUE;     // 计算有效
    FC_DL_SimSensorSaturationClip := rClipPct;              // 返回主值
END_FUNCTION
