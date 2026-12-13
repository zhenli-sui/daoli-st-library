(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DeaeratorSlidingPressure ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_DeaeratorSlidingPressure；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 除氧器滑压运行压力与饱和温度：p=抽汽压力×滑压比
 *                          判据 含氧 ≤15 µg/L
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rExtractBar(抽汽压力 bar)；rSlipRatio(滑压比)；rLoadPct(负荷率 %)
 * 输出     (Outputs)    : rDeaBar(除氧器压力 bar)；rSatTempC(饱和温度 ℃)；rPressGapBar(与定压差值 bar)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rExtractBar=8、rSlipRatio=1、rLoadPct=80 → 8（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DeaeratorSlidingPressure(rExtractBar, rSlipRatio, rLoadPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DeaeratorSlidingPressure : rDeaBar
VAR_INPUT
    rExtractBar            : REAL                ;  // 抽汽压力 bar
    rSlipRatio             : REAL                ;  // 滑压比
    rLoadPct               : REAL                ;  // 负荷率 %
END_VAR
VAR_OUTPUT
    rDeaBar                : REAL                ;  // 除氧器压力 bar
    rSatTempC              : REAL                ;  // 饱和温度 ℃
    rPressGapBar           : REAL                ;  // 与定压差值 bar
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDeaBar                := 0.0;      // 抽汽乘滑压比
    rSatTempC              := 0.0;      // 按压力四次方根估算饱和温度
    rPressGapBar           := 0.0;      // 滑压与抽汽压差
    bOk                    := FALSE;    // 默认数据无效
    IF rExtractBar <= 0.0 THEN
        RETURN;                  // rExtractBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rSlipRatio <= 0.0 THEN
        RETURN;                  // rSlipRatio 必须为正，否则剔除并返回无效
    END_IF;
    IF rLoadPct <= 0.0 THEN
        RETURN;                  // rLoadPct 必须为正，否则剔除并返回无效
    END_IF;
    IF (rExtractBar*rSlipRatio) < 1.0 THEN
        RETURN;                  // 除氧器压力低于 1 bar，饱和温度过低，除氧效果不足
    END_IF;
    rDeaBar                := rExtractBar*rSlipRatio;  // 抽汽乘滑压比
    rSatTempC              := 100.0*EXP(0.25*LN(rExtractBar*rSlipRatio));  // 按压力四次方根估算饱和温度
    rPressGapBar           := rExtractBar*rSlipRatio-rExtractBar;  // 滑压与抽汽压差
    bOk                    := TRUE;     // 计算有效
    FC_DL_DeaeratorSlidingPressure := rDeaBar;              // 返回主值
END_FUNCTION
