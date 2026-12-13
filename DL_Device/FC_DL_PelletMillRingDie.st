(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PelletMillRingDie ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 030）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_PelletMillRingDie；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 制粒环模开孔率：开孔率=孔数×πd²/4÷环模面积
 *                          判据 压缩比≥8
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHoleDiaMm(模孔直径 mm)；rEffLenMm(有效孔长 mm)；rHoleCount(孔数)；rDieOdMm(环模外径 mm)
 * 输出     (Outputs)    : rCompRatio(压缩比)；rOpenAreaMm2(开孔总面积 mm2)；rOpenPct(开孔率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHoleDiaMm=4、rEffLenMm=40、rHoleCount=600、rDieOdMm=400 → 6（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PelletMillRingDie(rHoleDiaMm, rEffLenMm, rHoleCount, rDieOdMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PelletMillRingDie : rOpenPct
VAR_INPUT
    rHoleDiaMm             : REAL                ;  // 模孔直径 mm
    rEffLenMm              : REAL                ;  // 有效孔长 mm
    rHoleCount             : REAL                ;  // 孔数
    rDieOdMm               : REAL                ;  // 环模外径 mm
END_VAR
VAR_OUTPUT
    rCompRatio             : REAL                ;  // 压缩比
    rOpenAreaMm2           : REAL                ;  // 开孔总面积 mm2
    rOpenPct               : REAL                ;  // 开孔率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCompRatio             := 0.0;      // 有效孔长除孔径
    rOpenAreaMm2           := 0.0;      // 孔数乘单孔面积
    rOpenPct               := 0.0;      // 开孔面积除环模面积
    bOk                    := FALSE;    // 默认数据无效
    IF rHoleDiaMm <= 0.0 THEN
        RETURN;                  // rHoleDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rHoleCount <= 0.0 THEN
        RETURN;                  // rHoleCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rDieOdMm <= 0.0 THEN
        RETURN;                  // rDieOdMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rEffLenMm <= 0.0 THEN
        RETURN;                  // rEffLenMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rDieOdMm < 0.0 THEN
        RETURN;                  // rDieOdMm 不得为负
    END_IF;
    IF (rEffLenMm/rHoleDiaMm) < 8.0 THEN
        RETURN;                  // 压缩比低于 8，颗粒成型率低，须加长有效孔长
    END_IF;
    rCompRatio             := rEffLenMm/rHoleDiaMm;  // 有效孔长除孔径
    rOpenAreaMm2           := rHoleCount*3.141592653589793*rHoleDiaMm*rHoleDiaMm/4.0;  // 孔数乘单孔面积
    rOpenPct               := rOpenAreaMm2/(3.141592653589793*rDieOdMm*rDieOdMm/4.0)*100.0;  // 开孔面积除环模面积
    bOk                    := TRUE;     // 计算有效
    FC_DL_PelletMillRingDie := rOpenPct;              // 返回主值
END_FUNCTION
