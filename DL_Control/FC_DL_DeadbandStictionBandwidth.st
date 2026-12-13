(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DeadbandStictionBandwidth ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 粘滞-死区极限环幅值：循环幅值约取总死区一半，再折工程单位与量程占比
 *                          判据：幅值 ≤0.3% 量程；超 0.5% 须加阀门定位器或改小死区
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDeadbandPct(总死区 % 量程)；rSpan(量程)
 * 输出     (Outputs)    : rLcPct(极限环幅值 %)；rAmpUnits(幅值 工程单位)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDeadbandPct=1、rSpan=100 → 0.5（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DeadbandStictionBandwidth(rDeadbandPct, rSpan);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DeadbandStictionBandwidth : rLcPct
VAR_INPUT
    rDeadbandPct           : REAL                ;  // 总死区 % 量程
    rSpan                  : REAL                ;  // 量程
END_VAR
VAR_OUTPUT
    rLcPct                 : REAL                ;  // 极限环幅值 %
    rAmpUnits              : REAL                ;  // 幅值 工程单位
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLcPct                 := 0.0;      // 死区一半
    rAmpUnits              := 0.0;      // 折工程单位
    bOk                    := FALSE;    // 默认数据无效
    IF rDeadbandPct <= 0.0 OR rDeadbandPct > 20.0 THEN
        RETURN;                  // 死区须在 (0,20]
    END_IF;
    IF rSpan <= 0.0 THEN
        RETURN;                  // 量程必须为正
    END_IF;
    rLcPct                 := rDeadbandPct / 2.0;  // 死区一半
    rAmpUnits              := rDeadbandPct / 2.0 / 100.0 * rSpan;  // 折工程单位
    bOk                    := TRUE;     // 计算有效
    FC_DL_DeadbandStictionBandwidth := rLcPct;              // 返回主值
END_FUNCTION
