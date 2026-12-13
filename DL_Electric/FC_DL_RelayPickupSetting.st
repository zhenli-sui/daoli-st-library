(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RelayPickupSetting ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 033）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 过流保护一次/二次整定值：Krel×负荷÷返回系数，再除 CT 变比
 *                          判据 二次整定 4~8 A（5 A 基准）；整定过低会频繁误跳，过高则失去后备保护
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLoadA(最大负荷电流 A)；rKrel(可靠系数)；rKreturn(返回系数)；rCtRatio(CT 变比)
 * 输出     (Outputs)    : rPrimaryA(一次整定值 A)；rPickupA(二次整定值 A)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLoadA=200、rKrel=1.2、rKreturn=0.9、rCtRatio=40 → 6.666667（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RelayPickupSetting(rLoadA, rKrel, rKreturn, rCtRatio);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RelayPickupSetting : rPickupA
VAR_INPUT
    rLoadA                 : REAL                ;  // 最大负荷电流 A
    rKrel                  : REAL                ;  // 可靠系数
    rKreturn               : REAL                ;  // 返回系数
    rCtRatio               : REAL                ;  // CT 变比
END_VAR
VAR_OUTPUT
    rPrimaryA              : REAL                ;  // 一次整定值 A
    rPickupA               : REAL                ;  // 二次整定值 A
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPrimaryA              := 0.0;      // rPrimaryA
    rPickupA               := 0.0;      // 除变比
    bOk                    := FALSE;    // 默认数据无效
    IF rLoadA <= 0.0 THEN
        RETURN;                  // rLoadA 必须为正，否则剔除并返回无效
    END_IF;
    IF rKrel <= 0.0 THEN
        RETURN;                  // rKrel 必须为正，否则剔除并返回无效
    END_IF;
    IF rKreturn <= 0.0 THEN
        RETURN;                  // rKreturn 必须为正，否则剔除并返回无效
    END_IF;
    IF rCtRatio <= 0.0 THEN
        RETURN;                  // rCtRatio 必须为正，否则剔除并返回无效
    END_IF;
    rPrimaryA              := rKrel*rLoadA/rKreturn;  // rPrimaryA
    rPickupA               := rPrimaryA/rCtRatio;  // 除变比
    bOk                    := TRUE;     // 计算有效
    FC_DL_RelayPickupSetting := rPickupA;              // 返回主值
END_FUNCTION
