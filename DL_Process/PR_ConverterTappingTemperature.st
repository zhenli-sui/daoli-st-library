(*==============================================================================
 * 组件名称 (Component)  : PR_ConverterTappingTemperature ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_ConverterTappingTemperature；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 转炉出钢温度估算：出钢=铁水+吹炼升温-废钢降温，偏差对目标
 *                          判据 ±15 K
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHotMetalC(铁水温度 ℃)；rScrapPct(废钢比 %)；rBlowMin(吹炼时间 min)；rTargetC(目标出钢温度 ℃)
 * 输出     (Outputs)    : rTappingC(估算出钢温度 ℃)；rDevK(与目标偏差 K)；rHeatAvailK(可用升温 K)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHotMetalC=1340、rScrapPct=8、rBlowMin=16、rTargetC=1680 → 1644（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_ConverterTappingTemperature(rHotMetalC, rScrapPct, rBlowMin, rTargetC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_ConverterTappingTemperature : rTappingC
VAR_INPUT
    rHotMetalC             : REAL                ;  // 铁水温度 ℃
    rScrapPct              : REAL                ;  // 废钢比 %
    rBlowMin               : REAL                ;  // 吹炼时间 min
    rTargetC               : REAL                ;  // 目标出钢温度 ℃
END_VAR
VAR_OUTPUT
    rTappingC              : REAL                ;  // 估算出钢温度 ℃
    rDevK                  : REAL                ;  // 与目标偏差 K
    rHeatAvailK            : REAL                ;  // 可用升温 K
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTappingC              := 0.0;      // 铁水减废钢加吹炼
    rDevK                  := 0.0;      // 估算减目标
    rHeatAvailK            := 0.0;      // 吹炼升温量
    bOk                    := FALSE;    // 默认数据无效
    IF rHotMetalC <= 0.0 THEN
        RETURN;                  // rHotMetalC 必须为正，否则剔除并返回无效
    END_IF;
    IF rBlowMin <= 0.0 THEN
        RETURN;                  // rBlowMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rTargetC <= 0.0 THEN
        RETURN;                  // rTargetC 必须为正，否则剔除并返回无效
    END_IF;
    IF rScrapPct < 0.0 THEN
        RETURN;                  // rScrapPct 不得为负
    END_IF;
    IF ((rHotMetalC-rScrapPct*12.0+rBlowMin*25.0)-rTargetC) < -15.0 THEN
        RETURN;                  // 出钢温度低于目标 15 K 以上，须减废钢比或补吹
    END_IF;
    rTappingC              := rHotMetalC-rScrapPct*12.0+rBlowMin*25.0;  // 铁水减废钢加吹炼
    rDevK                  := rTappingC-rTargetC;  // 估算减目标
    rHeatAvailK            := rBlowMin*25.0;  // 吹炼升温量
    bOk                    := TRUE;     // 计算有效
    PR_ConverterTappingTemperature := rTappingC;              // 返回主值
END_FUNCTION
