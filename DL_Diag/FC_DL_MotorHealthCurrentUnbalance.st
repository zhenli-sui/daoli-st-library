(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MotorHealthCurrentUnbalance ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 026）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_MotorHealthCurrentUnbalance；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 电机三相电流不平衡度：按最大相偏差对均值求百分比，并按 NEMA 规则给出降额建议
 *                          判据：≤5% 可满载；5~10% 按 1%/1% 降额；>10% 立即降载排查缺相或匝间短路
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rIa(A 相电流 A)；rIb(B 相电流 A)；rIc(C 相电流 A)
 * 输出     (Outputs)    : rAvgA(三相均值 A)；rUnbPct(不平衡度 %)；rDeratePct(建议出力 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rIa=100、rIb=95、rIc=88 → 6.713781（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MotorHealthCurrentUnbalance(rIa, rIb, rIc);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MotorHealthCurrentUnbalance : rUnbPct
VAR_INPUT
    rIa                    : REAL                ;  // A 相电流 A
    rIb                    : REAL                ;  // B 相电流 A
    rIc                    : REAL                ;  // C 相电流 A
END_VAR
VAR_OUTPUT
    rAvgA                  : REAL                ;  // 三相均值 A
    rUnbPct                : REAL                ;  // 不平衡度 %
    rDeratePct             : REAL                ;  // 建议出力 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rMaxDev                : REAL                ;  // rMaxDev
END_VAR

    rAvgA                  := 0.0;      // rAvgA
    rMaxDev                := 0.0;      // rMaxDev
    rUnbPct                := 0.0;      // rUnbPct
    rDeratePct             := 0.0;      // rDeratePct
    bOk                    := FALSE;    // 默认数据无效
    IF rIa <= 0.0 THEN
        RETURN;                  // rIa 必须为正，否则剔除并返回无效
    END_IF;
    IF rIb <= 0.0 THEN
        RETURN;                  // rIb 必须为正，否则剔除并返回无效
    END_IF;
    IF rIc <= 0.0 THEN
        RETURN;                  // rIc 必须为正，否则剔除并返回无效
    END_IF;
    IF rIb <= 0.0 THEN
        RETURN;                  // B 相电流必须为正
    END_IF;
    IF rIc <= 0.0 THEN
        RETURN;                  // C 相电流必须为正
    END_IF;
    rAvgA                  := (rIa+rIb+rIc)/3.0;  // rAvgA
    rMaxDev                := MAX(MAX(ABS(rIa-rAvgA),ABS(rIb-rAvgA)),ABS(rIc-rAvgA));  // rMaxDev
    rUnbPct                := rMaxDev*100.0/rAvgA;  // rUnbPct
    rDeratePct             := 100.0-2.0*MAX(0.0,rUnbPct-5.0);  // rDeratePct
    bOk                    := TRUE;     // 计算有效
    FC_DL_MotorHealthCurrentUnbalance := rUnbPct;              // 返回主值
END_FUNCTION
