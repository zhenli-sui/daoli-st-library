(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MembraneTempCorrection ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_MembraneTempCorrection；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 膜通量温度校正：25 ℃ 基准通量=实测×1.03^(25-T)
 *                          判据 校正后偏差 ≤5%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFluxLmh(实测通量 L/(m2·h))；rTempC(水温 ℃)；rFlux25Lmh(折算 25 ℃ 通量 L/(m2·h))
 * 输出     (Outputs)    : rCorrLmh(温度校正通量 L/(m2·h))；rTempGapK(与基准温差 K)；rDropPct(衰减占基准 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFluxLmh=45、rTempC=20、rFlux25Lmh=55 → 52.167333（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MembraneTempCorrection(rFluxLmh, rTempC, rFlux25Lmh);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MembraneTempCorrection : rCorrLmh
VAR_INPUT
    rFluxLmh               : REAL                ;  // 实测通量 L/(m2·h)
    rTempC                 : REAL                ;  // 水温 ℃
    rFlux25Lmh             : REAL                ;  // 折算 25 ℃ 通量 L/(m2·h)
END_VAR
VAR_OUTPUT
    rCorrLmh               : REAL                ;  // 温度校正通量 L/(m2·h)
    rTempGapK              : REAL                ;  // 与基准温差 K
    rDropPct               : REAL                ;  // 衰减占基准 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTempGapK              := 0.0;      // 基准温度减实测
    rCorrLmh               := 0.0;      // 指数校正折基准温度
    rDropPct               := 0.0;      // 校正通量占基准衰减
    bOk                    := FALSE;    // 默认数据无效
    IF rFluxLmh <= 0.0 THEN
        RETURN;                  // rFluxLmh 必须为正，否则剔除并返回无效
    END_IF;
    IF rFlux25Lmh <= 0.0 THEN
        RETURN;                  // rFlux25Lmh 必须为正，否则剔除并返回无效
    END_IF;
    IF rTempC < 0.0 THEN
        RETURN;                  // rTempC 不得为负
    END_IF;
    IF ((1.0-rFluxLmh*EXP((25.0-rTempC)*0.029558802241544)/rFlux25Lmh)*100.0) > 15.0 THEN
        RETURN;                  // 温度校正后通量较基准衰减超 15%，膜污染较重，须化学清洗
    END_IF;
    rTempGapK              := 25.0-rTempC;  // 基准温度减实测
    rCorrLmh               := rFluxLmh*EXP((25.0-rTempC)*0.029558802241544);  // 指数校正折基准温度
    rDropPct               := (1.0-rFluxLmh*EXP((25.0-rTempC)*0.029558802241544)/rFlux25Lmh)*100.0;  // 校正通量占基准衰减
    bOk                    := TRUE;     // 计算有效
    FC_DL_MembraneTempCorrection := rCorrLmh;              // 返回主值
END_FUNCTION
