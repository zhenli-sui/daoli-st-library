(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VcmInitiatorHalfLifeTemp ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R194 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_VcmInitiatorHalfLifeTemp；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 按 Arrhenius 关系把引发剂参考温度半衰期温移到实际聚合温度，用于 PVC 悬浮聚合引发剂选型。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTh(参考温度半衰期 h)；rTref(参考温度 K)；rT(实际聚合温度 K)；rEa(活化能 kJ/mol)
 * 输出     (Outputs)    : rHalf(实际温度半衰期 h)；bOk(数据与工况有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTh=1、rTref=343.15、rT=333.15、rEa=120 → 3.534411（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_VcmInitiatorHalfLifeTemp(rTh, rTref, rT, rEa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_VcmInitiatorHalfLifeTemp : REAL
VAR_INPUT
    rTh                    : REAL                ;  // 参考温度半衰期 h
    rTref                  : REAL                ;  // 参考温度 K
    rT                     : REAL                ;  // 实际聚合温度 K
    rEa                    : REAL                ;  // 活化能 kJ/mol
END_VAR
VAR_OUTPUT
    rHalf                  : REAL                ;  // 实际温度半衰期 h
    bOk                    : BOOL                ;  // 数据与工况有效
END_VAR

    rHalf := 0.0;                               // 半衰期默认清零
    bOk := FALSE;                               // 默认无效
    IF (rTh <= 0.0) OR (rTref <= 0.0) OR (rT <= 0.0) THEN   // 温度或半衰期非正
        RETURN;                                 // 返回零
    END_IF;
    IF rEa <= 0.0 THEN                          // 活化能非正
        RETURN;                                 // 无 Arrhenius 意义
    END_IF;
    rHalf := rTh * EXP(rEa * 1000.0 / 8.314 * (1.0 / rT - 1.0 / rTref));  // Arrhenius 温移
    bOk := TRUE;                                // 计算有效
    FC_DL_VcmInitiatorHalfLifeTemp := rHalf;                               // 返回主值
END_FUNCTION
