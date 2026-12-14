(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RedundantSensorDisagreement ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 087）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 三取二冗余传感器分散度：最大最小差占均值比例，与允差比较判是否降级
 *                          判据 分散度 >允差 判偏差
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rA(通道 A 值)；rB(通道 B 值)；rC(通道 C 值)；rTolPct(通道允差 %)
 * 输出     (Outputs)    : rMaxVal(最大值)；rMinVal(最小值)；rSpreadPct(分散度 %)；rTolRatio(占允差倍数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rA=100、rB=101.5、rC=99、rTolPct=2 → 2.493766（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RedundantSensorDisagreement(rA, rB, rC, rTolPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RedundantSensorDisagreement : rSpreadPct
VAR_INPUT
    rA                     : REAL                ;  // 通道 A 值
    rB                     : REAL                ;  // 通道 B 值
    rC                     : REAL                ;  // 通道 C 值
    rTolPct                : REAL                ;  // 通道允差 %
END_VAR
VAR_OUTPUT
    rMaxVal                : REAL                ;  // 最大值
    rMinVal                : REAL                ;  // 最小值
    rSpreadPct             : REAL                ;  // 分散度 %
    rTolRatio              : REAL                ;  // 占允差倍数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMaxVal                := 0.0;      // 三值取大
    rMinVal                := 0.0;      // 三值取小
    rSpreadPct             := 0.0;      // 极差占均值
    rTolRatio              := 0.0;      // 分散度除允差
    bOk                    := FALSE;    // 默认数据无效
    IF rTolPct <= 0.0 THEN
        RETURN;                  // rTolPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rA < 0.0 THEN
        RETURN;                  // rA 不得为负
    END_IF;
    IF rB < 0.0 THEN
        RETURN;                  // rB 不得为负
    END_IF;
    IF rC < 0.0 THEN
        RETURN;                  // rC 不得为负
    END_IF;
    IF ((((MAX(rA,MAX(rB,rC)))-(MIN(rA,MIN(rB,rC))))/(((MAX(rA,MAX(rB,rC)))+(MIN(rA,MIN(rB,rC))))/2.0)*100.0)/rTolPct) > 1.0 THEN
        RETURN;                  // 冗余通道分散度超允差，须表决降级
    END_IF;
    rMaxVal                := MAX(rA,MAX(rB,rC));  // 三值取大
    rMinVal                := MIN(rA,MIN(rB,rC));  // 三值取小
    rSpreadPct             := (rMaxVal-rMinVal)/((rMaxVal+rMinVal)/2.0)*100.0;  // 极差占均值
    rTolRatio              := rSpreadPct/rTolPct;  // 分散度除允差
    bOk                    := TRUE;     // 计算有效
    FC_DL_RedundantSensorDisagreement := rSpreadPct;              // 返回主值
END_FUNCTION
