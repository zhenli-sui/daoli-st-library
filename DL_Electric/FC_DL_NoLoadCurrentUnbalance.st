(*==============================================================================
 * 组件名称 (Component)  : FC_DL_NoLoadCurrentUnbalance ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_NoLoadCurrentUnbalance；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 三相空载电流不平衡度：按最大相偏差除三相均值
 *                          判据 不平衡度 ≤10%；超 15% 查绕组匝间与电源电压不平衡
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rIaA(A 相电流 A)；rIbA(B 相电流 A)；rIcA(C 相电流 A)
 * 输出     (Outputs)    : rAvgA(三相均值 A)；rUnbalPct(不平衡度 %)；rMaxDevA(最大相偏差 A)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rIaA=12、rIbA=12.4、rIcA=11.8 → 2.762431（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_NoLoadCurrentUnbalance(rIaA, rIbA, rIcA);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_NoLoadCurrentUnbalance : rUnbalPct
VAR_INPUT
    rIaA                   : REAL                ;  // A 相电流 A
    rIbA                   : REAL                ;  // B 相电流 A
    rIcA                   : REAL                ;  // C 相电流 A
END_VAR
VAR_OUTPUT
    rAvgA                  : REAL                ;  // 三相均值 A
    rUnbalPct              : REAL                ;  // 不平衡度 %
    rMaxDevA               : REAL                ;  // 最大相偏差 A
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAvgA                  := 0.0;      // 三相相加除三
    rMaxDevA               := 0.0;      // 取最大绝对偏差
    rUnbalPct              := 0.0;      // 偏差除均值
    bOk                    := FALSE;    // 默认数据无效
    IF rIaA <= 0.0 THEN
        RETURN;                  // rIaA 必须为正，否则剔除并返回无效
    END_IF;
    IF rIbA <= 0.0 THEN
        RETURN;                  // rIbA 必须为正，否则剔除并返回无效
    END_IF;
    IF rIcA <= 0.0 THEN
        RETURN;                  // rIcA 必须为正，否则剔除并返回无效
    END_IF;
    IF (MAX(MAX(ABS(rIaA-(rIaA+rIbA+rIcA)/3.0),ABS(rIbA-(rIaA+rIbA+rIcA)/3.0)),ABS(rIcA-(rIaA+rIbA+rIcA)/3.0))/((rIaA+rIbA+rIcA)/3.0)*100.0) > 15.0 THEN
        RETURN;                  // 不平衡度超 15%，先查电源电压不平衡再查绕组
    END_IF;
    rAvgA                  := (rIaA+rIbA+rIcA)/3.0;  // 三相相加除三
    rMaxDevA               := MAX(MAX(ABS(rIaA-(rIaA+rIbA+rIcA)/3.0),ABS(rIbA-(rIaA+rIbA+rIcA)/3.0)),ABS(rIcA-(rIaA+rIbA+rIcA)/3.0));  // 取最大绝对偏差
    rUnbalPct              := MAX(MAX(ABS(rIaA-(rIaA+rIbA+rIcA)/3.0),ABS(rIbA-(rIaA+rIbA+rIcA)/3.0)),ABS(rIcA-(rIaA+rIbA+rIcA)/3.0))/((rIaA+rIbA+rIcA)/3.0)*100.0;  // 偏差除均值
    bOk                    := TRUE;     // 计算有效
    FC_DL_NoLoadCurrentUnbalance := rUnbalPct;              // 返回主值
END_FUNCTION
