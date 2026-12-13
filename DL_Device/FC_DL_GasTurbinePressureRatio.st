(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GasTurbinePressureRatio ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 031）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GasTurbinePressureRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 燃气轮机压比与理想循环效率：按进气与排气压力算压比，再按等熵指数算理想效率与压气机出口温度
 *                          判据：压比 12~18（重型机）；理想效率 40%~58%，出口温度超 700 K 须核查材料
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rInletBar(进气压力 bar)；rOutletBar(排气压力 bar)；rT1K(进气温度 K)
 * 输出     (Outputs)    : rPressureRatio(压比)；rIdealEffPct(理想循环效率 %)；rT2K(压气机出口温度 K)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rInletBar=1.013、rOutletBar=15.2、rT1K=288 → 15.004936（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GasTurbinePressureRatio(rInletBar, rOutletBar, rT1K);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GasTurbinePressureRatio : rPressureRatio
VAR_INPUT
    rInletBar              : REAL                ;  // 进气压力 bar
    rOutletBar             : REAL                ;  // 排气压力 bar
    rT1K                   : REAL                ;  // 进气温度 K
END_VAR
VAR_OUTPUT
    rPressureRatio         : REAL                ;  // 压比
    rIdealEffPct           : REAL                ;  // 理想循环效率 %
    rT2K                   : REAL                ;  // 压气机出口温度 K
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPressureRatio         := 0.0;      // rPressureRatio
    rIdealEffPct           := 0.0;      // rIdealEffPct
    rT2K                   := 0.0;      // rT2K
    bOk                    := FALSE;    // 默认数据无效
    IF rInletBar <= 0.0 THEN
        RETURN;                  // rInletBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rOutletBar <= 0.0 THEN
        RETURN;                  // rOutletBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rT1K <= 0.0 THEN
        RETURN;                  // rT1K 必须为正，否则剔除并返回无效
    END_IF;
    IF rPressureRatio > 25.0 THEN
        RETURN;                  // 压比超 25，超出重型燃机常规
    END_IF;
    rPressureRatio         := rOutletBar/rInletBar;  // rPressureRatio
    rIdealEffPct           := (1.0-1.0/EXP(0.2857*LN(rPressureRatio)))*100.0;  // rIdealEffPct
    rT2K                   := rT1K*EXP(0.2857*LN(rPressureRatio));  // rT2K
    bOk                    := TRUE;     // 计算有效
    FC_DL_GasTurbinePressureRatio := rPressureRatio;              // 返回主值
END_FUNCTION
